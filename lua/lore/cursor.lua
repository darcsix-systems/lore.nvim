-- Tells the preview where the cursor is (`lore/cursor`), once a preview has been opened from a client. Debounced.
local M = {}

---@type table<integer, boolean> client id -> a preview is open
local following = {}
local timer ---@type uv.uv_timer_t|nil
local group ---@type integer|nil

--- Sends the cursor line of the current window's buffer now, if it is attached to a client that is previewing.
function M.send_now()
  local bufnr = vim.api.nvim_get_current_buf()
  local client = require("lore.lsp").client_for(bufnr)
  if not client or not following[client.id] then
    return
  end
  local line = vim.api.nvim_win_get_cursor(0)[1] - 1
  client:notify("lore/cursor", { textDocument = { uri = vim.uri_from_bufnr(bufnr) }, line = line })
end

local function schedule()
  timer = timer or assert(vim.uv.new_timer())
  timer:stop()
  timer:start(require("lore").config.cursor_debounce_ms, 0, vim.schedule_wrap(M.send_now))
end

--- Starts following the cursor for a client. Safe to call more than once.
---@param client vim.lsp.Client
function M.follow(client)
  following[client.id] = true
  if group then
    return
  end
  group = vim.api.nvim_create_augroup("lore.cursor", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufEnter" }, {
    group = group,
    callback = function(args)
      local client_now = require("lore.lsp").client_for(args.buf)
      if client_now and following[client_now.id] then
        schedule()
      end
    end,
  })
  vim.api.nvim_create_autocmd("LspDetach", {
    group = group,
    callback = function(args)
      local id = args.data and args.data.client_id
      local c = id and vim.lsp.get_client_by_id(id)
      if not c or c:is_stopped() then
        following[id] = nil
      end
    end,
  })
end

--- Whether a preview was opened from this client.
---@param client_id integer
function M.is_following(client_id)
  return following[client_id] == true
end

--- Forgets every client (used by `:Lore stop`).
function M.reset()
  following = {}
  if timer then
    timer:stop()
  end
end

return M
