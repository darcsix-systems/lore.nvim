# lore: working agreements

* **Decide before building.** Non-trivial design choices get an ADR first (`python3 tools/adr/scripts/adr.py new "Title"`; skill `adr`). Accepted ADRs are immutable; supersede them.
* **Every behaviour has an ID and tests.** Add the row to `docs/BEHAVIOURS.md` (`planned`), write tests whose names start with the ID, implement, then mark `implemented`. Never reuse an ID. Skill `behaviour-traceability`.
* **Run `make check` before committing.** It runs the ADR check, traceability check and tests.
* **Docs:** ADRs, reports and developer docs are Markdown; Neovim help is `doc/lore.txt` (vimdoc). Edit sections with `docs-sync`'s `md_section.py`, never by slicing strings.
* **Verify against the installed Neovim** (skill `nvim-runtime-docs-check`); test in a sandbox (skill `nvim-headless-testing`). Never touch the user's real nvim config/data.
* No default key mappings; expose `<Plug>` mappings. No work at `require` time.
* Repo: GitHub, `darcsix-systems/lore.nvim` (folder `~/projects/darcsix/`, skill `github-accounts`). No Claude attribution in commits.
* Companion to lore (`~/projects/darcsix/lore`). Rendering and editing logic belong in `lore lsp`, not here (ADR 0002).
