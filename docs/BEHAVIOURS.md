# Behaviours

Every behaviour has a stable ID, a status, the ADR that governs it, and tests that mention the ID.
Checked by `tools/traceability/check_traceability.py` (`make trace`). Statuses: `planned`, `implemented`, `deprecated`.
Write behaviours as observable given / when / then statements, including failure and edge cases.

| ID | Behaviour (given / when / then) | ADR | Status |
|---|---|---|---|
| B-CORE-001 | Given a fresh Neovim, when the module is required, then it exposes a version string and sets no globals. | - | implemented |
| B-CORE-002 | Given defaults, when setup is called with options, then they are merged over the defaults. | - | implemented |
