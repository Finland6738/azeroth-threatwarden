# 0033. One chat message for each crowd control, if the player asks for it

- Status: Accepted (owner's decision of 2026-12-14; amends [ADR 0001](0001-local-only-addon-no-network.md), point 3)
- Date: 2026-12-14

## Context

ADR 0001 says that nothing is ever posted in party, raid or public chat automatically, and that an *announce* feature
needs its own ADR and is off by default. On 2026-12-14 the owner approved one: when the player suffers a crowd control
(a stun, a fear, a root…) the addon tells the group, with the type, the player's health and the time left, each only when
the game lets the addon read it, and a fixed sentence otherwise.

What the client gives (API dump, build 70170; the client's own API documentation, build 71346):

- a new crowd control on the player is an event, `LOSS_OF_CONTROL_ADDED`;
- its type and time, and the player's health, are documented as **always secret** for an addon; a secret value is never
  read ([ADR 0003](0003-data-reliability-categories.md)) and the game refuses it in a chat message;
- the game closes the chat to addons at times (`C_ChatInfo.InChatMessagingLockdown`), boss fights among them.

## Decision

1. **One kind of message, and nothing else.** The addon may write in chat that the player is crowd controlled. No threat,
   no alert, no report, no pool alert and no mention of the addon is ever written where others can read it. Another
   message needs another ADR.
2. **Off by default**, turned on by the player in its own card, which says that others will read it.
3. **Once for each crowd control**, and again for each new one. An update of the one in force repeats nothing, and the
   effects of one spell give one message.
4. **Party or raid chat; say only inside instances.** Never yell, emote, whisper, guild, a channel or a raid warning.
   Silent when alone, when dead, in battlegrounds and arenas.
5. **Only what was read.** The type, the health and the time are in the message only when the game gave a readable value:
   never an estimate, a placeholder, a spell name or another player's name.
6. **Never late and never insisting.** While the chat is closed to addons nothing is sent and nothing is queued; if the
   game blocks the call, the announcement stops until the next `/reload`.
7. **One door.** Only `Core/Compat.lua` calls `SendChatMessage`, only `Data/ControlNotice.lua` asks for it, and it accepts
   the three channels only. A test checks all three.

## Alternatives considered

- **Keep ADR 0001 as it was** and show the crowd control only to the player: the game does that already, and the owner
  wants the group to know.
- **An addon message** read by the others' Threatwarden: it would reach only players with the addon, and ADR 0001 point 1
  stays closed to addon traffic.
- **A queue** that sends when the chat opens again: the message would be false by then.
- **Estimating the health or the time**, or guessing the type from its priority: invented data.

## Consequences

- Positive: a healer learns that a player cannot act, also without the addon and without voice chat.
- Negative: with today's client the message will nearly always be the fixed sentence, because the rest is secret; where
  the chat is closed to addons, the announcement is silent.
- The statements *nothing is posted in chat* of the README, the wiki, `docs/ARCHITECTURE.md` and the CurseForge text gain
  *unless you turn on the crowd control announcement* in the step that builds its card (M24.4).
- Not verified in the game: that the event arrives, that the group receives the message, that *say* works inside
  instances, and when the chat is closed. The owner decided against a probe question; the M24 checklist covers it.
- Detailed design: [SPEC-12 §1](../specs/SPEC-12-cc-announcement-and-pool-alert.md#1-lannuncio-del-controllo) (Italian).
