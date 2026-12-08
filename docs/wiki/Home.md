# Azeroth Threatwarden

*Italiano: [[Italiano|Home-it]]*

![Azeroth Threatwarden logo](../../assets/logo-source.webp)

**Know your threat. Understand your mistakes. Prevent aggro loss.** Azeroth Threatwarden is a threat monitor, threat
coach and combat analysis addon for World of Warcraft: Forever.

> **Latest: [`v0.18.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.18.0)** adds **call icons**: a mob that a non-tank takes from the tank gets an icon on its plate and in the
> Dungeon Focus, the same for everyone with Threatwarden and with a name to call it by, with no message between
> players; not verified in the game.
>
> **[`v0.17.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.17.0)** adds **tactical advice**: with an ability your character knows, the Coach can say
> *Interrupt*, *Control it* or *Weaken it*, and every Plateswarden plate has its own advice; not verified in the game.
>
> **[`v0.16.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.16.0)** adds **class-aware advice**: in Warning and Danger the Threat Coach can name one threat ability your character knows,
> with the game's own cooldown on its icon; not verified in the game.
>
> **[`v0.15.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.15.0)** turns on **Plateswarden**, the addon's own enemy nameplates, with your threat on
> each plate and the Coach's short advice; not verified in the game.
>
> **[`v0.14.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.14.0)** fixes a window error and ships **Plateswarden** (own enemy nameplates) and the **pre-aggro
> count switched off**, until their in-game checks; not verified in the game.
>
> **[`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0)** adds role signals to the Threat Coach; not verified in the
> game. [`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0) added a window of its own for the mobs and the Settings window.

> **[`v0.10.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) adds *Why did we lose aggro?*** to zero-clutter (`v0.9.0`) and the features of `v1.0.0-rc.1`: after a fight, a card
> for each time a non-tank took the enemy, with a link to the replay. It has not been verified in the game.

> **Status: [`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1) is a release
> candidate (pre-release) of `v1.0.0`, with the same features as `v0.8.0`. It has not been verified in the game**
> ([[what is not verified|Limits-and-Compatibility]]). The final `v1.0.0` comes after the in-game checks. Download it
> from [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases). It also has its window, its settings and
> credits, its commands and its minimap button. It is checked by offline tests only: the check of which threat data the
> game gives an addon and the in-game checks are still open. This manual grows with each version.

What it cannot do, what depends on the game and what is not verified yet:
[[Limits and Compatibility|Limits-and-Compatibility]].

## What it will do

- **Threat Monitor**: every group member's threat on your target, the tank, how close each one is to pulling aggro,
  and a state: *Safe*, *Warning*, *Danger* or *Unknown*.
- **[[Alerts and Coach|Alerts-and-Coach]]**: a warning before you overtake the tank, and short advice with its reason.
- **[[Combat Reports|Combat-Reports]]**: every fight recorded while it happens, to look at afterwards.
- **Timeline and [[Replay|Threat-Replay]]**: how threat moved during a recorded fight.
- **[[Threat Analytics|Threat-Analytics]]**: numbers about your recorded fights, comparisons against the same
  enemy, and an export you copy yourself.
- **[[Dungeon Focus|Dungeon-Focus]]**: in a pull with several mobs, the ones your group risks losing, as far as
  the game lets an addon read them.
- **Honest data**: the addon always says whether a number is read from the game, calculated, estimated or predicted,
  and shows *Unknown* instead of guessing.

## Start here

| I want to… | Read |
|---|---|
| Install it | [[Installation|Installation]] |
| See what it looks like | [[Interface tour|Interface-Tour]] |
| Understand the threat list | [[Threat Monitor|Threat-Monitor]] |
| Understand the warnings and the advice | [[Alerts and Coach|Alerts-and-Coach]] |
| Look at a past fight (from `v0.4.0`) | [[Combat Reports|Combat-Reports]] |
| Compare fights and export them (from `v0.6.0`) | [[Threat Analytics|Threat-Analytics]] |
| Watch the other mobs of a pull (from `v0.7.0`) | [[Dungeon Focus|Dungeon-Focus]] |
| Use the addon's own enemy nameplates (from `v0.15.0`) | [[Plateswarden|Plateswarden]] |
| Change its look, language or window | [[Settings|Settings]] |
| Know who made it | [[About and credits|About]] |
| See what I can type, and what the window does | [[Commands|Commands]] |
| Know the limits and what is verified | [[Limits and Compatibility|Limits-and-Compatibility]] |
| Know what the addon keeps and where | [[Privacy and Data|Privacy-and-Data]] |
| Report a problem or suggest something | [[Reporting Bugs and Feedback|Reporting-Bugs-and-Feedback]] |
