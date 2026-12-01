require "nvchad.mappings"
local term = require("nvchad.term")

-- pcall: re-sourcing this file must not fail when a default was already removed
local nomap = function(modes, lhs) pcall(vim.keymap.del, modes, lhs) end
nomap({"n", "t"}, "<A-i>")
nomap({"n", "t"}, "<A-h>")
nomap("n", "<C-n>")

local map = vim.keymap.set
local replace = vim.api.nvim_replace_termcodes

--map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

map({"n", "i", "v"}, "<C-s>", "<cmd> w <cr>",                                       {desc = "General ﬚  save file"})
map("n",             "<F3>",  "<cmd> w <CR>",                                       {desc = "General ﬚  save file" })
map("n",             "lç",    "<cmd> w <CR>",                                       {desc = "General ﬚  save file" })
map("n",             "<F2>",  "<cmd> qa <CR>",                                      {desc = "General close all files"})
map("n",             "<F4>",  "<cmd> q <CR>",                                       {desc = "General quit" })
-- Close the current window, or stop the terminal job and close its buffer when
-- the cursor is in a :terminal. Registered for every mode the chord can arrive
-- in, so it does not depend on which mode is active when the key lands.
local function close_current()
    if vim.bo.buftype == "terminal" then
        vim.api.nvim_feedkeys(
            replace("<C-c> exit<CR> exit<CR><C-\\><C-N>:q<CR>", true, true, true),
            "t", false)
    else
        vim.cmd("q")
    end
end

map({"n", "t", "i"}, "<A-ç>", close_current, {desc = "General quit / close terminal"})
map({"n", "t", "i"}, "<A-q>", close_current, {desc = "General quit / close terminal"})
map({"n", "t", "i"}, "<F13>", close_current, {desc = "General quit / close terminal"})
map("n",             "<F9>", "<cmd> source Session.vim <CR>",                       {desc = "General load session" })
map("n",             "ç",     "<cmd> :lua vim.diagnostic.open_float() <CR>",        {desc = "General show floating diagnostics"})
map({"n", "v"},      "\\",    "<C-\\><C-N>:NvimTreeToggle<CR>",                     {desc = "General toggle nvim-tree"})

-- Tab/Buf
map("n", "<A-n>", "<cmd> tabnext <CR>",                                     {desc = "Tab/Buf next tab" })
map("n", "<A-p>", "<cmd> tabprev <CR>",                                     {desc = "Tab/Buf prev tab"})
map("n", "<A-N>", "<cmd> lua require('nvchad.tabufline').move_buf(1)<CR>",  {desc = "Tab/Buf move buffer left"})
map("n", "<A-P>", "<cmd> lua require('nvchad.tabufline').move_buf(-1)<CR>", {desc = "Tab/Buf move buffer right"})

-- Close terminal buffers automatically when the process exits
vim.api.nvim_create_autocmd("TermClose", {
  pattern = "*",
  callback = function(args)
    -- Only close if it's a terminal buffer and we're still in it
    vim.schedule(function()
      local buf = args.buf
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end)
  end,
})

-- Geometry for a borderless float that fills everything to the right of
-- nvim-tree (the sidebar plus its vertical separator stay visible). With no
-- tree open it fills the whole editor. NvChad turns these fractions back into
-- cells with math.ceil, so the tiny epsilon keeps integer columns exact.
local free_area_float = function ()
  local cols = vim.o.columns
  local left, width = 0, cols

  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" then
      local col = vim.api.nvim_win_get_position(win)[2]
      local w = vim.api.nvim_win_get_width(win)
      if col == 0 then
        left = w + 1 -- skip the separator column drawn next to the tree
        width = cols - left
      else
        width = col - 1
      end
      break
    end
  end

  local eps = 1e-6
  return {
    relative = "editor",
    width = math.max(width, 1) / cols - eps,
    height = 1.0, -- clamped by Neovim to the editor height above the cmdline
    row = 0,
    col = left / cols - eps,
    border = "none",
  }
end

local function term_entry(id)
  for _, entry in pairs(vim.g.nvchad_terms or {}) do
    if entry.id == id then
      return entry
    end
  end
end

