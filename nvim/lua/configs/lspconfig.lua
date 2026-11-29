require("nvchad.configs.lspconfig").defaults()

local elixir_ls = vim.fn.exepath("elixir-ls")
if elixir_ls == "" then
  elixir_ls = vim.fs.normalize("~/.local/bin/elixir-ls")
end

vim.lsp.config("elixirls", {
  cmd = { elixir_ls },
  filetypes = { "elixir", "eelixir", "heex" },
  root_markers = { "mix.exs", ".git" },
  settings = {
    elixirLS = {
      dialyzerEnabled = false,
      fetchDeps = false,
      suggestSpecs = true,
      signatureAfterFunctionName = true,
    },
  },
})

local servers = {
  "html", "cssls",
  "glslls",
  "pyright",
  "elixirls",
}
vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers 
