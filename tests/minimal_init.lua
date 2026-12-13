-- Used by `make test`: puts the plugin and mini.test on the runtimepath. Run from the repo root.
local root = vim.fn.getcwd()
vim.opt.rtp:prepend(root)

local deps = root .. "/.deps/mini.nvim"
if not vim.uv.fs_stat(deps) then
  local out = vim.fn.system({ "git", "clone", "--depth=1", "https://github.com/nvim-mini/mini.nvim", deps })
  assert(vim.v.shell_error == 0, "could not clone mini.nvim: " .. out)
end
vim.opt.rtp:prepend(deps)

require("mini.test").setup({ collect = { find_files = function() return vim.fn.globpath("tests", "test_*.lua", true, true) end } })
