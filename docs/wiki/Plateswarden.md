# Plateswarden

> **Not verified in the game yet.** Nothing of Plateswarden has been tried in the game.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| a badge with your threat on each enemy plate | your threat on that mob, with its state | ease off on the mobs in Warning or Danger |
| a short advice above the name | the Coach's advice for that mob: *Ease off*, *Interrupt*… | follow it on that mob |
| a call icon on a plate | a non-tank took that mob from the tank; everyone with the addon sees the same icon | call it by the icon's name |

**Plateswarden** draws Azeroth Threatwarden's own **enemy nameplates** in place of the game's. Friendly units, your own
plate and enemy players keep the game's plates.

![The plates: hostile, neutral and tapped mobs, the classification icons, the target, a raid marker and cast bars](../specs/mockups/previews/plates-kinds-nebula.webp)

## What a plate shows

| Part | What you see |
|---|---|
| Health bar | red for a hostile enemy, yellow for a neutral one, grey for one that already belongs to others; the colours follow the palette of [Settings](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings) |
| Name and level | the level number has the colour of its difficulty, as in WoW: grey and green below you, yellow like you, orange 3 or 4 levels above, red 5 or 6, **purple** 7 or more (and `??`); it stays grey-white if the game does not tell your own level. The level is `??` for an enemy far above you |
| Classification icon | dragon: raid boss; skull: world or dungeon boss; star: elite; eye: rare; crown: rare elite |
| Raid marker | the game's own marker before the name, also where the game keeps it secret from addons |
| Target line | under the plate of your target |
| Cast bar | the spell and its icon, filling for a cast and emptying for a channel; its colour and symbol say [whether you can interrupt it](#can-you-interrupt-it) |

What the game does not say is shown as unknown or left out, never guessed: a dashed contour for a reaction not known,
*Unknown* for a name, no icon or level when the game keeps them secret. Health, names, casts and raid markers are handed to
the game's own bars, texts and images without being read.

![The unknown forms of a plate](../specs/mockups/previews/plates-unknown-nebula.webp)

### Can you interrupt it?

The cast bar answers with its colour and with the symbol at its right:

| Colour | Symbol | Meaning |
|---|---|---|
| blue | an open hand | it can be interrupted |
| yellow | a stopwatch | it can be interrupted, but every interrupt, silence or stun your character knows is on cooldown |
| grey | a lock | it cannot be interrupted |
| violet | a question mark | the game does not say whether it can |

![The four looks of a cast bar](../specs/mockups/previews/plates-cast-nebula.webp)

- The yellow bar turns blue at once when one of your abilities is back, also during the cast. A stun that is ready keeps the bar
  blue while your interrupt is on cooldown.
- The yellow bar needs the tactical advice of the [[Coach|Alerts-and-Coach]], which knows your abilities. With it off, and for a
  character without such an ability, the bar is blue.
- In dungeons the game usually hides the answer from addons. The game itself then chooses between the grey bar and the blue or
  yellow one, and the addon does not know which it shows.
- The two colour-blind palettes use their own yellow and violet. The symbols are the same.

## Your threat on the plates

In combat each plate shows your threat on that mob: at the left the state badge of the threat list (a small round pill,
12 points high, clear of the classification disc, which stays over every bar), at the right who holds the mob, the
percentage or the tank's margin and the change. An unknown shows `?` and a short reason. A tank holding the mob with a
safe margin reads **Ward**; without the tank role, or alone, a mob on you is **Danger** with your percentage
([who is a tank](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#the-states)).

![Your threat on each plate](../specs/mockups/previews/plates-threat-nebula.webp)

Two options of the [[Settings|Settings#plateswarden]] card change how it looks, both off at first:

- **Colour health by threat risk**: in combat, the health bar and the classification icon of a plate with a badge take
  the badge's colour. Off, and without a badge, the bar keeps its usual colour: a hostile enemy stays red. A mob that
  belongs to others stays grey.
- **Compact badge**: the badge's icon alone, without the word, in a small circle, for large pulls.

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

## Call icons

When someone who is **not a tank** takes a mob from the tank, its plate shows a **call icon** above everything else, so
the group can name the mob in voice chat: *kill the Flame*. The same icon stands before the mob's name in the
[[Dungeon Focus|Dungeon-Focus]] and at the top of the monitor. It goes away as soon as a tank holds the mob again, when
the fight ends or when the plate goes.

![Loose mobs with their call icons on the plates and in the Dungeon Focus](../specs/mockups/previews/call-view-nebula.webp)

Everyone with Threatwarden sees the same icon on the same mob **without any message between players**: each computer
picks it from the mob's own identity number. The icons are the addon's own art, not the game's raid markers.

### The glossary

| # | Name | Icon |
|---|---|---|
| 1 | Flame | a flame, orange |
| 2 | Wave | two thick waves, blue |
| 3 | Leaf | a broad leaf, green |
| 4 | Bolt | a lightning bolt, olive |
| 5 | Bell | a bell, brown-olive |
| 6 | Key | a key, purple |
| 7 | Feather | a long feather, teal |
| 8 | Hammer | a hammer, grey-brown |
| 9 | Tower | a tower with three battlements, terracotta |
| 10 | Horn | a curved horn, plum |
| 11 | Rose | a five-petal rose, pink |
| 12 | Snow | a snowflake, light blue |

![The twelve icons next to stand-ins of the raid markers and the classification icons](../specs/mockups/previews/call-icons-nebula.webp)

The *Plateswarden* card of [[Settings|Settings#plateswarden]] shows the same glossary, in your language. A colour-blind
palette may change a colour; the shape and the name never change. With *Words only* ([[Settings|Settings]]) the name
takes the icon's place.

### How to call a mob

1. Say the name of its icon: *the Flame is loose*, *I take the Wave*.
2. Everybody who plays in English hears the same word; a mixed group agrees on one language, because the icon is the
   same for all but its name follows each player's client.
3. Check that everyone has the **same version** of Threatwarden: another version may use other icons.

A mob has no icon, never a guessed one, when the addon cannot tell who holds it, when no tank is known in the group,
when the game hides the mob's identity, when your own pet holds it, or when more mobs are loose than there are icons.
With *No known tank* or *Mob identity hidden by the game* the card says so. Both switches of the card are on at first:
*Call icons on the plates* and *Call icons in the Dungeon Focus*.

## The mark of the nearest aggro risk

> New in `v0.21.0`, with [[Vigilwarden|Vigilwarden]]; not tried in the game yet.

*Mark the nearest aggro risk* on the *Plateswarden* card, off unless you turn it on, shows on **one** plate at most the
enemy that seems closest to attacking, from
[[Vigilwarden's proximity|Vigilwarden#enemies-near-their-aggro-radius]] (*estimated*). It is there only **out of
combat**, where the threat number would be in a fight:

| The mark | What it means |
|---|---|
| a disc with a point cut out, pink | *May pull*: its distance band reaches into the estimated radius |
| a ring half filled, violet | *Careful*: less than 5 yards to spare |
| no mark | no enemy with a nameplate is in either state, or the addon cannot tell; never that you are safe |

With *Words only* the words *May pull* or *Careful* take the shape's place. A colour-blind palette may change the colour;
the shape and the word never change. Between two enemies in the same state the mark moves only after a second. It needs
Vigilwarden and its proximity on; the card says which one is off.

![The mark on the nameplate](../specs/mockups/previews/vigil-mark-nebula.webp)

![The level numbers in the colours of their difficulty, theme Nebula](../specs/mockups/previews/plates-level-nebula.webp)

*Design preview, not a screenshot.* The same colours, purple included, colour the names in the [[Vigilwarden|Vigilwarden]] panel.

## Turning it on and off

- Turn the **enemy nameplates** on with the game's key: the addon never changes that option itself.
- In [[Settings|Settings#plateswarden]], the *Plateswarden* card turns the plates on or off at once and sets the cast
  bar, the **scale** and the level. The same with `/atw pw`, `/atw pw on` and `/atw pw off` ([[Commands|Commands]]).
- The [[Features page|Settings#features]] can turn off the plates, or only *Your
  threat on the nameplates*: the plates stay, without badge, percentage, advice and call icons.
- Plateswarden is a separate addon, *Azeroth Threatwarden: Plateswarden* in the game's *AddOns* list: untick it and
  type `/reload` to be without it ([[Installation|Installation#the-second-folder-plateswarden]]). Your settings stay
  saved.
- With **Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates or ElvUI** loaded, Plateswarden stays off and
  says which one draws the nameplates.

![The Plateswarden card, and the card when the module is not enabled](../specs/mockups/previews/settings-plates-nebula.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## The scale

The *Size* slider of the card is a **scale from 50 % to 200 %** in steps of 5 % (100 % at first), the same kind of slider as the
window's scale. It changes the whole plate **at once**, in a fight too: the bars, the badge and the disc, the texts, the cast
bar, the raid marker, the call icons, the short advice and the mark of the nearest aggro risk all grow or shrink together, and
the thin one-pixel lines stay one pixel wide even at 50 %. Before `v0.24.0` there were three sizes; *Small*, *Medium* and
*Large* became 80 %, 100 % and 125 % when you updated, and nothing else of your settings changed.

Only the addon's drawing changes: the game's own plate and **the area you click are not touched**. At large scales the
drawn plate is bigger than the area that takes the click (and at small scales smaller), and plates that were apart may
overlap: nothing is promised about that. *Not tried in the game yet.*

![The same plate at 50, 100 and 200 %, theme Nebula](../specs/mockups/previews/plates-scale-nebula.webp)

*Design preview, not a screenshot.*

## Limits

You click the game's plate, which is still there under the addon's, so parts outside its health bar may not select the
enemy. What the game draws inside its own enemy plate (quest marks, for example) is hidden with it. More on
[[Limits and Compatibility|Limits-and-Compatibility]].
