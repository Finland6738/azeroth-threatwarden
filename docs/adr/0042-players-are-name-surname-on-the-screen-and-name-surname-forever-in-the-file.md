# 0042. Players are *Name Surname* on the screen and *Name-Surname-Forever* in the file

- Status: Accepted (the owner's rule for all their addons and their go for this step, 2026-12-31; not tried in the game)
- Date: 2026-12-31

## Context

A character of WoW Forever has a name and a surname, and there are no realms. The addon showed and saved the first answer of
`UnitName`, which is the first name alone: two companions called Anna looked the same, and in an export with replaced names they
were one player. The shared library saw in the game on 2026-12-27 that for the player the second answer of `UnitName` is the
surname and that the realm is empty (azeroth-lib, ADR 0007). For other players nobody has seen it yet.

The owner's rule: on the screen *Name Surname*, in the files *Name-Surname-Realm*, with `Forever` as the realm.

## Decision

- `Compat.Unit.Name` and `Compat.Plates.FillName` add the second answer after a space when the unit is a player, there is no realm, and the
  answer can be read. Otherwise the name is what it was. A surname is never guessed.
- `Session.SavedName` writes the form of the file and `Session.NameOf` reads it for the screen. They are the only two places that know it.
  The recorder uses the first for players only, an enemy player included; pets, mobs and companions that are no players keep their name.
- An export shows *Name Surname*: it is a text the player reads and copies.
- `/atw debug` also takes out other players written as in the file.
- **What is already saved is not converted.** Those are first names alone and cannot be completed for certain. This is true for the player's own
  too: a recording does not say which character made it, and the recordings are of the whole account. They are read as before.
  So there is no new schema.

## Alternatives considered

- **Two fields, name and surname.** The rule asks for one form in all the owner's addons, and a second field in each entry weighs more.
- ***Client* of `azeroth-lib`.** It has the player's own identity, and the memory after loading has a few KB free
  ([ADR 0039](0039-only-jobs-of-azeroth-lib-is-taken-now.md)). About thirty lines do this job.
- **Completing the old names from the group of today.** A name could be given to the wrong person.

## Consequences

- Names are longer: a narrow column cuts them, and the tooltip of the row has them whole.
- A recording holds the surnames of the companions, still on the player's computer only.
- An older version of the addon shows the new names as they are in the file.
- To make room, the table of the game's functions in `Core/Compat.lua` keeps its entries by position: after loading the addon takes 4 KB less
  than before, with this change in.
