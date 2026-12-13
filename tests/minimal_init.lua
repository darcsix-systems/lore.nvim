-- Used by `make test`: puts the plugin and mini.test on the runtimepath. Run from the repo root.
local root = vim.fn.getcwd()
vim.opt.rtp:prepend(root)

local deps = root .. "/.deps/mini.nvim"
if not vim.uv.fs_stat(deps) then
  local out =
    vim.fn.system({ "git", "clone", "--depth=1", "https://github.com/nvim-mini/mini.nvim", deps })
  assert(vim.v.shell_error == 0, "could not clone mini.nvim: " .. out)
end
vim.opt.rtp:prepend(deps)

-- LORE_TESTS=integration runs the tests against a real lore instead (tests/integration/, `make integration`).
local dir = vim.env.LORE_TESTS == "integration" and "tests/integration" or "tests"
require("mini.test").setup({
  collect = {
    find_files = function()
      return vim.fn.globpath(dir, "test_*.lua", true, true)
    end,
  },
})
