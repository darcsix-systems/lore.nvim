-- `:Lore {subcommand}`.
local M = {}

---@type table<string, fun()>
M.subcommands = {
  preview = function()
    require("lore.preview").open()
  end,
  stop = function()
    vim.lsp.enable("lore", false)
    require("lore.cursor").reset()
  end,
}

---@param opts { fargs: string[] }
function M.run(opts)
  local name = opts.fargs[1]
  local fn = name and M.subcommands[name]
  if not fn then
    vim.notify(
      ("lore: unknown subcommand %q. Use one of: %s"):format(
        name or "",
        table.concat(M.names(), ", ")
      ),
      vim.log.levels.ERROR
    )
    return
  end
  fn()
end

---@return string[]
function M.names()
  local names = vim.tbl_keys(M.subcommands)
  table.sort(names)
  return names
end

---@param lead string
---@return string[]
function M.complete(lead)
  return vim.tbl_filter(function(n)
    return vim.startswith(n, lead)
  end, M.names())
end

return M
