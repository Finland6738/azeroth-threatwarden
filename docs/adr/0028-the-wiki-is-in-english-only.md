# 0028. The wiki is in English only

- Status: Accepted (owner's decision of 2026-12-08; amends point 4 of [ADR 0009](0009-interface-and-documentation-languages.md)
  for the user manual only)
- Date: 2026-12-09

## Context

[ADR 0009](0009-interface-and-documentation-languages.md) made the user manual bilingual: every `docs/wiki/<Page>.md`
had an Italian twin `<Page>-it.md` with the same images, checked by `tools/check_docs.py`. By `v0.18.0` that meant 17
pairs of long pages to keep in step, two sidebars, and Italian previews next to the English ones. The cost grew with
every feature, and the two languages could drift apart in what they said about the addon.

On 2026-12-08 the owner decided: *"la wiki deve essere solo in inglese"* (the wiki must be in English only). At the
same time the owner reported that the links of the published wiki Home were broken. The cause was wiki links of the
form `[[Text|Page]]` inside table rows: in GitHub Flavored Markdown the `|` splits the table cell, so the link shows as
`[[Text` and leads nowhere.

## Decision

1. **The user manual in `docs/wiki/` is in English only.** No `<Page>-it.md` page is kept, and none may come back:
   `tools/check_docs.py` fails on any `docs/wiki/*-it.md`. The wiki sync removes the published Italian pages at the
   next publication, because they are no longer in `docs/wiki/` ([ADR 0007](0007-github-wiki-generated-from-docs-wiki.md)).
2. The wiki shows the **English** design previews. The Italian previews stay in `docs/specs/mockups/previews/` for the
   Italian README and the CurseForge page ([ADR 0013](0013-design-previews-original-art-invented-data.md)); the
   wiki may show one of them to illustrate the Italian interface.
3. **Wiki links that cannot break.** Inside a table a wiki page is linked as `[Text](Page)` (or `[Text](Page#anchor)`),
   never `[[Text|Page]]`. `tools/check_docs.py` fails on a `[[…|…]]` link in a table row and on a link to a wiki page
   that does not exist.
4. **Unchanged:** the interface stays in English by default with Italian (points 1–3 and 5 of ADR 0009);
   `README.it.md` stays the Italian front page (removed later by [ADR 0030](0030-the-readme-is-in-english-only.md)); the specification in `docs/specs/` stays in Italian; code, ADRs,
   CHANGELOG, issues and pull requests stay in English. A future interface language does not add a wiki language.

## Alternatives considered

- **Keep the twins**: the owner's decision rules it out; it also doubled every manual change.
- **An Italian summary page**: still one more page to keep accurate; `README.it.md` already serves Italian readers.

## Consequences

- Positive: one manual to keep accurate; shorter pull requests; no drift between two languages; the broken links
  cannot come back unnoticed.
- Negative: Italian players read the manual in English. `README.it.md` and the Italian interface remain.
