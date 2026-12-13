-- `:Lore preview`: start the lore client if needed, ask it for a one-time preview link, open it, and follow the cursor.
local M = {}

local lsp = require("lore.lsp")

--- How long to wait for a client that is starting before giving up on the preview it was started for.
M.START_TIMEOUT_MS = 15000

local function notify(msg, level)
  vim.notify("lore: " .. msg, level or vim.log.levels.INFO)
end

---@param client vim.lsp.Client
---@param bufnr integer
local function request(client, bufnr)
  -- on_init refuses a protocol it does not know, but the client may attach before that stop takes effect.
  if not lsp.check_protocol({ capabilities = client.server_capabilities }) then
    return
  end
  local params = { command = "lore.openPreview", arguments = { vim.uri_from_bufnr(bufnr) } }
  client:request("workspace/executeCommand", params, function(err, result)
    if err then
      notify("could not open the preview: " .. (err.message or tostring(err)), vim.log.levels.ERROR)
      return
    end
    local url = type(result) == "table" and result.url
    if type(url) ~= "string" then
      notify("lore returned no preview link", vim.log.levels.ERROR)
      return
    end
    local cursor = require("lore.cursor")
    cursor.follow(client)
    cursor.send_now()
    local ok, reason = require("lore").config.open(url)
    if not ok then
      -- The link works once, for whoever opens it first: show it so it can be opened by hand.
      notify(
        ("could not open a browser%s. Open this link yourself (it works once): %s"):format(
          reason and (" (" .. reason .. ")") or "",
          url
        ),
        vim.log.levels.WARN
      )
    end
  end, bufnr)
end

--- Opens the preview for a buffer (default: the current one).
---@param bufnr? integer
function M.open(bufnr)
  bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
  local ft = vim.bo[bufnr].filetype
  if not vim.tbl_contains(require("lore").filetypes, ft) then
    notify(
      ("the preview is for Markdown and AsciiDoc, not %s"):format(ft == "" and "this buffer" or ft),
      vim.log.levels.ERROR
    )
    return
  end
  local client = lsp.client_for(bufnr)
  if client then
    request(client, bufnr)
    return
  end
  local started = vim.uv.now()
  vim.api.nvim_create_autocmd("LspAttach", {
    buffer = bufnr,
    group = vim.api.nvim_create_augroup("lore.preview." .. bufnr, { clear = true }),
    callback = function(args)
      local c = vim.lsp.get_client_by_id(args.data.client_id)
      if not c or c.name ~= "lore" then
        return
      end
      if vim.uv.now() - started <= M.START_TIMEOUT_MS then
        request(c, bufnr)
      end
      return true -- once
    end,
  })
  vim.lsp.enable("lore")
end

return M