local mterm = function (pos, id, cmd)
  return function ()
    -- cmd may be a function so the command can be built at press time (e.g.
    -- from the current project root) instead of once at startup.
    local command = type(cmd) == "function" and cmd() or cmd
    local before = term_entry(id)
    local was_visible = before and vim.fn.bufwinid(before.buf) ~= -1
    local opts = { pos = pos, id = id, cmd = command }

    if id == "1" then
      opts.float_opts = { width = 1.0, height = 0.33, row = 0.7 }
    elseif id == "2" then
      opts.float_opts = { width = 0.75, height = 0.66, col = 0.25 }
    elseif id == "3" then
      opts.float_opts = { width = 0.49, height = 1.0, col = 0.5 }
    elseif id == "4" then
      opts.float_opts = free_area_float()
    end

    term.toggle(opts)

    -- NvChad 2.5's create() ignores cmd when it has to create a new buffer;
    -- it starts the shell only. Toggle once, then type the requested command
    -- into the actual terminal job. Closing an existing visible terminal must
    -- not relaunch anything.
    if was_visible or not command then
      return
    end

    vim.defer_fn(function ()
      local entry = term_entry(id)
      if not entry or not vim.api.nvim_buf_is_valid(entry.buf) then
        return
      end
      local job = vim.b[entry.buf].terminal_job_id
      if job then
        vim.api.nvim_chan_send(job, command .. "\n")
      end
    end, 150)
  end
end
-- Term
map({ "n", "t", "i" },      "<A-j>", mterm("float", "1"),                               { desc = "Term toggle f"   })
map({ "n", "t", "i" },      "<A-k>", mterm("float", "2"),                               { desc = "Term toggle F"   })
map({ "n", "t", "i" },      "<A-l>", mterm("float", "3"),                               { desc = "Term toggle v"   })
map({ "n", "t", "i" },      "<A-h>", mterm("float", "4"),                               { desc = "Term toggle hf"  })
-- ABNT2: the ç key sits where a US keyboard has ';', and the kitty encoding
-- reports that base key, so Alt+ç arrives here as <A-;>. It must close, not
-- toggle the horizontal terminal (that binding was swallowing the chord).
map({ "n", "t", "i" },      "<A-;>", close_current,                                      { desc = "General quit / close terminal" })
map({ "n", "t", "i" },      "<A-:>", mterm("vsp",   "v"),                               { desc = "Term toggle v"   })
--map({ "t", "t", "i" },      "<C-t>", replace("<C-\\><C-N>", true, true, true),          { desc = "Term normal mode"})

-- AI
-- NB: call the binary, not the `dsh-tui` shell alias: nvim terminals run
-- `&shell -c`, which never sources .zshrc/.bashrc, so aliases don't exist there.
-- DSH asks the terminal for its background (OSC 11). Neovim's embedded
-- terminal does not answer, so DSH falls back to its dark palette and its
-- light text disappears on the light wallpaper surface. Select the matching
-- built-in theme explicitly from the current caelestia mode.
local function default_dsh_session()
  local home = vim.fn.expand "~"
  local cwd = vim.fn.getcwd()
  local rel = cwd:gsub("^" .. vim.pesc(home .. "/Códigos/"), "")
  local project = rel:match "^([^/]+)" or vim.fn.fnamemodify(cwd, ":t")
  local candidates = { project .. "_default-session" }
  if project == "numeric-lua" then
    local sub = rel:match "^numeric%-lua/([^/]+)"
    if sub then
      table.insert(candidates, 1, sub .. "_default-session")
    end
  end

  local ok, lines = pcall(vim.fn.readfile, home .. "/.dsh-tui/session-index.json")
  if not ok then
    return nil
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not decoded_ok or type(data) ~= "table" then
    return nil
  end
  for _, title in ipairs(candidates) do
    for id, entry in pairs(data.entries or {}) do
      if entry.derived and entry.derived.title == title then
        return id
      end
    end
  end
  return nil
end

