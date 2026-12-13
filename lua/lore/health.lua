local M = {}

function M.check()
  vim.health.start("lore")
  if vim.fn.has("nvim-0.11") == 1 then
    vim.health.ok("Neovim >= 0.11")
  else
    vim.health.error("Neovim >= 0.11 is required")
  end

  local cmd = require("lore").config.cmd
  local exe = cmd[1]
  if vim.fn.executable(exe) == 0 then
    vim.health.error(
      ("`%s` was not found"):format(exe),
      {
        "Install lore (./install.sh in a clone of darcsix-systems/lore)",
        "or set the command: require('lore').setup({ cmd = { '/path/to/lore', 'lsp' } })",
      }
    )
    return
  end
  vim.health.ok(("`%s` found: %s"):format(exe, vim.fn.exepath(exe)))

  local is_lore = vim.fs.basename(exe):match("^lore") ~= nil
  if not is_lore then
    vim.health.info(("`%s` is not lore itself, so its version is not checked"):format(exe))
    return
  end
  local version = vim.system({ exe, "--version" }, { text = true }):wait(10000)
  if version.code == 0 then
    vim.health.ok(vim.trim(version.stdout))
  else
    vim.health.warn("`lore --version` failed: " .. vim.trim(version.stderr or ""))
  end
  local help = vim.system({ exe, "lsp", "--help" }, { text = true }):wait(10000)
  if help.code == 0 then
    vim.health.ok(
      ("lore has `lore lsp`; lore.nvim understands editor protocol %s"):format(
        table.concat(require("lore.lsp").SUPPORTED, ", ")
      )
    )
  else
    vim.health.error("this lore has no `lore lsp`", { "Update lore: `lore update`" })
  end
  vim.health.info("`lore doctor` checks the rest of the install, including PDF export")
end

return M
