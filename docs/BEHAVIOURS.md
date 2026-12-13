# Behaviours

Every behaviour has a stable ID, a status, the ADR that governs it, and tests that mention the ID.
Checked by `tools/traceability/check_traceability.py` (`make trace`). Statuses: `planned`, `implemented`, `deprecated`.
Write behaviours as observable given / when / then statements, including failure and edge cases.

| ID | Behaviour (given / when / then) | ADR | Status |
|---|---|---|---|
| B-CORE-001 | Given a fresh Neovim, when the module is required, then it exposes a version string and sets no globals. | - | implemented |
| B-CORE-002 | Given defaults, when setup is called with options, then they are merged over the defaults and the `lore` LSP config takes the command; options of the wrong type are refused with an error. | ADR-0003 | implemented |
| B-LSP-001 | Given the plugin is loaded and autostart is off, when a Markdown buffer opens and no command is used, then no lore client or server starts. | ADR-0003 | implemented |
| B-LSP-002 | Given a Markdown or AsciiDoc buffer, when `:Lore preview` runs, then the `lore` config is enabled, the client starts for the buffer, and Markdown and AsciiDoc buffers opened later attach to it. | ADR-0003 | implemented |
| B-LSP-003 | Given a server that reports a protocol version this plugin does not understand (or none), when it initializes, then an error names both versions and what to update, the client is stopped, and no preview is requested. | ADR-0002 | implemented |
| B-LSP-004 | Given `setup({ autostart = true })`, when a Markdown or AsciiDoc buffer opens, then the client attaches; other filetypes do not. | ADR-0003 | implemented |
| B-LSP-005 | Given a running client, when `:Lore stop` runs, then the server is shut down and exits, and buffers opened afterwards do not start it again. | ADR-0003 | implemented |
| B-PRV-001 | Given a Markdown buffer, when a preview is asked for (`:Lore preview` or `<Plug>(lore-preview)`), then `workspace/executeCommand` `lore.openPreview` is sent with the buffer's URI, and the link returned is passed to `open`; each request gets a new link. | ADR-0002 | implemented |
| B-PRV-002 | Given a buffer that is not Markdown or AsciiDoc, when a preview is asked for, then an error says so and nothing starts. | ADR-0002 | implemented |
| B-PRV-003 | Given lore answers `lore.openPreview` with an error, when a preview is asked for, then the error is shown with lore's message and nothing is opened. | ADR-0002 | implemented |
| B-PRV-004 | Given `open` fails, when a preview link arrives, then a warning shows the reason and the link, to open by hand. | ADR-0002 | implemented |
| B-CUR-001 | Given a preview has been opened from a client, when the cursor moves or another attached buffer is entered, then `lore/cursor` is sent with the buffer's URI and the 0-based line, once the cursor has rested for `cursor_debounce_ms`. | ADR-0002 | implemented |
| B-CUR-002 | Given no preview has been opened, when the cursor moves in an attached buffer, then no `lore/cursor` is sent. | ADR-0002 | implemented |
| B-CMD-001 | Given `:Lore` with an unknown subcommand, then an error lists the subcommands; command-line completion offers them. | - | implemented |
| B-HLT-001 | Given `:checkhealth lore`, then a missing command is an error with how to install, a lore without `lore lsp` is an error, and a lore with it is reported with its version and the protocol versions this plugin understands. | ADR-0002 | implemented |
| B-INT-001 | Given a real lore (`make integration`), when a preview is opened for a buffer with unsaved edits, then the link leads to `/follow`, lore renders the unsaved text, nothing is written to the file, and the link works once. | ADR-0002 | implemented |
