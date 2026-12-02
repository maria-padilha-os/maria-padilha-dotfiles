return {

  {
    "stevearc/conform.nvim",
    lazy = false,
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },

  {
    "neovim/nvim-lspconfig",
    lazy = false,
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- { import = "nvchad.blink.lazyspec" }, -- test new blink

  {
    "nvim-tree/nvim-tree.lua",
    opts = {
      view = { preserve_window_proportions = false },
      -- Keep the tree where it is. Opening a buffer or moving the cursor must
      -- not expand folders, select the file, or change the tree root.
      update_focused_file = {
        enable = false,
        update_root = false,
      },
      sync_root_with_cwd = false,
      respect_buf_cwd = false,
      git = {
        ignore = false,
      },
      -- Tarballs are build artefacts, not source. This has to be a tree
      -- filter: git.ignore is off above, so .gitignore cannot hide them.
      filters = {
        custom = { "\\.tar\\.gz$" },
      },
      actions = {
        open_file = {
          resize_window = false,
        },
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter",
    --build = ":TSUpdate",
    opts = {
      ensure_installed = {
        "vim", "lua", "vimdoc",
        "html", "css",
        "glsl",
        "rust",
        "elixir", "heex", "eex",
      },

      highlight = {
        enable = true,
        additional_vim_regex_highlighting = false,
      },

      injections = {
        enable = true,
      },
    },
  },

  {
    "williamboman/mason.nvim",
    opts = {
      ensure_installed = {
        "lua-language-server", -- "stylua",
        "bash-language-server",
        -- data science
        "pyright",
        -- web dev
        "html-lsp",
        "css-lsp",
        "json-lsp",
        -- games
        "glsl_analyzer",
        -- low level
        "rust-analyzer",
      },
    },
  },

  -----------------------------------------------------------------------------------------
  --- VIBE CODING
  -----------------------------------------------------------------------------------------
  {
    'MeanderingProgrammer/render-markdown.nvim', lazy = false,
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    ---@module 'render-markdown'
    opts = {
      anti_conceal = { enabled = false },
      file_types = { 'markdown', 'Avante', 'opencode_output' },
    },
    ft = { 'markdown', 'Avante', 'copilot-chat', 'opencode_output' },
  },

}
