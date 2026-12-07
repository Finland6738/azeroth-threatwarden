# 0027. Call icons are chosen from the mob's identity, never sent

- Status: Accepted (owner's decision of 2026-12-06, SPEC-00 D62; written in M18.1 on 2026-12-07; to verify in the game:
  probe P17, two players in the same pull)
- Date: 2026-12-07

## Context

On 2026-12-06 the owner asked for **call icons** on Threatwarden's plates: an icon of the addon's own on each engaged
enemy that a non-tank took from the tank, different from the other loose mobs, with a glossary of short names to call
the mob in voice chat (*kill the Flame*, *uccidete la Fiamma*). The icons must not be icons already used in the game,
and everyone with Threatwarden must see the same icon on the same mob.

Two players' clients do not talk: Threatwarden sends no addon message and uses no network
([ADR 0001](0001-local-only-addon-no-network.md)). The game's own way of marking a mob for everyone, the raid target
markers (`SetRaidTarget`), is a game icon and a game action that the whole group sees: the owner excluded it.

What each client can read about a mob (the API dump of Forever, build 70170, [ADR 0002](0002-wow-forever-target-and-api-dump.md)):
`UnitGUID(unit)` gives the mob's GUID (*nilable*; `C_Secrets.ShouldUnitIdentityBeSecret` says whether identity queries
give secret values). A creature's GUID (`Creature-0-<server>-<instance>-<zone>-<npc>-<spawn>`) is assigned by the server,
so it is the same on every client. `UnitCreatureID` and `C_CreatureInfo.GetCreatureID` give only the kind of creature,
the same for every copy of a mob. `UnitIsUnit` and `C_Secrets.CanCompareUnitTokens` compare two tokens on one client
only.

## Decision

1. **Each client chooses alone, from the mob's GUID.** A pure function of the GUID's spawn part gives a stable value
   (`CallIcons.Value`: the spawn read as a hexadecimal number modulo the prime 65521, mixed by multiplying by 40503
   modulo 65521), and the value gives a preferred icon in a fixed glossary order (`value mod n + 1`). No message, no
   game action, nothing in chat ([SPEC-10 §16.3–§16.4](../specs/SPEC-10-nameplates.md#163-il-valore-stabile-del-mob-una-funzione-pura)).
2. **Collisions are settled by a fixed rule over the loose mobs a client knows.** Ordered by value (then by key), each
   mob takes its preferred icon if free, so the lower value keeps it; the others then take the next free icon after
   their preferred one. The result depends only on the set of GUIDs, the glossary order and its size, never on the
   order of events: two clients that know the same loose mobs show the same icons. Two clients that know different
   loose mobs may differ on the mobs of a collision; this is counted in `/atw debug` and written in the manual
   ([SPEC-10 §16.5](../specs/SPEC-10-nameplates.md#165-la-regola-dello-scontro-q101), SPEC-09 Q101, Q107).
3. **The glossary order, its size and the two constants are a contract between clients.** They change only with a new
   version, written in the changelog and the manual; no setting changes them.
4. **An icon only on a mob a non-tank holds, by the mob's fact.** Who holds the mob and whether that unit is a
   designated tank come from what the plates already know (the monitor's and the tracker's rows, or the player's own
   read when the player holds it); the player's own badge does not decide (SPEC-09 Q100). No designated tank, no
   known holder, or the player's pet as the holder: no icon (Q103, Q108).
5. **Unknown is no icon.** A secret or `nil` GUID, a key without a GUID, a GUID that is not a creature's or whose spawn
   is not hexadecimal: no icon, with a counted reason, never an icon chosen from a name, a creature kind, a level or a
   token number ([ADR 0003](0003-data-reliability-categories.md)). The icon's category is *calculated*.
6. **A GUID never leaves memory.** Not on the Bus, in `/atw debug`, in saved data, in a recorded session or an export:
   only plate tokens, glossary indexes, reasons and counts. The probe's check P17 compares two players by the
   creature number and the icon, never by the GUID.
7. **Our own art only.** The icons are drawn by the project's tools; none is a raid marker, a classification icon of
   the plates or any game texture; the colour is never the only sign ([ADR 0013](0013-design-previews-original-art-invented-data.md),
   [ADR 0015](0015-interface-follows-the-ecosystem-style.md)).

## Consequences

- Call icons need no message and cannot be seen by a player without Threatwarden; the manual says so.
- Where the game hides mob GUIDs on the plates (P17 may find it in raids), there are no icons at all, for anyone: the
  card says *Mob identity hidden by the game*. The addon never falls back to a guess.
- A client that does not see one of two colliding mobs may call the other one by the same name; with 12 icons a pair
  of loose mobs collides about once in 12. The alternative (the icon from the value alone, never settled) would give
  two loose mobs the same icon on every client; the owner decides in Q101 and Q107.
- An icon may change while its mob stays loose, when a mob with the same preferred icon and a lower value becomes loose
  (Q107): the price of the same icons for everyone.
- Players on different versions with a different glossary may see different icons: releases that change the glossary
  say so.
- The cost is one more small calculation in `Data/PlateThreat.lua`'s pass, with no read of its own
  ([SPEC-10 §16.12](../specs/SPEC-10-nameplates.md#1612-costo)).
