# Plateswarden

*Italiano: [[Plateswarden|Plateswarden-it]]*

> **Switched off in `v0.14.0`: a later version turns it on.** The code is in the folder already, and nothing of it has been
> tried in the game.

**Plateswarden** draws Azeroth Threatwarden's own **enemy nameplates** in place of the game's. Friendly units, your own
plate and enemy players keep the game's plates.

![The plates: hostile, neutral and tapped mobs, the classification icons, the target, a raid marker and cast bars](../specs/mockups/previews/plates-kinds-nebula.webp)

## What a plate shows

| Part | What you see |
|---|---|
| Health bar | red for a hostile enemy, yellow for a neutral one, grey for one that already belongs to others; the colours follow the palette of [[Settings|Settings]] |
| Name and level | the level is `??` for an enemy far above you |
| Classification icon | dragon: raid boss; skull: world or dungeon boss; star: elite; eye: rare; crown: rare elite |
| Raid marker | as the game gives it |
| Target line | under the plate of your target |
| Cast bar | the spell and its icon, filling for a cast and emptying for a channel; a lock when it cannot be interrupted |

What the game does not say is shown as unknown or left out, never guessed: a dashed contour for a reaction not known,
*Unknown* for a name, no icon or level when the game keeps them secret. Health, names and casts are handed to the
game's own bars without being read.

![The unknown forms of a plate](../specs/mockups/previews/plates-unknown-nebula.webp)

## Your threat on the plates

> **Switched off: arrives in a later version.** Not verified in the game.

In combat each plate shows your threat on that mob: at the left the state badge of the threat list, at the right who
holds the mob, the percentage or the tank's margin and the change. An unknown shows `?` and a short reason.

![Your threat on each plate](../specs/mockups/previews/plates-threat-nebula.webp)

Two options of the [[Settings|Settings#plateswarden]] card change how it looks, both off at first:

- **Colour health by threat risk**: in combat, the health bar and the classification icon of a plate with a badge take
  the badge's colour. Off, and without a badge, the bar keeps its usual colour: a hostile enemy stays red. A mob that
  belongs to others stays grey.
- **Compact badge**: the badge's icon alone, without the word, for large pulls.

![Left: health coloured by threat risk; right: the compact badge](../specs/mockups/previews/plates-threat-options-nebula.webp)

Above the name of **one** plate you also find the short form of what the [[Coach|Alerts-and-Coach]] strip says, such as
*Ease off* or *Take it back*, in the colour of that plate's badge:

- it goes on the mob the Coach speaks about, usually your target; the other plates show their badge and no advice;
- when the Coach has no short form (it reassures you, or speaks of someone else's threat) the Coach mark stands alone;
  when it has too little data, nothing;
- it goes away with the advice of the strip. With the Coach off there is none; muting the alerts does not change it.
  While an alert takes the strip for a few seconds, the plate keeps the Coach's advice;
- the *Advice above the name* option of the [[Settings|Settings#plateswarden]] card turns it off (on at first).

![The Coach's short advice above one name; right, the mark alone](../specs/mockups/previews/plates-advice-nebula.webp)

## Turning it on and off

- Turn the **enemy nameplates** on with the game's key: the addon never changes that option itself.
- In [[Settings|Settings#plateswarden]], the *Plateswarden* card turns the plates on or off at once and sets the cast
  bar, the size and the level. The same with `/atw pw`, `/atw pw on` and `/atw pw off` ([[Commands|Commands]]).
- Plateswarden is a separate addon, *Azeroth Threatwarden: Plateswarden* in the game's *AddOns* list: untick it and
  type `/reload` to be without it ([[Installation|Installation#the-second-folder-plateswarden]]). Your settings stay
  saved.
- With **Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates or ElvUI** loaded, Plateswarden stays off and
  says which one draws the nameplates.

![The Plateswarden card, and the card when the module is not enabled](../specs/mockups/previews/settings-plates-nebula.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Limits

You click the game's plate, which is still there under the addon's, so parts outside its health bar may not select the
enemy. What the game draws inside its own enemy plate (quest marks, for example) is hidden with it. More on
[[Limits and Compatibility|Limits-and-Compatibility]].
