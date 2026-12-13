---@class lore.Config
---@field placeholder boolean

local M = {}

M.version = "0.0.1"

---@type lore.Config
M.config = { placeholder = true }

--- Optional configuration. Requiring the module has no side effects.
---@param opts? lore.Config
function M.setup(opts)
  vim.validate("opts", opts, "table", true)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

return M
