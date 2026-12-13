# Start lore lsp on demand, autostart as an option

* Status: accepted
* Date: 2026-12-13
* Deciders: darcsix-systems
* Supersedes:
* Superseded by:

## Context and problem statement

`lore lsp` (ADR 0002) is a Node process. Language-server plugins usually attach to every buffer of their filetypes as soon
as one opens. Markdown is opened constantly (READMEs, commit notes, other plugins' floating docs), and in protocol
version 1 the server only does something useful once a preview is asked for. When should the plugin start it?

## Decision drivers

* Nothing should run until the person uses the plugin (the convention of our plugins: no work at load or `require`).
* Once a preview is open, every Markdown and AsciiDoc buffer should follow it without further commands.
* Later protocol versions add diagnostics and completion, which are only useful if the server is already attached.

## Considered options

* Always enable the `lore` LSP config when the plugin loads
* Start on demand: the first `:Lore preview` enables it; `setup({ autostart = true })` enables it at once
* Never enable it; start a client for the current buffer only, on each command

## Decision outcome

Chosen option: "Start on demand, with `autostart` as an option", because it costs nothing until used, and after the
first preview it behaves like any language server (`vim.lsp.enable("lore")` attaches open and later buffers).
`:Lore stop` disables it again. The default changes to autostart only if a later protocol version makes the server
useful without a preview, which would need a new ADR.

### Consequences

* Good, because opening a README never starts Node.
* Good, because the configuration is an ordinary `lsp/lore.lua` that `vim.lsp.config("lore", ...)` can change.
* Bad, because a person who wants diagnostics from the start (later versions) has to set `autostart`.

### Confirmation

B-LSP-001 (nothing runs before a command), B-LSP-002 (preview enables the config) and B-LSP-004 (autostart).

## Pros and cons of the options

### Always enable

* Good, because it is what most LSP plugins do.
* Bad, because a Node process starts for every Neovim that opens Markdown, for nothing in version 1.

### Current buffer only

* Good, because it is the most frugal.
* Bad, because switching buffers would not follow the preview, which is the point of the follow page.

## More information

ADR 0002 for the split between lore and the plugin.
