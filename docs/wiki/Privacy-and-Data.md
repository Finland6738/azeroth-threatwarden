# Privacy and Data

Azeroth Threatwarden works **only on your computer**.

- **No network.** No addon messages to other players, no internet, no telemetry.
- **Nothing in chat, with one exception that you turn on yourself:** the
  [crowd control announcement](#the-crowd-control-announcement). With it off, as it starts, the addon never posts in
  party, raid or public chat.
- **What it keeps.** Your settings and the recordings of your fights (the threat samples, the
  events and the names of the group members in that fight, which the report needs). They are stored in the game's
  saved variables on your computer (`<WoW folder>/_forever_/WTF/Account/<account>/SavedVariables/`).
- **Limits.** Recordings have a limit you can change; the oldest are removed first.
- **Deleting.** You can delete one recording or all of them from the addon.
- **Exports** are the only way your recordings leave the game, and only through your hands: a text in a box
  that you copy with Ctrl+C. The addon writes no file, does not touch your clipboard and posts or sends nothing. A text
  can hold the **names of your group** (a fight, its events and its readings), the names of enemies and zones, classes,
  roles, dates and the recorded numbers. It never holds character identifiers (GUIDs), your settings or the diagnostic
  report. The box warns you about the names, and *Replace names with Player 1, Player 2…* writes *You*, *Player 1*,
  *Pet 1*… instead; enemy and zone names, classes and roles stay. See [[Threat Analytics|Threat-Analytics]].

## The crowd control announcement

> **Not available yet.** It is switched off in the released versions and arrives with `v0.23.0`, off by default.

With the option on, when you suffer a crowd control the addon writes **one chat message, under your name**, to your
party or raid (or in *Say* inside instances, if you choose it). **Other players read it.** It says that you are crowd
controlled; the type, your health and the time left are added only where the game lets an addon read them, which its
documentation says is not the case today. It never holds names, spells or links. What it says and when it is silent:
[[Settings|Settings#crowd-control-announcement]].

The rules behind this are in [ADR 0001](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/adr/0001-local-only-addon-no-network.md)
and [ADR 0033](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md).
