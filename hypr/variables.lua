local scheme = require("scheme.current")

return {
    ------------------
    ---- HYPRLAND ----
    ------------------

    -- Apps
    terminal                   = "wezterm",
    browser                    = "firefox",
    editor                     = "nvim",
    fileExplorer               = "thunar",
    audioSettings              = "pwvucontrol",

    -- Touchpad
    touchpadDisableTyping      = true,
    touchpadScrollFactor       = 0.8,
    gestureFingers             = 3,
    workspaceSwipeFingers      = 3,
    gestureFingersMore         = 4,

    -- Blur
    blurEnabled                = true,
    blurSpecialWs              = false,
    blurPopups                 = true,
    blurInputMethods           = true,
    blurSize                   = 8,
    blurPasses                 = 2,
    blurXray                   = false,

    -- Shadow
    shadowEnabled              = true,
    shadowRange                = 15,
    shadowRenderPower          = 4,
    shadowColour               = "rgba(" .. scheme.inversePrimary .. "10)",

    -- Gaps. The top/bottom outer gap is a little tighter than the sides
    -- (order is top, right, bottom, left).
    workspaceGaps              = 20,
    windowGapsIn               = 5,
    windowGapsOut              = { top = 8, right = 10, bottom = 8, left = 10 },
    singleWindowGapsOut        = { top = 12, right = 20, bottom = 12, left = 20 },

    -- Window styling
    windowOpacity              = 0.95,
    windowRounding             = 10,
    windowRoundingPower        = 2,
    windowBorderSize           = 2,
    activeWindowBorderColour   = "rgba(" .. scheme.primary .. "ff)",
    inactiveWindowBorderColour = "rgba(" .. scheme.onSurfaceVariant .. "22)",

    -- Misc
    volumeStep                 = 10,
    volumeMax                  = 100,
    cursorTheme                = "Adwaita",
    cursorSize                 = 24,
    sleepGestureCmd            = "notify-send -u critical -a 'Maria Padilha' 'Sleep is disabled' 's2idle/hibernate are broken on this laptop; close the lid to lock.'",
    specialWsCloseAny          = true,

    ------------------
    ---- KEYBINDS ----
    ------------------

    -- Modifier only, the actual binds will be mod + 0-9. These should be strings and not arrays.
    kbGoToWs                   = "SUPER",
    kbGoToWsGroup              = "CTRL + SUPER",
    kbMoveWinToWs              = "SUPER + ALT",
    kbMoveWinToWsSilent        = "SUPER + SHIFT",
    kbMoveWinToWsGroup         = "CTRL + SUPER + ALT",

    -- All the following binds can be either an array of binds to bind multiple keys, or a single string.

    -- Workspaces
    kbMoveWinToWsSpecial       = { "SUPER + ALT + S", "CTRL + SUPER + SHIFT + K" },
    kbMoveWinFromWsSpecial     = "CTRL + SUPER + SHIFT + J",
    kbMoveWinToWsNext          = { "SUPER + ALT + mouse_down", "SUPER + ALT + Page_Down", "CTRL + SUPER + SHIFT + L" },
    kbMoveWinToWsPrev          = { "SUPER + ALT + mouse_up", "SUPER + ALT + Page_Up", "CTRL + SUPER + SHIFT + H" },
    -- Workspaces. N/P step inside the monitor's 1-10 block; H/L used to do
    -- that, but SUPER+HJKL now means "go that way" for windows and outputs.
    kbNextWs                   = { "SUPER + N", "SUPER + mouse_down", "SUPER + Page_Down" },
    kbPrevWs                   = { "SUPER + P", "SUPER + mouse_up", "SUPER + Page_Up" },
    kbNextWsGroup              = "CTRL + SUPER + mouse_down",
    kbPrevWsGroup              = "CTRL + SUPER + mouse_up",

    -- Window Group
    kbWindowCycleNext          = "ALT + TAB",
    kbWindowCyclePrev          = "SHIFT + ALT + TAB",
    kbWindowGroupCycleNext     = "CTRL + ALT + TAB",
    kbWindowGroupCyclePrev     = "CTRL + SHIFT + ALT + TAB",
    kbUngroup                  = "SUPER + U",
    kbToggleGroup              = "SUPER + Comma",
    kbGroupLockActive          = "SUPER + SHIFT + Comma",

    -- Window Actions
    kbWindowDecreaseWidth      = { "SUPER + Minus", "SUPER + CTRL + H" },
    kbWindowIncreaseWidth      = { "SUPER + Equal", "SUPER + CTRL + L" },
    kbWindowDecreaseHeight     = { "SUPER + SHIFT + Minus", "SUPER + CTRL + K" },
    kbWindowIncreaseHeight     = { "SUPER + SHIFT + Equal", "SUPER + CTRL + J" },

    kbMoveWindow               = "SUPER + Z",
    kbResizeWindow             = "SUPER + X",
    kbCenterWindow             = "CTRL + SUPER + Backslash",
    kbNormalizeWindow          = "CTRL + SUPER + ALT + Backslash",
    kbWindowPip                = "SUPER + ALT + Backslash",
    kbPinWindow                = "SUPER + ALT + SHIFT + P",
    kbWindowFullscreen         = "SUPER + F",
    kbWindowBorderedFullscreen = "SUPER + ALT + F",
    kbToggleWindowFloating     = "SUPER + ALT + Space",
    kbCloseWindow              = "SUPER + Q",

    -- Special workspaces toggles
    kbSpecialWs                = "SUPER + S",
    kbSystemMonitorWs          = "CTRL + SHIFT + Escape",
    kbMusicWs                  = "SUPER + M",
    kbCommunicationWs          = "SUPER + D",
    kbTodoWs                   = "SUPER + R",

    -- Apps
    kbTerminal                 = "SUPER + T",
    kbBrowser                  = "SUPER + W",
    kbEditor                   = "SUPER + C",
    kbFileExplorer             = "SUPER + E",
    kbAudioSettings            = "CTRL + ALT + V",

    -- Utilities
    -- PrintScreen is the base for every screenshot action. Ctrl/Alt variants
    -- are intentionally absent: they have no distinct action here, and a
    -- duplicate binding would just hide that fact.
    kbAssistant                = "SUPER + A",
    kbScreenshot               = "Print",
    kbScreenshotFreeze         = "SUPER + Print",
    kbScreenshotRegion         = "SHIFT + Print",
    kbRecord                   = "CTRL + ALT + R",
    kbRecordSound              = "SUPER + ALT + R",
    kbRecordRegion             = "SUPER + SHIFT + ALT + R",
    kbColorPicker              = "SUPER + SHIFT + C",

    -- Media
    kbMediaToggle              = "CTRL + SUPER + Space",
    kbMediaNext                = "CTRL + SUPER + Equal",
    kbMediaPrev                = "CTRL + SUPER + Minus",
    kbMediaStop                = "CTRL + SUPER + Backspace",
    kbVolumeMute               = "SUPER + SHIFT + M",

    -- Misc
    kbLauncher                 = "SUPER + SUPER_L",
    kbSession                  = "CTRL + ALT + Delete",
    kbShowSidebar              = "SUPER + SHIFT + N",
    kbClearNotifs              = "CTRL + ALT + C",
    kbShowPanels               = "SUPER + SHIFT + P",
    kbDashboardDash            = "SUPER + ALT + D",
    kbDashboardMedia           = "SUPER + ALT + M",
    kbDashboardPerformance     = "SUPER + ALT + P",
    kbDashboardWeather         = "SUPER + ALT + W",
    kbExtensionTranslator      = "SUPER + ALT + T",
    kbExtensionCalculator      = "SUPER + ALT + C",
    kbExtensionColourPicker    = "SUPER + ALT + I",
    kbExtensionMaps            = "SUPER + ALT + O",
    kbExtensionTuner           = "SUPER + ALT + G",
    kbExtensionFiles           = "SUPER + ALT + E",
    kbExtensionContacts        = "SUPER + ALT + SHIFT + C",
    kbExtensionDictionary      = "SUPER + ALT + SHIFT + D",
    kbSleep                    = "SUPER + SHIFT + Escape",

    -- Clipboard and emoji picker
    kbClipboard                = "SUPER + V",
    kbClipboardDel             = "SUPER + ALT + V",
    kbClipboardPasteLatest     = "CTRL + SHIFT + ALT + V",
    kbEmoji                    = "SUPER + Period",
}