local dsh_tui = function ()
  local mode = "light"
  local ok, lines = pcall(vim.fn.readfile, vim.fs.normalize "~/.local/state/caelestia/scheme.json")
  if ok then
    local found = table.concat(lines, "\n"):match('"mode"%s*:%s*"([^"]+)"')
    if found == "dark" then mode = "dark" end
  end
  -- Nvim's terminal does not always inherit ~/.local/bin in PATH, and a
  -- non-interactive zsh does not load .zshrc. Use the wrapper that reads the
  -- assistant key from ai.lua and then boots the TUI profile.
  local dsh = vim.fn.exepath "dsh-tui"
  if dsh == "" then dsh = vim.fs.normalize "~/.local/bin/dsh-tui" end
  dsh = vim.fn.shellescape(dsh)
  local session = default_dsh_session()
  if session then
    return "DSH_TUI_THEME=padilha:dynamic " .. dsh .. " --resume " .. vim.fn.shellescape(session)
  end
  -- No matching default session: open a clean TUI and choose with /resume.
  return "DSH_TUI_THEME=padilha:dynamic " .. dsh .. " ."
end

-- NvChad 2.5's term.toggle silently failed to create the dsh buffer here.
-- Own the float directly so the shortcut always starts a real terminal.
local dsh_win = nil
local dsh_buf = nil

local function open_dsh_window(buf)
  local geo = free_area_float()
  local cols, lines = vim.o.columns, vim.o.lines
  local width = math.max(1, math.ceil(geo.width * cols))
  local height = math.max(1, math.ceil(geo.height * lines))
  local row = math.ceil(geo.row * lines)
  local col = math.ceil(geo.col * cols)
  return vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "none",
  })
end

local function toggle_dsh()
  if dsh_win and vim.api.nvim_win_is_valid(dsh_win) then
    vim.api.nvim_win_close(dsh_win, true)
    dsh_win = nil
    return
  end

  -- Reopen the existing terminal instead of spawning a second dsh after a
  -- hide. The terminal job stays alive while its window is closed.
  if dsh_buf and vim.api.nvim_buf_is_valid(dsh_buf) then
    dsh_win = open_dsh_window(dsh_buf)
    vim.cmd("startinsert")
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  dsh_buf = buf
  local win = open_dsh_window(buf)
  dsh_win = win

  local shell = vim.fn.exepath "zsh"
  if shell == "" then shell = "/bin/sh" end
  vim.fn.termopen({ shell, "-c", dsh_tui() }, {
    on_exit = function()
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
        if dsh_win == win then
          dsh_win = nil
        end
        if dsh_buf == buf then
          dsh_buf = nil
        end
      end)
    end,
  })
  vim.cmd("startinsert")
end

map("n", "<leader>ld", toggle_dsh, { desc = "dsh-tui"  })

-- Alt+h inside the dsh float must hide it and return to the file window,
-- not toggle the unrelated generic terminal (id 4).
local default_alt_h = mterm("float", "4")
map({ "n", "t", "i" }, "<A-h>", function()
  if dsh_win and vim.api.nvim_win_is_valid(dsh_win) then
    if vim.api.nvim_get_current_win() == dsh_win then
      vim.api.nvim_win_close(dsh_win, true)
      dsh_win = nil
    else
      vim.api.nvim_set_current_win(dsh_win)
    end
  elseif dsh_buf and vim.api.nvim_buf_is_valid(dsh_buf) then
    toggle_dsh()
  else
    default_alt_h()
  end
end, { desc = "Toggle / hide dsh-tui" })
map("n", "<leader>lq", mterm("float", "4", "qwen && exit"     ), { desc = "quencode"   })

-- cli apps
map("n", "<leader>lg", mterm("float", "3", "lazygit && exit"), { desc = "lazygit"})
map("n", "<leader>lb", mterm("float", "2", "btop && exit"), { desc = "btop"})
map("n", "<leader>lm", mterm("float", "2", "mc && exit"), { desc = "mc"})

-- defold: both game repos ship tools/defold/run.sh, which resolves the project
-- from its own path; find that root from the buffer so the mapping works no
-- matter where nvim was started.
local defold = function (args)
  return function ()
    local root = vim.fs.root(0, "game.project") or vim.fn.getcwd()
    local script = vim.fn.shellescape(root .. "/tools/defold/run.sh")
    return ("%s%s && exit"):format(script, args ~= "" and (" " .. args) or "")
  end
end

map("n", "<F5>", mterm("float", "1", defold ""),           { desc = "defold build & run" })
map("n", "<F6>", mterm("float", "1", defold "--no-build"), { desc = "defold relaunch"     })
