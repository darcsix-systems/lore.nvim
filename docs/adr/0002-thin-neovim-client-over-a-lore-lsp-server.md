# Thin Neovim client over a lore lsp server

* Status: accepted
* Date: 2026-12-10
* Deciders: darcsix-systems
* Supersedes:
* Superseded by:

## Context and problem statement

Lore (darcsix-systems/lore) is a local-first app for reading, editing and exporting Markdown and AsciiDoc docs. Its
browser editor has a live preview drawn by the same pipeline that makes the PDF, typing help in diagram blocks
(timeline, timing, register, memory, block, state, logic), rename with link updates, image paste, search, `lore check`
and PDF export. About 13,000 lines of TypeScript, most of it rendering and diagram drawing.

We want the same authoring experience from Neovim. Where should the logic live, and how do Neovim and lore talk?

## Decision drivers

* The preview must match the PDF exactly. Lore's promise is that what you see is what you export.
* One implementation of the diagram vocabularies, validation and link rules, not two that drift.
* Keep lore's security model: local only, no network, a one-time browser link, cross-origin changes refused.
* Use Neovim's native machinery (`vim.lsp`, `vim.diagnostic`, completion, snippets, quickfix) rather than custom UI.
* Diagrams are SVG; Neovim cannot show them reliably in a terminal (kitty graphics and tmux are fragile).

## Considered options

* Re-implement rendering and editing help in Lua inside Neovim
* Plugin calls lore's existing HTTP API with a new token
* Lore gains a `lore lsp` language server over stdio; the plugin is a thin client

## Decision outcome

Chosen option: "`lore lsp` over stdio, thin plugin", because it keeps one implementation in lore, gives lore the
unsaved buffer text through standard `didChange` notifications without a new authenticated channel, and maps lore's
editor features onto standard LSP capabilities.

Split of responsibilities:

| Lives in lore (`lore lsp`) | Lives in lore.nvim |
|---|---|
| Rendering, preview server, follow mode in the browser view | Start and attach `lore lsp` for markdown and asciidoc buffers |
| Completion, snippets and diagnostics for diagram blocks | `:Lore` commands and `<Plug>` mappings |
| `lore.check` as diagnostics, rename with link edits | Send the cursor line for scroll sync |
| `workspace/executeCommand`: `lore.openPreview`, `lore.exportPdf`, `lore.search`, `lore.saveImage`, `lore.check` | Picker for search results; read clipboard images and hand them to `lore.saveImage` |
| Protocol version reported at `initialize` | Refuse a protocol it does not know; `:checkhealth lore` (lore found, versions, `lore doctor`) |

The plugin and lore are released from separate repositories, so the custom part of the protocol (commands and the
cursor notification) is versioned. The server reports a `protocolVersion` in its `initialize` result; the plugin states
the range it supports and refuses others with a message naming both versions.

### Consequences

* Good, because the preview is lore's own, so it matches the PDF.
* Good, because diagram help, check and rename are written once, and other editors can use the server too.
* Good, because stdio keeps lore's no-network, one-time-link model unchanged.
* Bad, because most of the work is in lore, not this repo, and the plugin does nothing without an installed lore.
* Bad, because two repositories must agree on a protocol; a mismatch is caught at start-up, not prevented.

### Confirmation

* Behaviours for the version check and the preview round trip, with tests against a real `lore lsp` in CI.
* First milestone: `lore lsp` with preview follow mode and scroll sync, and the plugin starting it.

## Pros and cons of the options

### Re-implement in Lua

* Good, because no dependency on Node or lore.
* Bad, because Lua has no AsciiDoc, Mermaid, Shiki or KaTeX; every diagram drawer would be rewritten.
* Bad, because a second renderer drifts from the PDF.
* Bad, because the SVG output still needs a browser or fragile terminal graphics.

### Plugin calls the HTTP API with a token

* Good, because lore's API already exists.
* Bad, because the API only sees saved files; the preview follows lore's own browser editor.
* Bad, because a reusable token deliberately weakens the one-time link and same-origin checks.
* Bad, because completion and diagnostics would be custom UI instead of `vim.lsp`.

### `lore lsp` over stdio

* Good and bad as in the decision outcome and consequences above.

## More information

* Lore's design: `PLAN.md` sections 5 (architecture) and 6 (live preview) in darcsix-systems/lore.
* Adding `lore lsp` and follow mode is a change to lore that needs its own decision record in that repository.
