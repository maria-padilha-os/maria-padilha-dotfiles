-- Contract test for the per-monitor workspace blocks.
--
-- Each monitor owns a 10-workspace block (1-10, 11-20, ...). The block must
-- not depend on the order the compositor reports the outputs in: a hotplug or
-- reconnect can return the same monitors in another order, which would hand
-- the 1-10 block to the other screen. The internal panel keeps the first
-- block and the rest sort by connector name.
--
-- The real utils.functions is loaded and driven against a fake `hl`. The
-- watcher must also follow workspace.move_to_monitor: the rules only decide
-- where a workspace is created, so a workspace moved onto the wrong output
-- has to be brought back without waiting for the next reload.
--
-- usage: lua tests/workspace_blocks.lua <checkout-root>

local root = arg and arg[1] or "."
package.path = root .. "/hypr/?.lua;" .. root .. "/hypr/utils/?.lua;" .. package.path

local rule_calls = {}
local dispatch_calls = {}
local handlers = {}
local monitors = {}
local workspaces = {}
local active_monitor = nil
local active_workspace = nil

hl = {
    get_monitors = function() return monitors end,
    get_active_monitor = function() return active_monitor end,
    get_active_workspace = function() return active_workspace end,
    get_workspaces = function() return workspaces end,
    workspace_rule = function(spec) rule_calls[#rule_calls + 1] = spec end,
    dispatch = function(d) dispatch_calls[#dispatch_calls + 1] = d end,
    timer = function(cb)
        cb()
        return {}
    end,
    on = function(event, cb)
        handlers[event] = cb
        return {}
    end,
    dsp = {
        focus = function(spec) return { kind = "focus", spec = spec } end,
        window = {
            move = function(spec) return { kind = "window.move", spec = spec } end,
        },
        workspace = {
            move = function(spec) return { kind = "workspace.move", spec = spec } end,
            toggle_special = function(name) return { kind = "toggle_special", name = name } end,
        },
        exec_cmd = function(spec) return { kind = "exec", spec = spec } end,
    },
    exec_cmd = function() end,
    animation = function() end,
}

local ok, fn = pcall(require, "utils.functions")
if not ok then
    print("  FAIL could not load utils.functions: " .. tostring(fn))
    os.exit(1)
end

local fails = 0

local function expect(label, got, want)
    if got == want then
        print("  ok   " .. label)
    else
        print(string.format("  FAIL %s: got %q want %q", label, tostring(got), tostring(want)))
        fails = fails + 1
    end
end

local edp = { name = "eDP-1", width = 2880, height = 1800, x = 0, y = 0, scale = 1 }
local hdmi = { name = "HDMI-A-1", width = 1920, height = 1080, x = 480, y = -1080, scale = 1 }

local function rules_by_workspace()
    local map = {}
    for _, spec in ipairs(rule_calls) do
        map[spec.workspace] = spec.monitor
    end
    return map
end

local function reset()
    rule_calls = {}
    dispatch_calls = {}
    handlers = {}
end

-- The compositor reports the external output first: the mapping must still
-- put the internal panel on 1-10 and the HDMI output on 11-20.
reset()
monitors = { hdmi, edp }
workspaces = {}
fn.install_workspace_watchers()
local rules = rules_by_workspace()
expect("eDP-1 owns the 1-10 block regardless of IPC order", rules["1"], "eDP-1")
expect("eDP-1 owns the end of the first block", rules["10"], "eDP-1")
expect("HDMI-A-1 owns the 11-20 block", rules["11"], "HDMI-A-1")
expect("HDMI-A-1 owns the end of its block", rules["20"], "HDMI-A-1")

-- Direct numbers address the focused monitor's own block.
active_monitor = edp
active_workspace = { id = 3 }
dispatch_calls = {}
fn.wsaction("focus", "", 3)()
expect("SUPER+3 on eDP-1 targets workspace 3", dispatch_calls[1].spec.workspace, 3)

active_monitor = hdmi
active_workspace = { id = 13 }
dispatch_calls = {}
fn.wsaction("focus", "", 3)()
expect("SUPER+3 on HDMI-A-1 targets workspace 13", dispatch_calls[1].spec.workspace, 13)

-- A workspace moved onto the wrong output is brought back without a reload.
workspaces = { { id = 3, monitor = hdmi } }
dispatch_calls = {}
handlers["workspace.move_to_monitor"]({ id = 3 })
expect("move_to_monitor rehomes a workspace to the block owner",
    dispatch_calls[1] and dispatch_calls[1].spec.monitor, "eDP-1")
expect("the rehome keeps the workspace id",
    dispatch_calls[1] and dispatch_calls[1].spec.workspace, 3)

-- A workspace already on its owner is left alone.
workspaces = { { id = 3, monitor = edp } }
dispatch_calls = {}
handlers["workspace.move_to_monitor"]({ id = 3 })
expect("a workspace on its own monitor is not moved", #dispatch_calls, 0)

-- A hotplug or reconnect that reorders the outputs must not swap the blocks.
reset()
monitors = { edp, hdmi }
workspaces = {}
fn.install_workspace_watchers()
rules = rules_by_workspace()
expect("reordered outputs keep eDP-1 on 1-10", rules["1"], "eDP-1")
expect("reordered outputs keep HDMI-A-1 on 11-20", rules["11"], "HDMI-A-1")

os.exit(fails == 0 and 0 or 1)
