local WORKSPACE_BLOCK = 10

-- Each monitor owns a 10-workspace block (1-10, 11-20, ...), but which monitor
-- gets which block must not depend on the order the compositor happens to
-- report the outputs in: a hotplug or reconnect can return the same monitors
-- in another order, which would hand the 1-10 block to the other screen. The
-- internal panel keeps the first block and the rest sort by connector name,
-- so the mapping is the same after every boot, reload and monitor event.
local function monitor_priority(name)
    local base = tostring(name):match("^([A-Za-z]+)")
    base = base and base:lower() or ""
    if base == "edp" or base == "lvds" or base == "dsi" then
        return 0
    end
    return 1
end

local function ordered_monitors()
    local monitors = {}
    for _, monitor in ipairs(hl.get_monitors() or {}) do
        if monitor and monitor.name then
            monitors[#monitors + 1] = monitor
        end
    end
    table.sort(monitors, function(a, b)
        local pa, pb = monitor_priority(a.name), monitor_priority(b.name)
        if pa ~= pb then return pa < pb end
        return a.name < b.name
    end)
    return monitors
end

local function monitor_base()
    local active = hl.get_active_monitor()
    if not active then return 0 end
    for index, monitor in ipairs(ordered_monitors()) do
        if monitor.name == active.name then
            return (index - 1) * WORKSPACE_BLOCK
        end
    end
    return 0
end

local function wsaction(action, range, i)
    return function()
        local activews = hl.get_active_workspace()
        if not activews then return end

        local id = activews.id
        if type(id) ~= "number" or id < 1 then
            -- Named workspaces have no numbered group, fall back to the first one.
            id = 1
        end

        local slot  = (id - 1) % 10 + 1
        local z
        if range == "group" then
            z = (i - 1) * 10 + slot
        else
            -- Direct numbers address the current monitor's own 1-10 block.
            z = monitor_base() + i
        end

        if action == "move" then
            return hl.dispatch(hl.dsp.window.move({ workspace = z }))
        elseif action == "move_silent" then
            return hl.dispatch(hl.dsp.window.move({ workspace = z, follow = false }))
        else
            return hl.dispatch(hl.dsp.focus({ workspace = z }))
        end
    end
end

local WORKSPACE_BLOCK = 10

local function monitor_owner_for(id)
    if type(id) ~= "number" or id < 1 then return nil end
    return ordered_monitors()[math.floor((id - 1) / WORKSPACE_BLOCK) + 1]
end

local function apply_workspace_blocks()
    -- Each monitor owns a 1-10 block of workspaces. The config is read before
    -- the output backend has connected the monitors at login, so
    -- hl.get_monitors() can be empty when this first runs; the watchers below
    -- re-apply once the monitors are there.
    for index, monitor in ipairs(ordered_monitors()) do
        for slot = 1, WORKSPACE_BLOCK do
            hl.workspace_rule({
                workspace = tostring((index - 1) * WORKSPACE_BLOCK + slot),
                monitor   = monitor.name,
            })
        end
    end
end

local function rehome_workspace(ws)
    if not ws then return end
    local id     = ws.id
    local monitor = ws.monitor
    if type(id) ~= "number" or id < 1 or not monitor or not monitor.name then return end
    local owner = monitor_owner_for(id)
    if owner and owner.name ~= monitor.name then
        -- A workspace that lives on the wrong output is invisible in that
        -- monitor's bar and unreachable through SUPER+N/P, which only walk
        -- workspaces local to the focused monitor. Move it (with its windows)
        -- back to the monitor that owns its block.
        hl.dispatch(hl.dsp.workspace.move({ workspace = id, monitor = owner.name }))
    end
end

local function sync_workspace_blocks()
    apply_workspace_blocks()
    for _, ws in ipairs(hl.get_workspaces() or {}) do
        rehome_workspace(ws)
    end
end

local function deferred_sync_blocks(delay)
    -- The compositor registers the new monitor/workspace just after the
    -- event fires, so read the state on the next timer tick.
    if hl.timer then
        hl.timer(function() sync_workspace_blocks() end, { timeout = delay or 200, type = "oneshot" })
    else
        sync_workspace_blocks()
    end
end

local function find_workspace(id)
    for _, ws in ipairs(hl.get_workspaces() or {}) do
        if ws.id == id then return ws end
    end
end

local function rehome_soon(id, ws)
    -- The compositor registers the new monitor/workspace just after the event
    -- fires, so read the state on the next timer tick.
    if hl.timer then
        hl.timer(function() rehome_workspace(find_workspace(id)) end, { timeout = 250, type = "oneshot" })
    else
        rehome_workspace(ws)
    end
end

local function install_workspace_watchers()
    -- Rules are cheap to apply right now; moving a misplaced workspace waits
    -- for a tick so a config reload cannot dispatch mid-parse.
    apply_workspace_blocks()
    deferred_sync_blocks(300)

    hl.on("hyprland.start", function() deferred_sync_blocks(200) end)
    hl.on("monitor.added", function() deferred_sync_blocks(200) end)
    hl.on("monitor.layout_changed", function() deferred_sync_blocks(200) end)

    hl.on("workspace.created", function(ws)
        if not ws or type(ws.id) ~= "number" then return end
        rehome_soon(ws.id, ws)
    end)

    -- The rules only decide where a workspace is *created*. A workspace can
    -- still land on the wrong output afterwards — a swipe that creates a new
    -- workspace on the focused monitor, or a hotplug/reorder — and nothing
    -- brings it back until the next reload. Follow the move event so the
    -- block invariant holds for the whole session.
    hl.on("workspace.move_to_monitor", function(ws)
        if not ws or type(ws.id) ~= "number" then return end
        rehome_soon(ws.id, ws)
    end)
end

local function focus_or_launch(class_pattern, command)
    -- SUPER+W/SUPER+B should focus the app that is already open, even when
    -- its window is on another workspace or monitor. Launching the binary
    -- again only opens a second window in the current workspace and leaves
    -- the original one hard to find.
    local pattern = tostring(class_pattern or ""):lower()
    return function()
        local best, best_rank, best_history
        for _, window in ipairs(hl.get_windows() or {}) do
            local class = tostring(window.class or ""):lower()
            if window.mapped ~= false and pattern ~= "" and class:find(pattern, 1, true) then
                local title = tostring(window.title or "")
                local rank  = window.hidden and 2 or 0
                if title:find("Picture[- ]in[- ][Pp]icture") then rank = rank + 1 end
                local history = tonumber(window.focus_history_id) or math.huge
                if best == nil or rank < best_rank or (rank == best_rank and history < best_history) then
                    best, best_rank, best_history = window, rank, history
                end
            end
        end

        if best then
            return hl.dispatch(hl.dsp.focus({ window = best }))
        end
        return hl.dispatch(hl.dsp.exec_cmd(command))
    end
end

local function step_workspace(delta)
    return function()
        local activews = hl.get_active_workspace()
        local monitor = hl.get_active_monitor()
        if not activews or not monitor then return end

        -- Prefer the workspaces that currently live on this monitor. This is
        -- what makes a workspace left over from a disconnected monitor
        -- reachable instead of trapping its windows in an inactive workspace.
        local local_ws = {}
        for _, ws in ipairs(hl.get_workspaces()) do
            if type(ws.id) == "number" and ws.id > 0 and ws.monitor and ws.monitor.name == monitor.name then
                local_ws[#local_ws + 1] = ws
            end
        end
        table.sort(local_ws, function(a, b) return a.id < b.id end)

        if #local_ws > 1 then
            local current = 1
            for index, ws in ipairs(local_ws) do
                if ws.id == activews.id then
                    current = index
                    break
                end
            end
            local target = local_ws[((current - 1 + delta) % #local_ws) + 1]
            return hl.dispatch(hl.dsp.focus({ workspace = target.id }))
        end

        local base = monitor_base()
        local id = activews.id
        if type(id) ~= "number" or id <= base or id > base + 10 then
            -- Migrate a workspace left outside the monitor's block to its
            -- first local slot instead of skipping to the second one.
            return hl.dispatch(hl.dsp.focus({ workspace = base + 1 }))
        end
        local slot = id - base
        local target = base + ((slot - 1 + delta) % 10) + 1
        return hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
end

local function step_move_workspace(delta)
    return function()
        local activews = hl.get_active_workspace()
        if not activews then return end
        local base = monitor_base()
        local id = activews.id
        if type(id) ~= "number" or id <= base or id > base + 10 then
            return hl.dispatch(hl.dsp.window.move({ workspace = base + 1 }))
        end
        local slot = id - base
        local target = base + ((slot - 1 + delta) % 10) + 1
        return hl.dispatch(hl.dsp.window.move({ workspace = target }))
    end
end

local function move_window_prev()
    return function()
        local activews = hl.get_active_workspace()
        if not activews then return end

        local id = activews.id
        if type(id) ~= "number" or id < 1 then
            return hl.dispatch(hl.dsp.window.move({ workspace = "-1" }))
        end

        -- A relative -1 is clamped to a no-op on workspace 1 (there is no
        -- workspace 0).  Wrap inside the 10-workspace group instead, so
        -- "move window to previous workspace" always does something.
        return hl.dispatch(hl.dsp.window.move({ workspace = id > 1 and id - 1 or 10 }))
    end
end

-- Directional focus with a monitor fallback.
--
-- SUPER+HJKL should mean "go that way" whatever is there: the next window on
-- this output, or, at the edge of the screen, the output that sits in that
-- direction. One modifier keeps it usable with a single hand, and the same
-- mental model covers both cases instead of two parallel key families.
local function monitor_in_direction(direction)
    local current = hl.get_active_monitor()
    if not current then return nil end

    local monitors = hl.get_monitors() or {}
    local cscale   = current.scale or 1
    local cx       = current.x + (current.width / cscale) / 2
    local cy       = current.y + (current.height / cscale) / 2

    local best, best_across
    for _, candidate in ipairs(monitors) do
        if candidate.name ~= current.name then
            local mscale = candidate.scale or 1
            local mx     = candidate.x + (candidate.width / mscale) / 2
            local my     = candidate.y + (candidate.height / mscale) / 2
            local dx, dy = mx - cx, my - cy

            -- `along` is the distance in the requested direction; `across` is
            -- the sideways drift, so a monitor straight above wins over one
            -- that is above but far to the side.
            local along, across
            if direction == "left" then
                along, across = -dx, math.abs(dy)
            elseif direction == "right" then
                along, across = dx, math.abs(dy)
            elseif direction == "up" then
                along, across = -dy, math.abs(dx)
            else
                along, across = dy, math.abs(dx)
            end

            if along > 0 and (best_across == nil or across < best_across) then
                best, best_across = candidate, across
            end
        end
    end

    return best
end

-- Relative monitor focus ("+1", "-1") is the form the compositor accepts, so
-- translate the geometric neighbour into an index delta.
local function monitor_delta(target)
    local current = hl.get_active_monitor()
    if not current or not target then return nil end

    local monitors = hl.get_monitors() or {}
    local from, to
    for index, monitor in ipairs(monitors) do
        if monitor.name == current.name then from = index end
        if monitor.name == target.name then to = index end
    end

    if from and to then return to - from end
    return nil
end

local function focus_or_monitor(direction)
    return function()
        local before = hl.get_active_window()
        local before_addr = before and before.address or ""

        hl.dispatch(hl.dsp.focus({ direction = direction }))

        local after = hl.get_active_window()
        if after and after.address ~= before_addr then
            return
        end

        -- No window that way: cross to the neighbouring output instead of
        -- doing nothing, which is what an edge keypress feels like otherwise.
        local target = monitor_in_direction(direction)
        local delta = monitor_delta(target)
        if delta and delta ~= 0 then
            local relative = (delta > 0 and "+" or "") .. delta
            hl.dispatch(hl.dsp.focus({ monitor = relative }))
        end
    end
end

local function resize_by_screen(x, y)
    local screen = hl.get_active_monitor()
    if screen and type(screen.width) == "number" and type(screen.height) == "number" then
        if not (x == 0 and y == 0) then
            local w = (x and x > 0) and math.floor(screen.width * x / 100) or screen.width
            local h = (y and y > 0) and math.floor(screen.height * y / 100) or screen.height
            return { x = w, y = h, relative = false }
        end
    end
end

local function resize_active_window(x, y)
    return function() -- returning the function so hl reloads everytime correctly
        local win = hl.get_active_window()
        if win and win.size then
            local w = (win.size.x * (x / 100)) or 800
            local h = (win.size.y * (y / 100)) or 600

            hl.dispatch(hl.dsp.window.resize({ x = w, y = h, relative = true }))
        else
            hl.dispatch(hl.dsp.no_op())
        end
    end
end

local function resizer(window, val_fn, x_percent, y_percent, actions)
    if window and val_fn(window) then
        local disp = (type(actions) == "table") and actions or { actions }
        for _, x in ipairs(disp) do
            hl.dispatch(x)
        end

        -- Target the matched window explicitly. Without window=, resize/set_prop
        -- act on the currently focused window instead, mangling whatever tiled
        -- window happened to be focused when this matched.
        local sz = resize_by_screen(x_percent, y_percent)
        if sz then
            sz.window = window
            hl.dispatch(hl.dsp.window.resize(sz))
        end
    end
end

local function move_actions(win)
    local screen = hl.get_active_monitor()

    if screen and screen.width and screen.height and win and win.size then
        local monitor_height = screen.height / screen.scale
        local monitor_width  = screen.width / screen.scale

        local scale_factor   = (monitor_height / 4) / win.size.y

        local target_width   = win.size.x * scale_factor
        local target_height  = win.size.y * scale_factor

        local x_resize       = math.floor(math.max(200, target_width))
        local y_resize       = math.floor(math.max(150, target_height))

        local offset         = math.min(monitor_width, monitor_height) * 0.03

        local move_x         = math.floor(screen.x + monitor_width - x_resize - offset)
        local move_y         = math.floor(screen.y + monitor_height - y_resize - offset)

        return {
            hl.dsp.window.resize({ x = x_resize, y = y_resize, window = win }),
            hl.dsp.window.move({ x = move_x, y = move_y, relative = false, window = win }),
            hl.dsp.window.set_prop({ prop = "keep_aspect_ratio", value = "true", window = win })
        }
    end
end

-- Toggle function
local home       = os.getenv("HOME")
local config_dir = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
local json       = require("utils.json") -- rxi's peak library
local vars       = require("variables")

-- Default config
local function default_config()
    return {
        communication = {
            discord  = { enable = true, match = { { class = "discord" } }, command = { "discord" }, move = true },
            whatsapp = { enable = true, match = { { class = "whatsapp" } }, move = true },
        },
        music = {
            youtube = {
                enable  = true,
                -- YouTube Music for Desktop is a single XWayland window with a
                -- stable class. The window rule in rules.lua owns its placement
                -- on special:music, so a plain launch is enough.
                match   = { { class = "net.venipa.ytmdesktop" } },
                command = { "youtube-music-for-desktop" },
                move    = true,
            },
            feishin = { enable = true, match = { { class = "feishin" } }, move = true },
        },
        sysmon = {
            btop = {
                enable  = true,
                match   = { { class = "btop", title = "btop", workspace = { name = "special:sysmon" } } },
                -- A separate process is what makes --class stick; an existing wezterm
                -- instance would swallow the flag and btop would miss its rule.
                command = { "wezterm", "start", "--always-new-process", "--class", "btop", "--", "zsh", "-c", "exec btop" },
            },
        },
        todo = {
            todoist = { enable = true, match = { { class = "todoist" } }, command = { "todoist" }, move = true },
        },
    }
end

local function merge(default_conf, user_conf)
    for category, apps in pairs(user_conf) do
        default_conf[category] = default_conf[category] or {}

        for app_name, options in pairs(apps) do
            default_conf[category][app_name] = default_conf[category][app_name] or {}

            for key, value in pairs(options) do
                default_conf[category][app_name][key] = value
            end
        end
    end
end

-- Get a field from an object. Allows mapping camelCase to snake_case fields.
local function get_field(obj, key)
    local value = obj[key]
    if value == nil and type(key) == "string" then
        value = obj[(key:gsub("(%u)", "_%1")):lower()] -- Try convert camelCase to snake_case
    end
    return value
end

local function deep_match(actual, expected)
    if type(expected) == "table" then
        if type(actual) ~= "table" and type(actual) ~= "userdata" then
            return false
        end

        for key, sub_expected in pairs(expected) do
            if not deep_match(get_field(actual, key), sub_expected) then
                return false
            end
        end
        return true
    else
        return actual and string.find(tostring(actual), tostring(expected), 1, true)
    end
end

-- "if the client is running" etc function
local function get_clients(clients, app_config, target_special)
    local matched_clients = {}
    if app_config and app_config.match then
        for _, window in ipairs(clients) do
            for _, rule in ipairs(app_config.match) do
                local is_a_match = true
                for key, expected_value in pairs(rule) do
                    if not deep_match(get_field(window, key), expected_value) then
                        is_a_match = false
                        break
                    end
                end
                if is_a_match then
                    local client_workspace = window.workspace and window.workspace.name
                    table.insert(matched_clients, {
                        window = window,
                        is_in_place = (client_workspace == "special:" .. target_special),
                    })
                    break
                end
            end
        end
        return #matched_clients > 0, matched_clients
    end
    return false, matched_clients
end

local function shell_join(argv) -- uhh praise danny for this
    local quoted = {}
    for i, arg in ipairs(argv) do
        quoted[i] = "'" .. tostring(arg):gsub("'", [['"'"']]) .. "'"
    end
    return table.concat(quoted, " ")
end

-- Merge user config with defaults
local function load_toggle_config()
    local config = default_config()

    local user_file = io.open(config_dir .. "/caelestia/cli.json", "r") -- CLI config
    if not user_file then
        return config
    end

    local content = user_file:read("*a")
    user_file:close()

    local recognized, conf_or_error = pcall(json.decode, content)
    if recognized and type(conf_or_error) == "table" then
        merge(config, conf_or_error.toggles or {})
    else
        -- Invalid cli.json: notify and fall back to defaults.
        -- conf_or_error holds the parse error (string) or a non-table value on success.
        local reason = recognized and "Expected a JSON object" or tostring(conf_or_error):gsub("^.-:%d+: ", "")
        hl.exec_cmd("qs -c caelestia ipc call toaster error " ..
            shell_join({ "Failed to parse CLI config", reason }) .. " error")
    end

    return config
end

-- Ensure every configured app is present on the special workspace: spawn it if
-- it isn't running, otherwise move any stray clients onto the workspace.
local function place_apps(apps, special_workspace)
    local target = "special:" .. special_workspace
    local clients = hl.get_windows() or {}

    for _, app in pairs(apps) do
        if app.enable then
            local is_running, target_clients = get_clients(clients, app, special_workspace)

            if not is_running then
                if app.command then
                    hl.dispatch(hl.dsp.exec_cmd(shell_join(app.command), { workspace = target }))
                end
            elseif app.move then
                for _, target_client in ipairs(target_clients) do
                    if not target_client.is_in_place then
                        hl.dispatch(hl.dsp.window.move({ window = target_client.window, workspace = target, follow = false }))
                    end
                end
            end
        end
    end
end

-- The special workspace should read as living *between* the monitors: on the
-- lower screen its windows drop in from above, on the upper one they rise from
-- below. The animation style carries an explicit direction as its second token
-- ("slidefadevert top 15%") — verified in WorkspaceAnimationController, where
-- args[1] maps "top" -> slide down from the top and "bottom" -> slide up — and
-- hl.animation can rewrite the leaf at runtime, so the direction follows the
-- monitor being switched on instead of being fixed once in animations.lua.
--
-- Monitors side by side have no vertical neighbour; there the original
-- undirected style is kept.
local SPECIAL_SLIDE_PERCENT = "15%"

local function special_slide_direction()
    local active = hl.get_active_monitor()
    if not active or type(active.y) ~= "number" or type(active.height) ~= "number" then
        return nil
    end

    local mine = active.y + active.height / 2
    local has_above, has_below = false, false
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.name ~= active.name
            and type(monitor.y) == "number" and type(monitor.height) == "number" then
            local centre = monitor.y + monitor.height / 2
            if centre < mine then has_above = true end
            if centre > mine then has_below = true end
        end
    end

    -- Sitting below another screen: enter from the top. Sitting above: from the bottom.
    if has_above and not has_below then return "top" end
    if has_below and not has_above then return "bottom" end
    return nil
end

local function set_special_slide_direction()
    local direction = special_slide_direction()
    local style = direction and ("slidefadevert " .. direction .. " " .. SPECIAL_SLIDE_PERCENT)
        or ("slidefadevert " .. SPECIAL_SLIDE_PERCENT)
    hl.animation({
        leaf    = "specialWorkspace",
        enabled = true,
        speed   = 4,
        bezier  = "specialWorkSwitch",
        style   = style,
    })
end

local function toggle(special_workspace)
    return function()
        set_special_slide_direction()

        local active_workspace = hl.get_active_special_workspace()

        -- Generic special workspace toggle: close if any is open (if configured), or toggle "special"
        if special_workspace == "specialws" then
            local close_any = vars.specialWsCloseAny == nil or vars.specialWsCloseAny
            local target = close_any and active_workspace and active_workspace.name:gsub("^special:", "") or "special"
            return hl.dispatch(hl.dsp.workspace.toggle_special(target))
        end

        local on_correct_ws = active_workspace and active_workspace.name == "special:" .. special_workspace

        -- Focus workspace before apps
        if not on_correct_ws then
            hl.dispatch(hl.dsp.focus({ workspace = "special:" .. special_workspace }))
        end

        local apps = load_toggle_config()[special_workspace]
        if apps then
            place_apps(apps, special_workspace)
        end

        -- Hide workspace if already active
        if on_correct_ws then
            hl.dispatch(hl.dsp.workspace.toggle_special(special_workspace))
        end
    end
end

return {
    resizer              = resizer,
    resize_by_screen     = resize_by_screen,
    resize_active_window = resize_active_window,
    wsaction             = wsaction,
    step_workspace       = step_workspace,
    step_move_workspace  = step_move_workspace,
    move_window_prev     = move_window_prev,
    focus_or_monitor     = focus_or_monitor,
    focus_or_launch      = focus_or_launch,
    sync_workspace_blocks = sync_workspace_blocks,
    install_workspace_watchers = install_workspace_watchers,
    move_actions         = move_actions,
    toggle               = toggle,
}
