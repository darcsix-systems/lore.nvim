# Changelog

## Unreleased

- **Live preview.** `:Lore preview` (and `<Plug>(lore-preview)`) starts `lore lsp` and opens Lore's follow page for the
  buffer: unsaved text, as you type, following the buffer you are in and the cursor line. `:Lore stop` stops it.
  Needs Lore with editor protocol 1.
- Starts on demand; `setup({ autostart = true })` attaches at once. Options `cmd`, `open` and `cursor_debounce_ms`.
- Refuses a Lore whose protocol it does not understand, saying which side to update.
- `:checkhealth lore`: the command, Lore's version, and whether it has `lore lsp`.
