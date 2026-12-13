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

local function health()
  child.cmd("checkhealth lore")
  return table.concat(child.lua_get("vim.api.nvim_buf_get_lines(0, 0, -1, false)"), "\n")
end

T["B-HLT-001: a missing lore command is an error, with what to do"] = function()
  child.lua([[require("lore").setup({ cmd = { "lore-not-installed-anywhere", "lsp" } })]])
  local out = health()
  expect.no_equality(out:match("ERROR `lore%-not%-installed%-anywhere` was not found"), nil)
  expect.no_equality(out:match("install%.sh"), nil)
end

T["B-HLT-001: a lore without lore lsp is an error"] = function()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  -- An old lore: knows --version, refuses `lsp` the way lore 0.7 does.
  vim.fn.writefile(
    {
      "#!/bin/sh",
      'if [ "$1" = --version ]; then echo "lore 0.7.0"; exit 0; fi',
      'echo "unknown command or directory: $1" >&2',
      "exit 2",
    },
    dir .. "/lore"
  )
  vim.fn.setfperm(dir .. "/lore", "rwxr-xr-x")
  child.lua(([[require("lore").setup({ cmd = { %q, "lsp" } })]]):format(dir .. "/lore"))
  local out = health()
  expect.no_equality(out:match("OK lore 0%.7%.0"), nil)
  expect.no_equality(out:match("ERROR this lore has no `lore lsp`"), nil)
end

T["B-HLT-001: a lore with lore lsp is reported with its version and the protocol"] = function()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  vim.fn.writefile(
    {
      "#!/bin/sh",
      'if [ "$1" = --version ]; then echo "lore 0.8.0 (abc1234)"; exit 0; fi',
      'if [ "$1" = lsp ]; then echo "usage: lore lsp" >&2; exit 0; fi',
      "exit 2",
    },
    dir .. "/lore"
  )
  vim.fn.setfperm(dir .. "/lore", "rwxr-xr-x")
  child.lua(([[require("lore").setup({ cmd = { %q, "lsp" } })]]):format(dir .. "/lore"))
  local out = health()
  expect.no_equality(out:match("OK lore 0%.8%.0 %(abc1234%)"), nil)
  expect.no_equality(
    out:match("OK lore has `lore lsp`; lore%.nvim understands editor protocol 1"),
    nil
  )
  expect.equality(out:match("ERROR"), nil)
end

return T
