# lore.nvim

The Neovim plugin for [Lore](https://github.com/darcsix-systems/lore): write Markdown and AsciiDoc in Neovim with Lore's
live preview in the browser, help with diagram blocks, `lore check` results as diagnostics, and PDF export.

The plugin is a thin client. Rendering and editing help come from Lore itself, through `lore lsp`
([ADR 0002](docs/adr/0002-thin-neovim-client-over-a-lore-lsp-server.md)), so the preview matches the PDF.

## Status

Pre-release: nothing works yet. Requires Neovim >= 0.11 and an installed Lore with `lore lsp` (not released yet).

```lua
vim.pack.add({ "https://github.com/darcsix-systems/lore.nvim" })
```

## Documentation

* Decisions: [docs/adr](docs/adr/README.md)
* Behaviours and test coverage: [docs/BEHAVIOURS.md](docs/BEHAVIOURS.md)
* In Neovim: `:help lore`

## Development

```sh
make test    # unit and integration tests (mini.test, child Neovim)
make check   # ADR check + behaviour traceability + tests
make lint    # stylua --check and luacheck, when installed
```
