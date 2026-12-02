# 0025. Nameplate techniques are learned from ThreatPlates and Plater, and the code is rewritten

- Status: Accepted (owner's decision of 2026-12-02)
- Date: 2026-12-02

## Context

ThreatPlates and Plater both run on WoW Forever (`## Interface: 16001`), and their code shows what works on this
client: the order of the nameplate events, how the game's own plate is hidden when it is protected, how health and
casts are drawn from secret values, how a tank is recognised. The owner asked to take from them the way a plate is
created and filled, and to add Threatwarden's own parts on top.

The copy of ThreatPlates read on 2026-12-02 declares *GNU General Public License* in its TOC, without a version; the
copy of Plater has no licence file or licence line. [ADR 0012](0012-reuse-accord-and-unspoken-foundations.md) allows
copies only from the owner's own projects. Their code also calls the game from every file, keeps its colours and
texts in the code and has no offline tests, so it could not pass this project's rules as it is.

## Decision

1. **The techniques are taken, the code is not.** The steps of M14 and M15 read both addons to learn what to do and
   in which order, then write Threatwarden's own code in its architecture (`Core/Compat.lua` as the only door to the
   game, `UI/Theme.lua` for every colour, locale keys, offline tests).
2. **No file, function or table of theirs is copied or adapted**, and no asset.
3. **Each file that follows their technique says so** in its header, and the About page credits both addons.
4. **Copying is a separate decision.** Adapting code from ThreatPlates would first need its exact licence checked at
   its source and a new decision of the owner; for Plater, a licence that allows it.

## Consequences

- More work than adapting, and a plate that follows this project's rules from the first line.
- The API dump stays *consulted, never copied* ([ADR 0002](0002-wow-forever-target-and-api-dump.md)); the two addons
  are read the same way.
