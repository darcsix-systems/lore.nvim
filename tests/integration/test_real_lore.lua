-- Against a real `lore lsp`. Every test name starts with the behaviour ID it verifies (docs/BEHAVIOURS.md).
-- LORE_NVIM_LORE: path to lore's launcher (bin/lore.mjs or an installed `lore`); default `lore` on PATH.
-- Without LORE_REQUIRE_INTEGRATION a missing lore skips the tests; with it (make integration) that is a failure.
local expect = MiniTest.expect
local child = MiniTest.new_child_neovim()

local launcher = vim.env.LORE_NVIM_LORE or "lore"
local cmd = launcher:match("%.mjs$") and { "node", launcher, "lsp" } or { launcher, "lsp" }
local have = vim.fn.executable(cmd[1]) == 1
  and vim.system(vim.list_extend(vim.deepcopy(cmd), { "--help" })):wait(10000).code == 0

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      if not have then
        if vim.env.LORE_REQUIRE_INTEGRATION then
          error("no lore with `lore lsp` at " .. launcher .. " (set LORE_NVIM_LORE)")
        end
        MiniTest.skip("no lore with `lore lsp`")
      end
      child.restart({ "-u", "tests/minimal_init.lua" })
    end,
    post_once = child.stop,
  },
})

local function curl(args)
  local r = vim.system(vim.list_extend({ "curl", "-s" }, args), { text = true }):wait(10000)
  return r.stdout
end

T["B-INT-001: the preview link from a real lore opens the follow page, which shows unsaved edits"] = function()
  local repo = vim.fn.tempname()
  vim.fn.mkdir(repo, "p")
  vim.system({ "git", "init", "-q", repo }):wait()
  vim.fn.writefile({ "# Guide", "", "saved text" }, repo .. "/guide.md")
  child.lua(([[
    vim.env.LORE_CONFIG_DIR = vim.fn.tempname()
    _G.opened = {}
    require("lore").setup({ cmd = %s, open = function(url) table.insert(_G.opened, url); return true end })
    vim.cmd.edit(%q)
    vim.bo.filetype = "markdown"
    vim.api.nvim_buf_set_lines(0, 2, 3, false, { "UNSAVED-FROM-NEOVIM" })
    vim.cmd("Lore preview")
  ]]):format(vim.inspect(cmd), repo .. "/guide.md"))
  expect.equality(
    child.lua_get([[vim.wait(20000, function() return #_G.opened == 1 end, 20)]]),
    true
  )
  local url = child.lua_get("_G.opened[1]")
  expect.no_equality(url:match("^http://127%.0%.0%.1:%d+/%?t="), nil)

  local jar = vim.fn.tempname()
  local head = curl({ "-o", "/dev/null", "-c", jar, "-w", "%{http_code} %{redirect_url}", url })
  expect.no_equality(head:match("^302 http://127%.0%.0%.1:%d+/follow$"), nil)
  local base = url:match("^(http://127%.0%.0%.1:%d+)")
  local doc = ""
  for _ = 1, 50 do
    doc = curl({ "-b", jar, base .. "/api/follow/doc" })
    if doc:find("UNSAVED-FROM-NEOVIM", 1, true) then
      break
    end
    vim.uv.sleep(100)
  end
  expect.no_equality(doc:find("UNSAVED-FROM-NEOVIM", 1, true), nil)
  expect.equality(
    table.concat(vim.fn.readfile(repo .. "/guide.md"), "\n"):find("UNSAVED", 1, true),
    nil
  )
  -- The link works once.
  expect.equality(curl({ "-o", "/dev/null", "-w", "%{http_code}", url }), "401")
  vim.fn.delete(repo, "rf")
end

return T
