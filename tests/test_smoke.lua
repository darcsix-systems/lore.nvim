-- Every test name starts with the behaviour ID it verifies (docs/BEHAVIOURS.md).
local expect = MiniTest.expect
local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      child.restart({ "-u", "tests/minimal_init.lua" })
    end,
    post_once = child.stop,
  },
})

T["B-CORE-001: requiring the module is side-effect free and exposes a version"] = function()
  -- plugin/<name>.lua already ran at startup; requiring the module afterwards must not add any global
  child.lua([[G0 = vim.tbl_count(vim.g); M = require("lore"); G1 = vim.tbl_count(vim.g)]])
  expect.equality(child.lua_get("type(M.version)"), "string")
  expect.equality(child.lua_get("G1 == G0"), true)
end

T["B-CORE-002: setup merges options over defaults, and refuses wrong types"] = function()
  child.lua([[require("lore").setup({ cursor_debounce_ms = 99 })]])
  expect.equality(child.lua_get([[require("lore").config.cursor_debounce_ms]]), 99)
  expect.equality(child.lua_get([[require("lore").config.cmd]]), { "lore", "lsp" })
  expect.equality(child.lua_get([[require("lore").config.autostart]]), false)
  expect.equality(child.lua_get([[vim.lsp.config.lore.cmd]]), { "lore", "lsp" })
  child.lua([[require("lore").setup({ cmd = { "/opt/lore/bin/lore", "lsp" } })]])
  expect.equality(child.lua_get([[vim.lsp.config.lore.cmd]]), { "/opt/lore/bin/lore", "lsp" })
  expect.equality(child.lua_get([[vim.lsp.config.lore.filetypes]]), { "markdown", "asciidoc" })
  for _, bad in ipairs({ "{ cmd = 'lore' }", "{ cmd = {} }", "{ autostart = 1 }", "{ open = 'x' }" }) do
    expect.equality(child.lua_get(("pcall(require('lore').setup, %s)"):format(bad)), false)
  end
end

return T
