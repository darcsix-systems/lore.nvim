---@class lore.Config
---@field cmd string[] Command that starts the language server. Default `{ "lore", "lsp" }`.
---@field autostart boolean Attach to Markdown and AsciiDoc buffers as soon as they open, instead of at the first preview.
---@field open fun(url: string): boolean?, string? Opens the preview link. Returns false (or nil) and a reason when it could not.
---@field cursor_debounce_ms integer How long the cursor must rest before the preview is told where it is.

local M = {}

M.version = "0.1.0-dev"

--- The filetypes lore follows.
M.filetypes = { "markdown", "asciidoc" }

--- Opens a URL with the system's handler, without waiting for it.
---@param url string
---@return boolean?, string?
local function system_open(url)
  local cmd, err = vim.ui.open(url)
  if not cmd then
    return false, err
  end
  return true
end

---@type lore.Config
M.defaults =
  { cmd = { "lore", "lsp" }, autostart = false, open = system_open, cursor_debounce_ms = 50 }

---@type lore.Config
M.config = vim.deepcopy(M.defaults)

--- Optional configuration. Requiring the module has no side effects.
---@param opts? lore.Config|table
function M.setup(opts)
  vim.validate("opts", opts, "table", true)
  opts = opts or {}
  vim.validate("opts.cmd", opts.cmd, "table", true)
  vim.validate("opts.autostart", opts.autostart, "boolean", true)
  vim.validate("opts.open", opts.open, "function", true)
  vim.validate("opts.cursor_debounce_ms", opts.cursor_debounce_ms, "number", true)
  if opts.cmd and (#opts.cmd == 0 or type(opts.cmd[1]) ~= "string") then
    error("opts.cmd: expected a list of strings, such as { 'lore', 'lsp' }", 2)
  end
  M.config = vim.tbl_extend("force", M.config, opts)
  vim.lsp.config("lore", { cmd = M.config.cmd })
  if M.config.autostart then
    vim.lsp.enable("lore")
  end
end

return M
