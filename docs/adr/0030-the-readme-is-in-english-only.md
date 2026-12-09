# 0030. The README is in English only

- Status: Accepted (owner's decision of 2026-12-09; amends point 4 of [ADR 0009](0009-interface-and-documentation-languages.md)
  and the part of [ADR 0028](0028-the-wiki-is-in-english-only.md) that kept `README.it.md`)
- Date: 2026-12-09

## Context

[ADR 0009](0009-interface-and-documentation-languages.md) made `README.it.md` the Italian front page, and
[ADR 0028](0028-the-wiki-is-in-english-only.md) kept it when the wiki became English only. Every change of features or
status had to be written twice, and the two files had the same structure and content, so the second one only cost
upkeep.

On 2026-12-09 the owner decided: *"il readme deve essere solo in inglese"* (the README must be in English only).

## Decision

1. `README.it.md` is removed. `README.md` already covered everything in it, section by section.
2. Every link and rule that required it is removed: the language switcher, `CLAUDE.md`, the pull request template, the
   docs check of `tools/check_pr_docs.py`, the release checklist and the roadmap texts.
3. Unchanged: the specification in `docs/specs/` stays in Italian, and the `itIT` interface locale stays.

## Alternatives considered

- **Keep `README.it.md`**: one more file to keep accurate on every release, for no new information.

## Consequences

- Positive: one front page to keep true; a shorter docs rule for every pull request.
- Negative: Italian players read the README in English. The Italian interface remains.
