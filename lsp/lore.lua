-- The `lore` language server configuration, found by `vim.lsp.config` on the runtimepath. Change it with
-- `require("lore").setup({ cmd = ... })` or `vim.lsp.config("lore", { ... })`. Nothing starts until `:Lore preview`
-- (or `setup({ autostart = true })`) enables it; see ADR 0003.
---@type vim.lsp.Config
return {
  cmd = { "lore", "lsp" },
  filetypes = { "markdown", "asciidoc" },
  root_markers = { ".lore.yaml", ".git" },
  on_init = function(client, result)
    require("lore.lsp").on_init(client, result)
  end,
}
