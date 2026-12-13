# Record architecture decisions

* Status: accepted
* Date: 2026-12-10
* Deciders: darcsix-systems
* Supersedes:
* Superseded by:

## Context and problem statement

Design decisions (protocol, language, test strategy, UI approach) are expensive to reverse and easy to forget the reasons for.
We want a lightweight, reviewable record that is written before implementation.

## Decision drivers

* Reasons must survive beyond the conversation that produced them.
* Decisions should be reviewable in git history, next to the code.
* The process must be cheap enough to follow every time.

## Considered options

* No records, rely on commit messages and memory
* A wiki or issue tracker
* ADRs as Markdown files in the repository (MADR style)

## Decision outcome

Chosen option: "ADRs as Markdown files in the repository", because they are versioned with the code, diffable, and can be checked by a script.

### Consequences

* Good, because every significant decision has a dated rationale with the alternatives considered.
* Good, because `tools/adr/scripts/adr.py check --immutable` enforces that accepted records are never silently edited.
* Bad, because each decision costs a short write-up before implementation starts.

### Confirmation

`make adr` runs in CI: numbering, statuses, supersession links, index freshness, and immutability of accepted ADRs.

## Pros and cons of the options

### No records

* Good, because there is no overhead.
* Bad, because the reasons are lost.

### A wiki or issue tracker

* Good, because it is easy to edit.
* Bad, because it drifts from the code and has no immutability.

## More information

Workflow and rules: the `adr` skill. Documentation (ADRs, reports, developer docs) is Markdown; Neovim help (`doc/*.txt`) is vimdoc.
