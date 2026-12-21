# 0034. The player's feature switches reuse each function's own key, and turn on nothing optional

- Status: Accepted (M23.1, the data built in M23.2; three points asked to the owner, [SPEC-09 Q157–Q159](../specs/SPEC-09-risks-open-questions.md))
- Date: 2026-12-15

## Context

The owner asked on 2026-12-10 for an on/off switch for every function, so that the player decides what is active
([#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223)). The plan of M23 proposed one card in the
Settings page, every switch saved in the role profiles, a new account schema with a migration, and a new Bus event.

M23.1 read the code and measured a prototype:

- of the 39 functions a player sees, 27 already have a key that turns them on (`alerts.enabled`, `plates.enabled`, …);
- those keys live in three places on purpose: some in the role profiles ([ADR 0020](0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md)),
  the nameplates and Vigilwarden per account, the mob window per character, and the crowd control announcement never in
  a profile ([ADR 0033](0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md));
- 11 of the 39 are off in a new installation, the announcement among them, which writes where others read;
- the Settings page already costs 902 400 of the 1 000 000 instructions a frame may cost; with 39 more rows, 1 202 900;
- turning the plates on has 1 100 instructions of room left.

## Decision

1. **One key per choice.** A function that has a key keeps it, and the new page and the function's own card write the same
   one. Only the 12 functions without one get `settings.features.<id>`, on by default, which is how they are today.
2. **A key stays where it lives.** New keys go where the other settings of the same function are: four in the role
   profiles, eight per account. No existing key moves.
3. **No new account schema and no migration step.** Nothing is transformed and no older version would damage a choice. A
   new schema would only make the settings and the recordings read-only for a player who goes back one version
   ([ADR 0005](0005-embedded-ace3-savedvariables-and-schema-versions.md)).
4. **Nothing turns itself on.** Functions that are off by default are *optional*. The page's button turns on the others and
   leaves the optional ones as the player left them, and its label says so. The announcement is turned on only by its own
   switch.
5. **A page, not a card**: *Features*, between *Settings* and *Info*, built the first time it is opened.
6. **The player's switch is not the developer's.** `Core/Features.lua` is never written at run time. *Monitor off* closes the
   window and its requests for readings; it does not turn off the reading itself, which other functions need.
7. **Off stops the game events, the ticks, the frames, the reads and the writes**, and the shared parts stop with the last
   function that needs them. No new Bus event: each module already listens for the change of its own key.

## Alternatives considered

- **A second key for every function**: two places could disagree, and a player would have to know which one wins.
- **Every switch in the profiles**: a change of role would turn plates, comforts and reports on and off; for the
  announcement it is forbidden.
- **A card in the Settings page**: over the frame budget, and at the end of sixteen cards.
- ***Turn all on* that means all**: it would open windows, draw over the game's raid frames and, for the announcement, write
  to other players after one click.
- **Writing `Core/Features.lua`'s table from the setting**: the shortest code, but it stops what others depend on and
  mixes *unfinished* with *unwanted*.

## Consequences

- A player finds every function in one place, and a function's card never says something else.
- The page must say which choices follow the role and which do not: one line at its top.
- Each later function adds its row: a test fails for a developer switch with no row and no written reason.
- Adding an *optional* function never changes anything for a player who updates.
- Not verified in the game: the cost of a mostly-off addon, the plates turned on and off in a fight, the keyboard.
- Detailed design: [SPEC-03 §8](../specs/SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23) (Italian).

## Update (2026-12-21, M25.6): the fortieth row

The list has a fortieth row, `news` (*What's new after an update*, key `features.news`, no module), in a last card *The addon*
([ADR 0036](0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)). Its developer's switch `news` is off, and a row marked `unseen` is not
shown while its switch is off (`FeatureToggles.Shown`): the page has 39 rows in seven cards, `/atw debug` counts 39 and the button
*Turn on all but the optional* does not write its key, until M25.R turns the switch on. Unlike the other rows it takes effect at the next login, not at
once, because the popup never opens in the middle of a session.
