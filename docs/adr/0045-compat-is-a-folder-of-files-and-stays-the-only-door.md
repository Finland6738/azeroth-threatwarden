# 0045. Compat is one table in several files, and they stay the only door to the game

- Status: Accepted (the owner's yes of 2027-01-02 to group 1 of [M29](../roadmap/M29-refactor.md), SPEC-09 Q174). Amends how ARC-02 of
  [SPEC-01](../specs/SPEC-01-platform-architecture.md) is written, not what it asks
- Date: 2027-01-02

## Context

Every game API goes through Compat (ARC-02), and only `Core/Compat.lua` named one. That file had grown to 3 172 lines, the longest of the addon, and 48 of the
301 commits had touched it. 84 other files read `ns.Compat`. A test, `Tests/test_api_boundary.lua`, holds the rule, and it named that one path about twenty times.

Each file more costs memory at the login, about half a KB, because a helper used in two files is held twice. 5.9 KB were free under the limit of 4 233.

## Decision

1. **The rule is now: only `Core/Compat.lua` and the files of `Core/Compat/` name a game API.** Everything else of ARC-02 stays.
2. **`ns.Compat` stays the one public table.** Each file adds its functions to it. No reader changes, and no file is asked for by name.
3. **Eight files by topic:** `Core/Compat.lua` (the five answers, secret values, the guarded call, the shared helpers), then in `Core/Compat/` `Catalogue`, `Client`, `Units` (with the group
   and the game's raid frames), `Spells`, `Plates`, `Player` and `Range` (with the threat read and the target buttons). None passes 700 lines.
4. **They load where Compat loaded:** after the Bus and before the locales, which ask it the language of the client.
5. **The helpers they share pass through a private table, `ns.CompatParts`.** Each file takes what it needs in locals, so a call does the same work as before. The last file
   removes the table: nothing else may read it.
6. **The test lists the eight files by name.** A new file of `Core/Compat/` is treated as any other file, and refused, until it is added to that list.

## Alternatives considered

- **Leave one file.** Nothing to pay, but the file that changes most often stays the longest.
- **A table for each topic (`ns.Units`, `ns.Spells`).** 84 files would change for the same result.
- **Keep the private table.** 1 to 4 KB more, and a second door that other files could use.
- **A rule on the folder's name instead of a list.** A file put there by mistake would be allowed to name the game without anybody deciding it.
- **Six or seven files.** 0.6 to 0.9 KB less, but the catalogue would stay with the helpers or the spells with other topics. Eight leave enough for the next step.

## Consequences

- Memory after loading goes from 4 226.72 to 4 230.76 KB, 4.04 more. The limit does not move: 2.24 KB are left for M29.4.
- The same 1 008 names and types; old and new gave the same answers and made the same calls of the game in every case compared (M29.3). One line of `/atw debug`, the counters of the threat reads, asks
  the public table for them, because the catalogue loads before the threat read: one instruction more.
- A helper needed by two topics is put in `ns.CompatParts` by the first and taken by the second. A file cannot use at load what a later one makes.
- Older specifications and decisions that say `Core/Compat.lua` mean Compat, all its files.
- Not tried in the game.
