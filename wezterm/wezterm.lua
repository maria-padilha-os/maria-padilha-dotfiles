-- Maria Padilha terminal.
--
-- WezTerm is configured in Lua, like the compositor and the desktop config,
-- and it renders from the same palette as everything else: the sixteen ANSI
-- colours are the `term0`..`term15` roles Caelestia already writes into
-- scheme.json for foot's escape sequences.

local wezterm = require 'wezterm'
local config = (wezterm.config_builder and wezterm.config_builder()) or {}

local SCHEME = (os.getenv 'HOME') .. '/.local/state/caelestia/scheme.json'

-- Read once per config load. A wallpaper change does not reload it yet; our
-- theme engine will touch this file when it lands.
local function scheme()
    local f = io.open(SCHEME, 'r')
    if not f then return nil end
    local body = f:read '*a'
    f:close()
    local ok, data = pcall(wezterm.json_parse, body)
    if not ok or type(data) ~= 'table' then return nil end
    return data
end

-- Fallback for a cold start: the compositor's generated palette is tracked in
-- the dotfiles checkout, so it exists before the shell writes scheme.json.
-- Without it a window opened early falls back to WezTerm's black default.
local function tracked_scheme()
    local f = io.open((os.getenv 'HOME') .. '/.config/hypr/scheme/current.lua', 'r')
    if not f then return nil end
    local body = f:read '*a'
    f:close()
    local colours = {}
    for key, value in body:gmatch('([%w_]+)%s*=%s*"([%x]+)"') do
        colours[key] = value
    end
    if not colours.surface then return nil end
    return { colours = colours }
end

local data = scheme() or tracked_scheme() or {}
local c = data.colours or {}
local mode = data.mode

local function hex(name, fallback)
    local value = c[name]
    if not value then return fallback end
    return '#' .. (value:gsub('^#', ''))
end

config.colors = {
    foreground = hex('onSurface', '#e6edf3'),
    background = hex('surface', '#000000'),
    cursor_bg = hex('secondary', '#f1b7cb'),
    cursor_border = hex('secondary', '#f1b7cb'),
    cursor_fg = hex('surface', '#000000'),
    selection_bg = hex('secondary', '#f1b7cb'),
    selection_fg = hex('onSecondary', '#000000'),
    ansi = {
        hex('term0', '#1a1a1a'), hex('term1', '#e06c75'),
        hex('term2', '#98c379'), hex('term3', '#e5c07b'),
        hex('term4', '#61afef'), hex('term5', '#c678dd'),
        hex('term6', '#56b6c2'), hex('term7', '#dcdfe4'),
    },
    brights = {
        hex('term8', '#5c6370'), hex('term9', '#e06c75'),
        hex('term10', '#98c379'), hex('term11', '#e5c07b'),
        hex('term12', '#61afef'), hex('term13', '#c678dd'),
        hex('term14', '#56b6c2'), hex('term15', '#ffffff'),
    },
}

-- Neovim 0.12 asks for the kitty keyboard protocol, and Alt+<non-ASCII> now
-- arrives in a form its <A-ç> mapping no longer matches (foot's ESC+UTF-8
-- encoding used to work). Translate the chord to F13, which nvim maps to quit
-- in normal mode and to close the terminal buffer in terminal mode.
config.keys = {
    { key = 'ç', mods = 'ALT', action = wezterm.action.SendKey { key = 'F13' } },
}

-- Matches foot: JetBrains Mono 12, 25px of padding, no decorations, and mc on
-- top of zsh (F10 quits mc into the shell in the same window).
config.font = wezterm.font_with_fallback { 'JetBrains Mono Nerd Font', 'Noto Color Emoji' }
config.font_size = 13.0
config.harfbuzz_features = { 'calt=0', 'clig=0', 'liga=0' } -- foot draws them separately

config.window_padding = { left = 25, right = 25, top = 25, bottom = 25 }
config.window_decorations = 'NONE'
-- Follow Settings -> Themes -> Transparency. padilha-transparency writes the
-- numeric value and touches this file, and auto_reload_config applies it to
-- open windows. text_background_opacity is what lets MC's default-background
-- cells show the transparency too; foreground text stays opaque.
local function read_window_opacity()
    local handle = io.open((os.getenv('HOME') or '') .. '/.config/wezterm/opacity', 'r')
    if not handle then return 0.85 end
    local value = tonumber(handle:read('*a'))
    handle:close()
    if not value then return 0.85 end
    return math.max(0.05, math.min(1.0, value))
end

local window_opacity = read_window_opacity()
config.window_background_opacity = window_opacity
config.text_background_opacity = window_opacity
-- zsh, not fish: it is this repo's interactive shell. zsh/prompt.zsh loads
-- Starship with zsh/starship-zsh.toml, autosuggestions, completions and the
-- ssh-agent socket, and ~/.config/zsh is linked to this checkout by
-- `padilha-dots zsh`. fish is not configured here at all, so a fish terminal
-- fell back to the bare stock prompt.
config.default_prog = { 'sh', '-c', 'SHELL=/usr/bin/zsh mc; exec zsh' }

config.scrollback_lines = 10000
config.audible_bell = 'Disabled'
-- The theme engine touches this file after a palette change; reload it in
-- already-open windows instead of leaving a stale light/dark background.
config.automatically_reload_config = true
config.check_for_updates = false
config.use_ime = true
config.hide_tab_bar_if_only_one_tab = true
-- SUPER+Q is the compositor's close; WezTerm should not ask again.
config.window_close_confirmation = 'NeverPrompt'

return config
