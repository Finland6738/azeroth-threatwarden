# Plateswarden

*Italiano: [[Plateswarden|Plateswarden-it]]*

> **On from `v0.15.0`.** Nothing of it has been tried in the game yet.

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

> **From `v0.15.0`.** Not verified in the game.

In combat each plate shows your threat on that mob: at the left the state badge of the threat list, at the right who
holds the mob, the percentage or the tank's margin and the change. An unknown shows `?` and a short reason.

![Your threat on each plate](../specs/mockups/previews/plates-threat-nebula.webp)

Two options of the [[Settings|Settings#plateswarden]] card change how it looks, both off at first:

- **Colour health by threat risk**: in combat, the health bar and the classification icon of a plate with a badge take
  the badge's colour. Off, and without a badge, the bar keeps its usual colour: a hostile enemy stays red. A mob that
  belongs to others stays grey.
- **Compact badge**: the badge's icon alone, without the word, for large pulls.

![Left: health coloured by threat risk; right: the compact badge](../specs/mockups/previews/plates-threat-options-nebula.webp)

Above the name of **every plate in Warning or Danger** you also find a short advice about **that mob**, such as *Ease off*
or *Take it back*, in the colour of that plate's badge. It is the short form of what the [[Coach|Alerts-and-Coach]]
would tell you for that mob, with its rules for your role:

- each mob has its own, at the same time: one in Danger can say *Stop damage* while another in Warning says *Ease off*,
  whatever the Coach strip says about your target. As a tank you see *Take it back* on each mob someone else holds and
  *Margin shrinking* on each mob where your margin is getting small;
- a Safe mob, a mob with an unknown badge and a mob with no badge show none. The one exception is the mob the Coach
  strip speaks about: it keeps the strip's advice, also while it is Safe when that advice is a prediction (*Delay your
  burst*, *May be overtaken*, *May be taken*), and the Coach mark alone when the strip reassures you;
- every plate has its own timing: an *Ease off* that leaves a plate does not come back on that plate for 8 seconds,
  and a mob the addon reads only for the plate has no trend, so it never says *Delay your burst*. When the data a
  rule needs is not there, that rule stays silent: the addon never invents it;
- it goes away with the mob's state. With the Coach off there is none; muting the alerts does not change it. While an
  alert takes the strip for a few seconds, the plates keep their advice;
- the *Advice above the name* option of the [[Settings|Settings#plateswarden]] card turns every one of them off (on at
  first).

![A damage dealer's pull (left) and a tank's (right): each mob in Warning or Danger with its own advice; a Safe mob has none](../specs/mockups/previews/plates-advice-nebula.webp)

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
