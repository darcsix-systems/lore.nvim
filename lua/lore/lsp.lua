-- The client side of lore's protocol (ADR 0002): which versions this plugin understands, and finding the client.
local M = {}

--- Versions of lore's part of the protocol (`capabilities.experimental.lore.protocolVersion`) that this plugin understands.
M.SUPPORTED = { 1 }

--- Whether a server's `initialize` result speaks a version this plugin understands.
---@param result table|nil
---@return boolean ok, integer|nil version
function M.check_protocol(result)
  local v = vim.tbl_get(result or {}, "capabilities", "experimental", "lore", "protocolVersion")
  if type(v) ~= "number" then
    return false, nil
  end
  return vim.tbl_contains(M.SUPPORTED, v), v
end

--- The message for a server whose protocol this plugin cannot use.
---@param version integer|nil
---@return string
function M.mismatch_message(version)
  local ours = table.concat(M.SUPPORTED, ", ")
  if version == nil then
    return ("lore: this lore has no editor protocol (lore.nvim needs version %s). Update lore (`lore update`)."):format(
      ours
    )
  end
  local newer = version > M.SUPPORTED[#M.SUPPORTED]
  return ("lore: lore speaks editor protocol %d, but lore.nvim understands %s. Update %s."):format(
    version,
    ours,
    newer and "lore.nvim" or "lore (`lore update`)"
  )
end

--- `on_init` for the lore client: refuses a server whose protocol this plugin does not understand.
---@param client vim.lsp.Client
---@param result table
function M.on_init(client, result)
  local ok, version = M.check_protocol(result)
  if ok then
    return
  end
  local message = M.mismatch_message(version)
  vim.schedule(function()
    vim.notify(message, vim.log.levels.ERROR)
    client:stop()
  end)
end

--- The running lore client attached to a buffer, if any.
---@param bufnr integer
---@return vim.lsp.Client|nil
function M.client_for(bufnr)
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, name = "lore" })) do
    if not client:is_stopped() then
      return client
    end
  end
  return nil
end

return M
