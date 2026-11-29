local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    elixir = { "mix" },
    -- css = { "prettier" },
    -- html = { "prettier" },
  },

  -- Elixir projects use their own .formatter.exs, so only format Elixir
  -- buffers automatically; other filetypes keep the manual <leader>fm flow.
  format_on_save = function(bufnr)
    if vim.bo[bufnr].filetype == "elixir" then
      return { timeout_ms = 1000, lsp_fallback = true }
    end
  end,
}

return options
