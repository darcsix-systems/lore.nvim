-- Shared set-up for tests that run the plugin against tests/fixtures/fake_lore.py in a child Neovim.
local H = {}

H.root = vim.fn.getcwd()
H.fake = H.root .. "/tests/fixtures/fake_lore.py"

--- Restarts the child with a fresh log file and the fake server configured. `env` sets FAKE_LORE_* variables.
---@param child table MiniTest child
---@param env? table<string, string>
---@param setup_opts? string Lua table source merged into setup()
function H.start(child, env, setup_opts)
  child.restart({ "-u", "tests/minimal_init.lua" })
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  child.lua(
    [[
    local dir, fake, env = ...
    _G.dir = dir
    _G.log = dir .. "/messages.jsonl"
    vim.env.FAKE_LORE_LOG = _G.log
    for k, v in pairs(env) do vim.env[k] = v end
    _G.opened = {}
    _G.notes = {}
    local notify = vim.notify
    vim.notify = function(msg, level) table.insert(_G.notes, { msg = msg, level = level }); end
  ]],
    { dir, H.fake, env or {} }
  )
  child.lua(([[
    require("lore").setup(vim.tbl_extend("force", {
      cmd = { "python3", %q },
      open = function(url) table.insert(_G.opened, url); return true end,
      cursor_debounce_ms = 10,
    }, %s))
  ]]):format(H.fake, setup_opts or "{}"))
  -- Messages the fake server received, decoded.
  child.lua([[
    _G.messages = function()
      local out = {}
      if vim.uv.fs_stat(_G.log) then
        for line in io.lines(_G.log) do table.insert(out, vim.json.decode(line)) end
      end
      return out
    end
    _G.methods = function()
      return vim.tbl_map(function(m) return m.method or "(response)" end, _G.messages())
    end
    _G.edit = function(name, ft, lines)
      local path = _G.dir .. "/" .. name
      vim.fn.writefile(lines or { "# Title", "", "one", "two", "three" }, path)
      vim.cmd.edit(vim.fn.fnameescape(path))
      vim.bo.filetype = ft
      return vim.uri_from_fname(path)
    end
    _G.clients = function() return #vim.lsp.get_clients({ name = "lore" }) end
  ]])
end

--- Waits in the child until a Lua expression is true, or fails.
function H.wait(child, expr, ms)
  local ok = child.lua_get(("vim.wait(%d, function() return %s end, 10)"):format(ms or 5000, expr))
  if not ok then
    error(
      "timed out waiting for: "
        .. expr
        .. "\nmessages: "
        .. vim.inspect(child.lua_get("_G.methods()"))
        .. "\nnotes: "
        .. vim.inspect(child.lua_get("_G.notes")),
      2
    )
  end
end

return H
