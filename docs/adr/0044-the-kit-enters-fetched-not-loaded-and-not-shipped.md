# 0044. The kit enters in two rounds: first fetched, not loaded and not shipped

- Status: Accepted (the owner's yes of 2027-01-01 to the kit in this addon and to the two rounds; that the game does not load it in the first round was proposed to them, without an objection). Applies [ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md); amends the fetcher of [ADR 0005](0005-embedded-ace3-savedvariables-and-schema-versions.md)
- Date: 2027-01-01

## Context

`azeroth-kit`, the common interface and tools of the owner's addons, has its first version, `v1.0.0`. It enters every addon in two rounds
([its plan](https://github.com/Finland6738/azeroth-kit/blob/v1.0.0/docs/roadmap/K4-addons.md)); Threatwarden is the first. Three facts decide how:

- Loaded and not used, its core would take about 1 200 KB of memory. The addon weighs 4 230 KB, with a limit of 4 233.
- The files of it that ship are about 13 MB (fonts, icons, shapes), useless to a player while nothing loads them.
- `tools/fetch_libs.py` and the kit's `tools/kit.py fetch` both download what `.pkgmeta` lists, and each writes its own mark in the folder. The first would delete what the second
  put there and download it again, and `kit.py check` would then fail.

## Decision

1. **Round 1, now.** The kit is an external of `.pkgmeta` at a tag, in `AzerothThreatwarden/Libs/AzerothKit`, with its `tools/kit.py` (an exact copy, never edited) and a `kit.toml`. No TOC and
   no `embeds.xml` names it. Nothing changes for the player.
2. **One fetcher, `tools/kit.py fetch`.** `tools/fetch_libs.py` stays as a thin door: the old command, which hands the download to `kit.py`, and the list of the externals in the shape our checks read, also
   parsed by `kit.py`.
3. **It stays out of the package** with one entry in `ignore:` of `.pkgmeta`, `AzerothThreatwarden/Libs/AzerothKit`, with no slash and no comment at its end. `tools/check_package.py` (`KIT_HELD`) fails if the kit
   would ship or if the game would load it. `kit.toml`, at the root, has an entry of its own: without it, it would ship. `tools/install_addon.py` leaves out the same files.
4. **`kit.py check` is a local check** of `tools/ship_step.py`: one tag everywhere, the copy untouched, `tools/kit.py` the one of the kit, no local kit in use. `kit.py fetch` runs just before it, for a working copy that has no libraries yet.
5. **Round 2, later and decided with the owner:** which tools, look and widgets to make again with the kit. The step that loads it removes the `ignore` entry and `KIT_HELD` with its uses.
   From now on every new tag of the kit is taken, with `tools/kit.py raise <tag>`.

## Alternatives considered

- **Load the kit at once.** 1 200 KB for every player and nothing to see.
- **Ship it without loading it.** A larger download for nothing, or no release until round 2.
- **Delete `tools/fetch_libs.py`.** About forty files name it, most of them checklists already written. They would all change for a command that means the same.
- **Keep both fetchers and teach ours the new mark.** Two programs that must agree on a file, for ever.
- **Do not list the kit in `.pkgmeta`.** Then the tag would be written somewhere else, and `kit.py` reads it only there.

## Consequences

- The tag is `v1.2.0` since 2027-01-02 (`v1.1.0` earlier that day), raised with `tools/kit.py raise`: nothing else of this decision changes.
- Tried with the packager the release workflow pins (`release.sh` v2.7.0), on a copy of the repository and without publishing: the package is the one of before, file by file: 364 files, 14.5 MB, 5.3 MB compressed. Without
  the entry the kit would add 223 files and 13.1 MB, 1.2 MB compressed.
- The packager still downloads the kit to build a release, and leaves an empty folder `Libs/AzerothKit` behind.
- The tools need Python 3.11 or later, as the kit does.
- The first fetch after this change downloads the libraries again, once: the old marks are recognised and replaced.
- A working copy takes about 28 MB more on the disk of the developer.
- The reader of `ignore:` in `tools/check_package.py` now keeps a comment at the end of a line as part of the value, as the packager does: such an entry leaves nothing out.

## Update (2027-01-02): round 2 is open, and the tools are the kit's (M28.2)

The owner opened round 2. The first step takes the tools. A rule or a habit of this addon that the kit has no setting for stays in a small
file of `tools/` that loads the kit's tool and adds it (`tools/kit_bridge.py`); the exceptions the kit's checks allow are in `kit.toml`, each
with its reason. The copy of the kit is never edited. Nothing of the kit is loaded by the game yet: point 3 stays until M28.4. The test runner
stays ours until M28.3.
