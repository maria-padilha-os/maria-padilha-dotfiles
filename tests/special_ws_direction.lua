-- Contract test for the special workspace's vertical slide direction.
--
-- The workspace should read as living *between* the monitors: on the screen
-- below another one its windows enter from the top, on the screen above they
-- enter from the bottom.
--
-- The real toggle() is loaded and driven against a fake `hl`, so what is under
-- test is the vertical-neighbour calculation and the style string handed to
-- hl.animation. Stubbing get_active_monitor() is faithful: Hyprland picks the
-- monitor for a special workspace from the same focus state
-- (CFocusState::monitor()), so the tested path matches the real one.
--
-- usage: lua tests/special_ws_direction.lua <checkout-root>

local root = arg and arg[1] or "."
package.path = root .. "/hypr/?.lua;" .. root .. "/hypr/utils/?.lua;" .. package.path

local applied = {}
local focused = nil
local monitors = {}

hl = {
    get_active_monitor = function() return focused end,
    get_monitors = function() return monitors end,
    get_active_special_workspace = function() return nil end,
    get_windows = function() return {} end,
    dispatch = function() end,
    exec_cmd = function() end,
    animation = function(t) applied[#applied + 1] = t end,
    dsp = {
        workspace = {
            toggle_special = function() return { toggle_special = true } end,
            focus = function() return { focus = true } end,
        },
        focus = function() return { focus = true } end,
        exec_cmd = function() return { exec = true } end,
        window = { move = function() return { move = true } end },
    },
}

local ok, fn = pcall(require, "utils.functions")
if not ok then
    print("  FAIL could not load utils.functions: " .. tostring(fn))
    os.exit(1)
end

local fails = 0

local function mon(name, y, h)
    return { name = name, y = y, height = h, width = 1000 }
end

local function style_for(active, all)
    focused = active
    monitors = all
    applied = {}
    fn.toggle("specialws")()
    return applied[1] and applied[1].style or "(none)"
end

local function expect(label, got, want)
    if got == want then
        print("  ok   " .. label)
    else
        print(string.format("  FAIL %s: got %q want %q", label, got, want))
        fails = fails + 1
    end
end

local lower = mon("eDP-1", 0, 1800)
local upper = mon("HDMI-A-1", -1080, 1080)
local side = mon("DP-1", 0, 1080)

expect("the screen below another one enters from the top",
    style_for(lower, { lower, upper }), "slidefadevert top 15%")
expect("the screen above another one enters from the bottom",
    style_for(upper, { lower, upper }), "slidefadevert bottom 15%")
expect("side-by-side monitors keep the undirected style",
    style_for(side, { side }), "slidefadevert 15%")
expect("the middle of three stacked monitors keeps the undirected style",
    style_for(side, { upper, side, mon("DP-2", 1080, 1080) }), "slidefadevert 15%")
expect("no monitors at all falls back to the undirected style",
    style_for(nil, {}), "slidefadevert 15%")

os.exit(fails == 0 and 0 or 1)
