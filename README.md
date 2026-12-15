# lore.nvim

The Neovim plugin for [Lore](https://github.com/darcsix-systems/lore). Write Markdown and AsciiDoc in Neovim and see
the buffer in Lore's preview, in your browser, as you type: unsaved changes, diagrams, maths and all, drawn by the
same code that makes Lore's PDFs. The preview follows the buffer you are in and keeps the cursor line in view.

The plugin is a thin client of `lore lsp`, a language server in Lore itself
([ADR 0002](docs/adr/0002-thin-neovim-client-over-a-lore-lsp-server.md)), so the preview is Lore's own and nothing is
implemented twice.

## Status

1.0.0: the live preview works, and its commands, `<Plug>` mapping and `setup()` options are the stable interface.
Diagram completion and checks, `lore check` as diagnostics, PDF export, search and image paste come next, as Lore's
protocol grows.

## Requirements

* Neovim 0.11 or newer
* [Lore](https://github.com/darcsix-systems/lore) 1.0.0 or newer, installed so `lore` is on your PATH

`:checkhealth lore` says what is missing.

## Installation

```lua
vim.pack.add({ { src = "https://github.com/darcsix-systems/lore.nvim", version = vim.version.range("^1") } })
```

or lazy.nvim:

```lua
{ "darcsix-systems/lore.nvim", ft = { "markdown", "asciidoc" } }
```

Nothing runs until you use a command, and nothing is mapped. `require("lore").setup()` is optional
([ADR 0003](docs/adr/0003-start-lore-lsp-on-demand-autostart-as-an-option.md)).

## Use

1. Open a Markdown or AsciiDoc file in a docs repo and run `:Lore preview`. Lore starts and a browser tab opens.
2. Type. The preview changes as you go, without saving. Move around and it keeps your line in view.
3. Switch to another Markdown or AsciiDoc buffer and the preview follows.
4. `:Lore stop` stops Lore. The page says the editor has gone.

A mapping, for example in `after/ftplugin/markdown.lua`:

```lua
vim.keymap.set("n", "<localleader>p", "<Plug>(lore-preview)", { buffer = true })
```

Options, and what to do when something goes wrong: `:help lore`.

## Documentation

* Decisions: [docs/adr](docs/adr/README.md)
* Behaviours and test coverage: [docs/BEHAVIOURS.md](docs/BEHAVIOURS.md)
* In Neovim: `:help lore`

## Development

```sh
make test         # tests in a child Neovim, against tests/fixtures/fake_lore.py
make check        # ADR check + behaviour traceability + tests
make lint         # stylua --check and luacheck, when installed
LORE_NVIM_LORE=~/lore/bin/lore.mjs make integration   # against a real lore (not run in CI)
```

## Licence

Apache License 2.0 (`LICENSE`), like Lore.
