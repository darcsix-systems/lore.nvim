-- Entry point. Keep this tiny: guard, version check, commands. No work happens until the user calls a command.
if vim.g.loaded_lore then
  return
end
vim.g.loaded_lore = true

if vim.fn.has("nvim-0.11") == 0 then
  vim.notify("lore requires Neovim >= 0.11", vim.log.levels.ERROR)
  return
end

-- Commands and <Plug> mappings go here; the plugin sets no default key maps.
