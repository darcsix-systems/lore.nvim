-- Every test name starts with the behaviour ID it verifies (docs/BEHAVIOURS.md).
local expect = MiniTest.expect
local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({
  hooks = {
    pre_case = function() child.restart({ "-u", "tests/minimal_init.lua" }) end,
    post_once = child.stop,
  },
})

T["B-CORE-001: requiring the module is side-effect free and exposes a version"] = function()
  -- plugin/<name>.lua already ran at startup; requiring the module afterwards must not add any global
  child.lua([[G0 = vim.tbl_count(vim.g); M = require("lore"); G1 = vim.tbl_count(vim.g)]])
  expect.equality(child.lua_get("type(M.version)"), "string")
  expect.equality(child.lua_get("G1 == G0"), true)
end

T["B-CORE-002: setup merges options over defaults"] = function()
  child.lua([[require("lore").setup({ placeholder = false })]])
  expect.equality(child.lua_get([[require("lore").config.placeholder]]), false)
end

return T
