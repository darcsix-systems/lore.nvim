-- Entry point. Keep this tiny: guard, version check, commands. No work happens until the user calls a command.
if vim.g.loaded_lore then
  return
end
vim.g.loaded_lore = true

if vim.fn.has("nvim-0.11") == 0 then
  vim.notify("lore requires Neovim >= 0.11", vim.log.levels.ERROR)
  return
end

vim.api.nvim_create_user_command("Lore", function(opts)
  require("lore.commands").run(opts)
end, {
  nargs = 1,
  desc = "lore: preview | stop",
  complete = function(lead, line)
    if line:match("^%s*%S+%s+%S+%s") then
      return {}
    end
    return require("lore.commands").complete(lead)
  end,
})

vim.keymap.set("n", "<Plug>(lore-preview)", function()
  require("lore.preview").open()
end, { desc = "lore: open the preview" })
