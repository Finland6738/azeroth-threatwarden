# M28 — The kit

**Goal:** the addon takes its tools, look and widgets from `azeroth-kit`, the common base of the owner's addons
([ADR 0038](../adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)), in two rounds
([ADR 0044](../adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)).

**Exit criterion:** round 1: the kit is in the repository at its tag, and the player and the game notice nothing. Round 2 gets its criterion with its steps.

| Step | What it does | Memory after loading |
|---|---|---|
| M28.1 The kit enters | the kit at `v1.0.0`, fetched and checked; not loaded, not in the package | as before, 4 230 KB |
| Round 2 | what to make again with the kit: not planned, decided with the owner | to be measured |

### M28.1 — The kit enters
- Branch: `step/m28-1-kit-enters`
- Spec: ADR 0044
- Scope: the external in `.pkgmeta`, `tools/kit.py`, `kit.toml`; one fetcher; `kit.py check` among the local checks; the kit kept out of the package and of a local install.
- Done when:
  - [x] An empty copy of the repository fetches everything with `tools/kit.py fetch`, and `tools/kit.py check` passes.
  - [x] The package made by the packager has the same files as before, and `tools/check_package.py` fails if the kit would ship or be loaded.
  - [x] The memory after loading has not moved, and no file of the addon changed.
- Real client: nothing new.
- *Done (2027-01-01)*: as above. No theme, widget, mock client or tool of this repository was replaced, but the download of `tools/fetch_libs.py`.

## Before round 2

- **The memory.** The estimate is in [M27](M27-reports-on-demand.md#what-is-left-before-the-kit); the kit now has its first tag, so it can be measured. The ceiling and the
  Settings in a folder of their own are the owner's ([SPEC-09 Q169](../specs/SPEC-09-risks-open-questions.md)).
- **What the step that loads the kit removes:** the entry of the kit in `ignore:` of `.pkgmeta`, and `KIT_HELD` with its uses in `tools/check_package.py`.
