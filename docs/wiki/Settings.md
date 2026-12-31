# Settings

Open them with the **gear** in the title bar of the addon's window, with `/atw settings`, or with **Settings** in the
right-click menu of the minimap button. The same page is in the game's own settings window, under *Options → AddOns →
Azeroth Threatwarden*, if your client allows it. A change made in one place shows in the other, and every change is
saved as you make it. It applies **at once**, except the font (complete after you restart the game) and the language
(after a reload of the interface). The page scrolls with the mouse wheel.

> **Not verified in the game yet.** Every card is tested offline on a simulated client only.

| Card | What it sets |
|---|---|
| [Appearance](#appearance), [Accessibility](#accessibility), [Language](#language) | theme, font, colours, marks, language |
| [Role profiles](#role-profiles) | which profile is in use, and whether it follows your group role |
| [Window](#window), [Combat view](#combat-view) | the window, its height, and what steps aside in combat |
| [Monitor](#monitor), [Dungeon Focus](#dungeon-focus), [Heatmap](#heatmap) | thresholds, reading rate, order, other mobs, tints |
| [Plateswarden](#plateswarden) | the addon's nameplates, threat on them, advice and call icons |
| [Alerts](#alerts), [Signals](#signals), [Advice](#advice) | warnings, sounds, the Coach and its tips |
| [Crowd control announcement](#crowd-control-announcement) | a chat message to your group, off until you turn it on |
| [Features](#features) | one switch for each function of the addon |
| [Legend](#legend) | what every colour, icon and mark means |
| [Recording](#recording), [Reset](#reset) | what is recorded, limits, and going back to the defaults |

## The Settings window

The settings have a **window of their own**: the Monitor window stays where it is, so you see each change on it.

![The gear in the title bar and the Settings window it opens](../specs/mockups/previews/window-settings-gear-nebula.webp)

| | |
|---|---|
| Size | about **55 %** of the screen's width and **70 %** of its height, never smaller than 480 × 420 or larger than 1092 × 1000, and never higher than the screen |
| Columns | the cards in **two columns** when the window is wide enough (read down the first, then the second), in one when it is narrow; where a control does not fit beside its name it goes under it |
| Place | in the centre the first time; drag it by its title bar |
| Resizing | from the dashed corner. A place or a size you give it is **kept for each character** and wins over the proportional one; `/atw reset` (or *Reset window*) puts the proportional one back |
| Lock and scale | the same as the Monitor window's |
| Closing | the gear again, the cross or `Esc` (one window at each press, this one before the Monitor and the reports). It does not open by itself after a reload |
| Combat | it opens, moves and closes in combat too |

While it is open, the Monitor window does not close by itself.

![The Settings window in two columns, theme Nebula](../specs/mockups/previews/settings-nebula.webp)

*Design previews, not screenshots: drawn from the addon's own layout and texts, because the addon has not been run in the game yet ([all previews](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Appearance

Saved for the whole account.

| Option | Choices | Default |
|---|---|---|
| Theme | **Nebula** (dark, violet and orange), **Aurora** (light, blue and teal), **Warden** (dark, from the colours of the logo) | Nebula |
| Active controls | the colour of what is on (switches, the chosen segment, sliders, the field you are typing in): **Theme colour** or **Teal** | Theme colour |
| Neon effects | on / off: glows and shadows; off gives a flat look | on |
| Animations | on / off: fades and slides; off makes every change immediate | on |
| Font | **Addon font** (Orbitron, Outfit, JetBrains Mono) or **Game font** | Addon font |
| Colours | **Standard**, **Red-green friendly** or **Blue-yellow friendly** ([Accessibility](#accessibility)) | Standard |
| Marks | **Icons and words**, **Words only** or **Icons only** ([Accessibility](#accessibility)) | Icons and words |

A change of **font** is complete only after you **restart the game**: the game reads new font files only when it starts.
The same goes for the update that added the Korean and Chinese fonts (names in those alphabets stay empty boxes until
the first restart).
The colours of the threat states do not change with the theme. Everything else in this card applies at once.

![Active controls: the theme's colour on the left, teal on the right, theme Nebula](../specs/mockups/previews/settings-active-colour-nebula.webp)

## Accessibility

Two choices in the *Appearance* card, under the theme, saved for the whole account (they are not part of the
[role profiles](#role-profiles)). They apply at once, without a reload. Under *Colours* the card shows the four state
badges as they look.

![The Appearance card with Colours and Marks, theme Nebula](../specs/mockups/previews/settings-appearance-nebula.webp)

**Whatever you choose, a state is always an icon and a word** (Safe, Ward, Warning, Danger, Unknown): colour is never the
only way to read it, and nothing flashes or has to move to be understood.

### Colours

Only the colours that carry a meaning change: the states, the colours of messages (done, warning, error), the
nameplates, the call icons and [[Vigilwarden]]'s estimates and difficulty colours. The rest of the theme, the class
colours and the lines of the timeline stay as they are. You cannot pick a colour of your own: a free colour could not guarantee that the words stay readable.

| Palette | For | Safe · Ward · Warning · Danger · Unknown |
|---|---|---|
| Standard | everyone | green · mauve · amber · red · blue-grey |
| Red-green friendly | deuteranopia and protanopia | blue · pink · golden amber · vermilion · grey |
| Blue-yellow friendly | tritanopia | teal · mauve · pink · red · grey |

To stay readable on dark and light themes at once, the five colours have about the same brightness: a palette puts
Safe, Warning and Danger further apart for the vision it is made for, but the icon and the word are what carries the
meaning. Each palette is for its own kind of colour vision; if one does not help you, try the others. They have been
checked with a computer simulation, not by colour-blind players.

![The monitor with the red-green friendly palette, theme Warden](../specs/mockups/previews/monitor-redgreen-warden.webp)

![The monitor with the blue-yellow friendly palette, theme Nebula](../specs/mockups/previews/monitor-blueyellow-nebula.webp)

### Marks

The small marks are the ones besides the state badge.

| Mark | Icons and words (default) | Words only | Icons only |
|---|---|---|---|
| the role of a unit | icon | *Tank*, *Heal*, *DPS* | icon |
| who holds the mob | icon | *Aggro* (*Tank* in the Dungeon Focus when it is the tank) | icon |
| trend and prediction | icon, and `~4 s` | `+`, `−`, `=`, `~`, and `~4 s` | icon, and `~4 s` |
| old data | icon | *old* | icon |
| the pull bar | icon and *Pull · 5* | *Pull · 5* | icon and `5` |
| pinned mob, Coach, muted alerts | icon | *Pinned*, *Coach*, *Muted* | icon |
| the footer (data quality) | words, with a warning icon before them when the data is old or poor | words, with `!` before them when the data is old or poor | a warning icon when the data is old or poor, else nothing |

In a narrow window a word that has no room is left out (the role first, then *Aggro*); **the tooltip always says it**.
With *Icons only* the footer's words are in its tooltip. During the [[demo|Threat-Monitor#demo-mode]] the footer keeps
saying that the fight is invented.

## Language

**Automatic** (follows the language of your game: Italian in an Italian client, German, French, Spanish, Portuguese,
Russian, Chinese or Korean in those clients, a Mexican client Spanish and a European Portuguese one Brazilian
Portuguese, English otherwise), **English**, **Italiano**, **Deutsch**, **Español**, **Français**, **Português**,
**Русский**, **Українська**, **Ελληνικά**, **Tiếng Việt**, **Bahasa Indonesia**, **简体中文**, **繁體中文**, **한국어**,
**日本語**, **Polski**, **Čeština**, **Română**, **Magyar**, **Türkçe**, **Nederlands**, **Svenska**, **Dansk**,
**Norsk bokmål** or **Suomi** (no game client speaks Ukrainian, Greek, Vietnamese, Indonesian, Japanese, Polish,
Czech, Romanian, Hungarian, Turkish, Dutch, Swedish, Danish, Norwegian or Finnish: choose them here; Korean and simplified
Chinese ship with their own font, traditional Chinese needs the game's). The card is a list of every language the addon has a file for, each under its own name and in a font that
has its letters; the mouse wheel scrolls it. A language whose letters need a font of the game that your game does not
load shows its English name with *No game font* and cannot be chosen; with *Automatic* on such a client the addon
speaks English. A language translated by an AI says *Machine-translated, needs review by a native speaker* under the
list, in that language. A language may be partial, and shows in English what it lacks ([[Translating]] explains how to
add one). The change takes effect after a reload of the interface: press **Reload now** (it is active only when the
choice differs from the language on screen) or type `/reload`. Only English and the language on screen are loaded, so
the languages you do not use take no memory.

> **Not verified in the game yet.** The fonts of other scripts and the list are checked offline only.

## Role profiles

Three profiles, one for each role of the game: **Tank**, **Healer** and **Damage**. A profile holds the settings that
depend on what you do in a group; the *Profile* card, right after *Language*, shows which one is in use and lets you
change it. The profiles are shared by all your characters; the profile in use is chosen for each character.

| In a profile | Not in a profile (the same for every role) |
|---|---|
| the Warning and Danger thresholds, the order of the list, *Pin me on top* | language, theme, effects, animations, font |
| the alerts: on or off, message, visual effect, sound, cooldown, alerts about others, your pet, alerts about other mobs | the window, the minimap button |
| the Threat Coach, *Track other mobs*, the role signals | reads per second, units per read, when the window shows, *Follow the target of a friend* |
| the heatmap | how many mobs are followed, the nameplates, the recording |

**What a new profile holds.** The thresholds are 82 % and 91 % for every role. *Pin me on top* is on for Healer and
Damage (you look for your own row) and off for Tank. *Alerts about other mobs* is on for Tank (a tank wants to know about
loose mobs) and off for the others. The rest is the same as the defaults of the cards.

| On the card | What it does |
|---|---|
| Tank · Healer · Damage | the profile in use; a click chooses one by hand |
| *Chosen from your group role* / *Chosen by you* | where the profile in use comes from |
| Follow my group role | the profile follows the role your group gives you (on by default) |
| *Group role: Tank (detected)* | the role the game says you have; *No group role* when you have none, *Your group role cannot be read here* when the game does not tell the addon |
| Copy from… | the values of another profile become those of the one in use; asks for a second click within 8 seconds |
| Reset to preset | the profile in use goes back to what a new profile holds; asks for a second click |
| *Changes in the cards below are kept in this profile.* | what you change in the cards (thresholds, alerts...) is saved in the profile in use, and only there |

**How the profile follows your role.** With *Follow my group role* on, the profile changes when the group assigns you a
role (the role chosen in the group finder or by the leader): Tank, Healer or Damage. Alone, or in a group without roles,
the profile stays as it is; the same when the game hides the role. A profile you choose by hand stays until the group
gives you a **different** role, also after a reload or a new login. The first time on a character, the profile is the
one of your role, or **Damage** without a role. The addon never guesses the role from your specialization.

**Never in combat.** A change asked during a fight (by the role or by you) waits for the end of the fight, and the card
says *Applies after combat*: the thresholds of a fight stay the ones its recording keeps. During the
[[demo|Threat-Monitor#demo-mode]] the role does not change the profile.

## Window

Saved for each character, except the minimap button (whole account).

| Option | What it does | Default |
|---|---|---|
| Lock the window | the window cannot be moved or resized (also the lock in the title bar, `/atw lock`) | off |
| Window scale | 50 % to 200 %, in steps of 5 %; it applies when you release the slider | 100 % |
| Auto height | the Monitor window is [as high as its rows](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#the-height-of-the-window); resizing it by the corner turns this off | on |
| Rows at most | with *Auto height*, the most rows it makes room for, from 3 to 25; saved when you release the slider | 10 |
| Show minimap button | shows or hides the button on the minimap | on |
| Reset window | position, size and scale back to the defaults, *Auto height* on again, the window in the centre (like `/atw reset`); the [mob window](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus#a-window-of-its-own) goes back beside it and the [Settings window](#the-settings-window) to its proportional size in the centre | — |

## Combat view

The *Combat view* card, right after *Window*, sets the [[zero-clutter|Threat-Monitor#zero-clutter]] of the window: when
it shows by itself and which parts step aside. Saved for the whole account; *Pull bar* and *Coach strip* are also kept
in your [role profile](#role-profiles).

![The Combat view card, theme Nebula: the top and the page scrolled down](../specs/mockups/previews/settings-combat-view-nebula.webp)

| Option | What it does | Choices | Default |
|---|---|---|---|
| Show the window | when the window opens and closes by itself (it replaces *When the window shows* of the Monitor card) | In group or combat, In combat only, Always, Manually | In group or combat |
| Hide after combat | seconds between the end of a fight and the closing of the window; 0 closes at once. Dimmed with *Always* and *Manually* | 0 to 60 s | 10 s |
| Minimal view in combat | tabs, list header and footer step aside during a fight | on / off | on |
| Pull bar | *Smart* hides the [pull bar](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus) where it is not useful; *Always* keeps it. Dimmed while *Track other mobs* is off | Smart, Always | Smart |
| Coach strip | *Smart* gives the [strip](https://github.com/Finland6738/azeroth-threatwarden/wiki/Alerts-and-Coach) no room when you are alone until it has something to say; *Always* keeps it. Dimmed while the Coach and the alert message are off | Smart, Always | Smart |

- **In combat only**: the window opens when a fight starts, alone or in a group (joining a group does not open it), and
  closes after the delay, in a group too. Only a window it opened itself is closed: one you opened stays. At login it is
  closed.
- The other three choices are those of [when the window shows](#monitor).
- The line **Smart, now:** says what the *Smart* rules do in your group and with your role at this moment. Which parts
  go and why is in [[Zero-clutter|Threat-Monitor#zero-clutter]].
- Out of combat every choice applies **at once**. During a fight a part can only come back: what a choice takes away
  waits for the next fight, and the card says *Applies at the next fight*.
- The three [role profiles](#role-profiles) start with *Smart* for both parts.

## Monitor

Saved for the whole account. Every change applies at once, also to a
[[demo|Threat-Monitor#demo-mode]] or a fight in progress.

![The Monitor card of Settings, theme Nebula: the top and the page scrolled down](../specs/mockups/previews/settings-monitor-nebula.webp)

| Option | What it does | Choices | Default |
|---|---|---|---|
| Warning threshold | from this share of the threat that takes the mob, a row says **Warning** | 50 % to 95 % | 82 % |
| Danger threshold | from this share, **Danger** | 60 % to 100 % | 91 % |
| Reads per second | how often the threat is read in combat: a higher rate reacts sooner and costs more | 2 to 10 Hz | 5 Hz |
| Units per read | how many units are read each time; in a larger group the others are read in turn (you, your pet, the tanks and who holds the mob every time) | 5 to 40 | 40 |
| When the window shows | on the [Combat view card](#combat-view) | In group or combat, Always, Manually | In group or combat |
| Order of the list | *Percentage*, *Absolute threat*, *Risk*, *Recent change* (also the **Sort** button of the list) | | Percentage |
| Pin me on top | your row comes first (also **Me on top** in the list) | on / off | off |
| Follow the target of a friend | with a friendly target (the tank), the monitor shows the enemy it targets | on / off | on |
| Start the demo | plays an invented fight, to try these settings ([demo mode](https://github.com/Finland6738/azeroth-threatwarden/wiki/Threat-Monitor#demo-mode)) | button | |

Danger stays at least 5 points above Warning: moving one slider pushes the other. The thresholds, the rate and the
number of units are provisional until they are tuned in the game.

**When the window shows:**

- **In group or combat**: the window opens by itself, on the Monitor tab, when a fight starts and when you join a group.
  Outside a group it closes by itself 10 seconds after a fight, unless you opened it again or moved to another tab. If
  you close it during a fight, it stays closed until the next fight. At login it is as you left it (and open in a group).
- **Always**: it is shown every time you log in or reload; only you close it.
- **Manually**: it stays open or closed as you leave it.

Opening or closing by itself never changes what you chose by hand.

## Dungeon Focus

Below *Monitor*. What it shows is on [[Dungeon Focus|Dungeon-Focus]]. Saved for the whole account, except the two
*Mob window* options, saved for each character.

| Option | What it does | Choices | Default |
|---|---|---|---|
| Track other mobs | the pull bar and the list of the other mobs, in combat; off, nothing of them is read | on / off | on |
| Mobs followed | how many mobs at once, the monitored one included; saved when you release the slider | 2 to 12 | 8 |
| Use enemy nameplates | finds mobs through the enemy nameplates; it shows mobs only while the game's enemy nameplates are on | on / off | on |
| Count hostile nameplates before a pull | the [line before a pull](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus#before-a-pull), a hypothesis; in the addon from `v1.0.0` | on / off | off |
| Mob window | the list of the mobs gets [a window of its own](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus#a-window-of-its-own), so players and mobs are both on screen; off, the list takes the place of the threat list when you open it | on / off | off |
| Mob window: auto height | the mob window is as high as its mobs, up to [Rows at most](#window); a resize by hand turns it off. Dimmed while *Mob window* is off | on / off | on |

## Heatmap

Below *Dungeon Focus*. Both options are part of the [role profiles](#role-profiles). What they show is on
[[Threat Monitor → The heatmap|Threat-Monitor#the-heatmap]].

| Option | What it does | Default |
|---|---|---|
| Colour the monitor rows | each row of the monitor gets a light tint of its state (in the [Dungeon Focus](https://github.com/Finland6738/azeroth-threatwarden/wiki/Dungeon-Focus) list only Warning and Danger); the icon and the word stay, an unknown row has none | on |
| Mark the game's raid frames | marks over the game's own party and raid frames for Warning, Danger and aggro on a non-tank, drawn on top of them without changing them | **off** |

Under the second option the card says what it found: *Raid frames found: 25*, *The game's raid frames are not shown*
(not in a group, the game's raid frames hidden, or another addon's frames instead), or *The game's raid frames cannot be
read here.* (the game does not let the addon read them: nothing is drawn). After a change of group during a fight it
says the marks come back when the fight ends.

**Turn the raid frame marks off** if the game reports a problem with an addon ("*action blocked by an addon*", frames
that stop working in combat): they only read the game's frames and should not cause it, but they have not been tried in
the game yet. Turning them off takes effect at once, without a reload; the tint of the rows does not depend on it.

## Plateswarden

Below *Heatmap*. Saved for the whole account, not part of the role profiles. What the plates show is on
[[Plateswarden|Plateswarden]]. Every change applies at once.

![The Plateswarden card, and the card when the module is not enabled](../specs/mockups/previews/settings-plates-nebula.webp)

| Option | What it does | Choices | Default |
|---|---|---|---|
| Draw the enemy nameplates | turns Plateswarden on or off; off, the game's plates are back at once | on / off | on |
| Cast bar | the cast bar of the plates | on / off | on |
| Size | the scale of the plates, all their parts together; the click area of the game's plate does not change ([Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#the-scale)) | slider, 50-200 % in steps of 5 % | 100 % |
| Level | the level beside the name | on / off | on |
| Colour health by threat risk | in combat, a plate with a badge takes its colour ([Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#your-threat-on-the-plates)) | on / off | off |
| Compact badge | the badge's icon alone, without the word | on / off | off |
| Advice above the name | the Coach's short advice on each plate in Warning or Danger ([Plateswarden](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#your-threat-on-the-plates)); needs the Coach, inactive while it is off | on / off | on |
| Call icons on the plates | the [call icon](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#call-icons) of a mob a non-tank has taken from the tank | on / off | on |
| Call icons in the Dungeon Focus | the same icon before the mob's name, also at the top of the monitor | on / off | on |
| Mark the nearest aggro risk | out of combat, a [mark](https://github.com/Finland6738/azeroth-threatwarden/wiki/Plateswarden#the-mark-of-the-nearest-aggro-risk) on one plate; needs Vigilwarden and its proximity | on / off | off |

Below the two call icon switches the card shows the **glossary** of the call icons, each with its name, and why
there is no icon in the last fight: *No known tank* or *Mob identity hidden by the game*.

The card also says that the enemy nameplates are turned on with the game's key (in another colour when the game says
they are off), which other nameplate addon stops Plateswarden, and its limits. When the module is unticked in the game's
*AddOns* list, the card only says how to enable it; your choices stay saved.

## Vigilwarden

The card of the companion module [[Vigilwarden|Vigilwarden]], saved for the whole account. Every change applies at once;
a choice that cannot be changed is greyed out, and, with *Explain disabled settings* on, says why when you point at it.
When the module is unticked in the game's *AddOns* list, the card only says how to enable it; your choices stay saved.

| Option | What it does | Choices | Default |
|---|---|---|---|
| Use Vigilwarden | turns the whole module on or off; the same as `/atw vw on` and `/atw vw off` | on / off | on |
| Explain disabled settings | [says why](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#why-a-setting-cannot-be-changed) a setting cannot be changed | on / off | on |
| Your threat near the cursor | a [label next to the pointer](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#your-threat-next-to-the-pointer), in combat | on / off | off |
| Horizontal offset, Vertical offset, Text size, Opacity | where that label stands and how it looks | sliders | 16, -16, 12, 90 % |
| Flash the game icon on critical alerts | the game's [icon in the taskbar flashes](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#the-game-icon-flashes-on-critical-alerts) | on / off | off |
| Enemies near their aggro radius | the [panel](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#enemies-near-their-aggro-radius), out of combat | on / off | off |
| Also when alone | the panel also outside a group and an instance | on / off | off |
| Correct the estimated radius | yards added to the estimate | -10 to +10 | 0 |
| Sound when an enemy may pull | a sound when an enemy enters *May pull* | on / off | off |
| Check the spot as a ghost | [one line](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#as-a-ghost) instead of the rows while you are a ghost | on / off | on |
| Rest guard | the [stricter guard](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#the-rest-guard) while you are away or standing still | on / off | on |
| Also in cities and inns | the rest guard there too | on / off | off |
| Click a row to target the enemy | [left click a row](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#click-a-row-to-target-the-enemy), out of combat | on / off | on |
| Hint: enemy behind the camera | an [arc below the middle of the screen](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#enemy-behind-the-camera), out of combat; needs the enemies panel | on / off | off |
| Height on the screen | how far below the middle that arc stands | -320 to -80 | -180 |
| Distance band of group members | a [label on the game's group frames](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#the-distance-of-group-members) | on / off | off |
| Position | where those labels go: *In the power bar*, *Below the frame* or *Top right*; dimmed while the switch above is off | three choices | In the power bar |
| Also as damage dealer | the labels for that role too; without it, healers and tanks only | on / off | off |
| Alert: damage under your feet | a [visual alert](https://github.com/Finland6738/azeroth-threatwarden/wiki/Vigilwarden#the-alert-for-damage-under-your-feet) when hits of one magic school follow one another, a guess | on / off | off |
| Size | how big the alert's window is | Small, Medium, Large | Medium |

Right under the switch, two buttons move the alert's window: *Move the window* (then *Lock here*) and *Starting position*;
the size comes after them. Both are greyed out while the alert is off and during a fight; *Move the window* also while
Vigilwarden is off. Closing the Settings window locks the window again. While the alert is on screen you can also hold
*Shift* and drag it with the left button, in a fight too. When the game hides
your hits, or does not offer them, a line under the switch says so.

![The end of the Vigilwarden card with the pool alert, theme Nebula](../specs/mockups/previews/settings-pool-nebula.webp)

*Design preview, not a screenshot.*

## Alerts

Saved for the whole account, below *Monitor*. What the alerts are is on [[Alerts and Coach|Alerts-and-Coach]]. Every
change applies at once.

![The Alerts card, with the note about the game's own threat warning](../specs/mockups/previews/settings-alerts-nebula.webp)

| Option | What it does | Choices | Default |
|---|---|---|---|
| Show alerts | all the alerts on or off; off, the three channels below stay visible but inactive | on / off | on |
| Message in the window | the alert shows in the strip of the Monitor tab | on / off | on |
| Visual effect | the border of the window takes the colour of the state once | on / off | on |
| Sound | a sound of the game, only for Danger and for losing or taking the enemy | on / off | off |
| Cooldown | how long the same alert about the same unit waits before it comes again; saved when you release the slider | 3 to 30 s | 8 s |
| Alerts about others | alerts about other players | When I tank, Always, Never | When I tank |
| Your pet takes the mob | the alert when your pet takes the enemy in a group with a tank | on / off | on |
| Alerts about other mobs | [alerts about the other mobs](https://github.com/Finland6738/azeroth-threatwarden/wiki/Alerts-and-Coach#alerts-about-other-mobs) of a pull, besides the monitored one | on / off | off |
| Go to the Monitor card | the alerts use the Warning and Danger thresholds of *Monitor*; the card says them | button | |
| Threat Coach | the advice in the strip | on / off | on |

If the game's own threat warning is on (in the game's options), the card says that you may get two warnings for the
same thing, and lets you choose: the addon never changes the game's setting. To mute the alerts for a while, or the
alerts about one unit, see [[Alerts and Coach|Alerts-and-Coach#muting]].

## Signals

> The card is there only with the *Alerts* card and the Threat Coach on.

Saved in the active [[profile|Settings#role-profiles]], right after *Alerts*. What the signals are, and what they
cannot be, is on [[Alerts and Coach|Alerts-and-Coach#role-signals]]. Every change applies at once.

![The Signals card, with and without Time-to-Pull, theme Nebula](../specs/mockups/previews/settings-signals-nebula.webp)

*Design preview, not a screenshot.*

| Option | What it does | Default |
|---|---|---|
| Another mob may change hands (tank) | the tip that another mob you hold may be taken soon | on |
| High threat on several mobs (healer) | the tip *ease off healing* when you are at Warning or above on at least 2 mobs | on |
| Threat drops (all roles) | the tips about your own drop (everyone) and about a drop of someone else while you tank | on |

All three are on in the three profiles: the Coach already shows each role only its own tips, and a switch that your
role does not use keeps its value for when your role changes. *Needs Time-to-Pull* or *Needs the Dungeon Focus* under a
switch says why a tip cannot show (the first two need the Dungeon Focus; the first also needs Time-to-Pull). With the
Threat Coach off the switches stay visible but inactive. The note under them says that signals that would need the
combat log or name abilities are not available. The profile's *Reset to preset* puts all three back on.

## Crowd control announcement

This is the one option of the addon that writes where **other players read**. With it on, each crowd control (stun,
fear, root and the like) you suffer gives one chat message, under your name. The setting is for the whole account, not
part of the role profiles, and *Reset settings* turns it off again.

![The card of the crowd control announcement, theme Nebula](../specs/mockups/previews/settings-announce-nebula.webp)

*Design preview, not a screenshot.*

| Option | What it does | Default |
|---|---|---|
| Tell my group when I am crowd controlled | turns the announcement on | off |
| Channel | *Party or raid*, or *Say*. *Say* works only inside instances; elsewhere the message goes to your party or raid | Party or raid |

The card shows the message as others will read it: *I am crowd controlled*. A longer form with the type, your health
and the time left (*…: stunned, health 62%, 4 s left*) is used only when the game lets an addon read them; WoW Forever
normally hides all three, so expect the short sentence. It is written in the language of the addon.

**It says nothing** when you are alone or dead, in battlegrounds and arenas, during the demo, and while the game closes
the chat to addons, as in boss fights. What could not be said at once is never sent later. If the game blocks a
message, the card says so and the announcement stays off until you type `/reload`. Where the game has no chat for
addons, the card says *This game client does not offer it*.

## Advice

> The card is there only with the *Alerts* card and the Threat Coach on.

Saved in the active [[profile|Settings#role-profiles]], after *Signals*. What the advice shows is on
[[Alerts and Coach|Alerts-and-Coach#class-aware-advice]]. Every change applies at once.

![The Advice card, with two tools known and with none, theme Nebula](../specs/mockups/previews/settings-advice-nebula.webp)

*Design preview, not a screenshot.*

| Option | What it does | Default |
|---|---|---|
| Class-aware advice | the Coach adds an ability your character knows; off, only the general advice | on |
| Drops threat (damage, healer) | abilities that drop your threat | on |
| Lowers threat (damage, healer) | abilities that lower it | on |
| Takes the mob back (tank) | taunts | on |
| Protects another (tank) | abilities that lower another player's threat | on |

The line at the foot says *Known tools: 2*, *No threat tool known for this character* or *Not available* (the game does
not let the addon read it); it is hidden while the advice is off. With the Threat Coach off the switches stay visible but
inactive.

### Tactical advice group

Inside the *Advice* card, under the threat tools; saved in the active profile like the rest of the card. What each rule
does is on [[Alerts and Coach|Alerts-and-Coach#tactical-advice]]. Every change applies at once.

| Option | What it does | Default |
|---|---|---|
| Tactical advice | all the tactical rules; off, the Coach gives threat advice only | on |
| Interrupt a casting mob (everyone) | *Interrupt*, with an interrupt, a silence or a stun | on |
| Control a mob on another (damage, healer) | *Control* a mob that hits someone who is not a tank | on |
| Weaken an elite (everyone) | *Weaken* an elite or boss held by a tank | on |
| Remove an enemy buff (everyone) | *Remove buff*; a line says it needs the game to show enemy buffs | on |
| Suggest moving towards the tank (damage, healer) | the sentence in the tooltip of the *aggro* advice | on |

The group is inactive while the Threat Coach or the class-aware advice is off. The note under it says the Coach names only abilities
your character knows and that it cannot know whether a mob can be affected, and that the tactical advice works with
the Plateswarden plates that read threat.

## Features

> What each switch stops is described below. None of it has been tried in the game.

A page between *Settings* and *Info*, in the same window, with **one on/off switch for each of the 40 functions** the
addon has, in eight cards: *Monitor and alerts*, *Coach and advice*, *Crowd control announcement*, *Recording and
analysis*, *Other mobs*, *Nameplates (Plateswarden)*, *Comforts (Vigilwarden)* and *The addon*. Under each name is one line saying what
the function does. It is built the first time you open it.

| What you see | What it means |
|---|---|
| a switch moved | the function turns on or off **at once**, also in a fight, and comes back without a reload. Nothing you saved is deleted when you turn one off |
| *Optional ·* before the line | a function that is **off in a new installation**: it opens a window, draws on the game's own frames or, for the announcement, writes where other players read. Nothing turns it on but its own switch |
| a switch dimmed, with a sentence instead of the line | it cannot be used now, and the sentence says why: *Not available in this version.*, *Plateswarden is not loaded.*, *Turn on first: Threat Coach.* or *This game client does not offer it.* The switch you saved comes back by itself when the cause ends |
| a function with its own card | the page and the card write **the same setting**, so they always agree |

The first card says which choices follow your [[role profile|Settings#role-profiles]] (alerts, Coach and advice, other
mobs, heatmap) and which are the same for every role (everything else), and has the button ***Turn on all but the
optional***. It asks twice (a second click within 8 seconds), turns the functions on **one at a time** (about half a
second), and leaves the eleven optional ones as you left them, on or off. It **never** turns on the crowd control
announcement. *Reset settings* puts every switch back to its default.

**With the keyboard.** With the pointer over the window and out of combat, **Tab** and **Shift+Tab** go from the button
through the rows (the left column first, then the right) and round again, **Space** or **Enter** uses the one with the ring
round it, and the page scrolls to it. A row that cannot be used is reached too, so that you can read why; Space does
nothing there. Every other key, **Esc** and the movement keys included, still goes to the game, and nothing is heard in a
fight.

![The Features page in two columns, theme Nebula](../specs/mockups/previews/settings-features-top-nebula.webp)

*Design preview, not a screenshot.*

The fortieth switch, ***What's new after an update***, is in a last card, *The addon*, and is on in a new installation. It
stops the window that tells you what changed after an update, opened by itself once for each version and account in a quiet
moment; the [[What's new button|About#the-whats-new-button]] on the Info page works with it off too. Turning it back on
shows what you have not seen at your next login, not at once. While it is off nothing is read or saved for it, and the
version you have seen is not updated. New in `v0.24.0`; not tried in the game yet.

![The end of the Features page with the card The addon, theme Nebula](../specs/mockups/previews/settings-features-addon-nebula.webp)

*Design preview, not a screenshot.*

**What a switch off stops.** A function you turn off registers no game event, shows nothing, runs nothing and reads and
writes nothing of its own, in a fight and out of it, and everything it shared with others stops when the last of them is
off. Turned on again it works at once, also in a fight, with no reload. A few cases you should know:

- ***Threat Monitor window* off** turns off **the window, not the reading of the threat**: the Monitor window is not there, no
  rule (*In group or combat*, *Always*, *In combat only*) opens the window, and the *minimal view*, the *colour of the rows*,
  the *marks on the raid frames* and the *count of hostile plates* go with it, because they live in it. Recording, the Coach on
  the plates, the sound of the alerts and the mob window go on. `/atw`, the minimap button and the Addon Compartment open the
  [[Reports window|Combat-Reports#the-reports-window]], or this page when the reports are off too: a click never does nothing. `/atw demo` and
  `/atw view` answer that the window is off. The Monitor window you had open closes and comes back when you turn it on
  again; nothing you saved is touched.
- ***Record fights* off** closes the fight being recorded and **keeps it**; the saved recordings stay and can be read.
  Turned on in the middle of a fight, it records from the next one.
- ***Role signals*, *Pet signals*, *Signal: may flee* and *Time to pull* off** stop their rules and the readings they need;
  the three switches of the *Signals* card are dimmed with *Off in the Features page: Role signals.*, and the report loses the
  line of the threat drops.
- ***Reports window* off** takes away the window, the *Reports* button, the *Last fight* button, the notice after a fight (its switch in *Recording* is
  dimmed with *Off in the Features page: Reports window.*), the *Last report* and *Last replay* entries of the menu, and
  everything that lives in the reports: the *Aggro lost* card, the timeline, the replay, Analytics and the export.
  `/atw reports` and `/atw replay` answer that it is off. An open Reports window closes and does not open again by
  itself. **No recording is deleted or changed**, and fights are still recorded; the short summary of
  a fight recorded meanwhile (the main enemy and your worst state in the list) is made when the reports are back.
- ***Aggro lost card*, *Timeline*, *Threat Replay*, *Analytics* and *Export* off** take out their part and leave the rest:
  the report you are reading stays open and is drawn again without it. An open replay or export box closes and a
  comparison being built stops. The replay needs the timeline, and the export needs Analytics, so turning one of those off
  stops both; your choice for the second comes back by itself with the first. Without the *Aggro lost card* the losses
  are also out of the replay, the export and the comparison.
- The marks on the raid frames come back **at the end of the fight** if you turn them on, or the window, in the middle of
  one, because the game does not let the addon read where its frames are during a fight.
- ***Enemy nameplates* off** (Plateswarden) gives you the game's own nameplates back at once, in a fight too.
  ***Your threat on the nameplates* off** keeps the addon's plates and takes away the badge, the percentage, the advice
  above the name and the call icons; on the *Plateswarden* card the five settings that draw from it are dimmed with *Off
  in the Features page: Your threat on the nameplates.* The [[tactical advice|Alerts-and-Coach#the-coach-on-the-plates]]
  of the Coach stops too, because it reads the enemies' casts from the plates that read threat.
- **Vigilwarden's comforts** stop one by one, or all together with *Use Vigilwarden*. When neither the enemies near their
  aggro radius nor the distance of group members is on, the addon asks the game no range question at all. Two things wait
  for the end of a fight: the buttons of *click a row to target the enemy* (the game does not let them be changed in
  combat; it hides them then anyway), and the distance labels of group members turned on in the middle of one.
- With **everything** off, the addon keeps only the handful of game events it needs to load, to notice a fight and the
  group, and to redraw at a change of the screen size; nothing runs on a timer.

## Legend

> Not tried in the game yet.

A page between *Features* and *Info*, in the same window, that explains **every colour, icon, mark and symbol** of the addon.
`/atw legend` opens it. It has five tabs: *States and values*, *In combat*, *Nameplates*, *Vigilwarden* and *After the fight*.

The pictures are drawn like the addon itself, so they follow your theme, palette and *Marks* setting, and the sentences use
your own Warning and Danger thresholds. It explains **only what you can meet**: nothing of a function you have turned off, of
a module you have unticked or of a setting that hides it (cast bar, level, *Risk colour on the bar*), and a tab with nothing
left is not there.

The legend is in a folder of its own, `AzerothThreatwarden_Legend`, that the game loads only when you open the page. If you
untick it in the **AddOns** list, the page says so.

## Recording

Saved for the whole account, below *Alerts*. What the recordings are is on [[Combat Reports|Combat-Reports]]. Every
change applies at once.

![The Recording card of Settings, theme Nebula: the top and the page scrolled down](../specs/mockups/previews/settings-recording-nebula.webp)

| Option | What it does | Choices | Default |
|---|---|---|---|
| Record fights | recording on or off | on / off | on |
| When | which fights are recorded | In a group or instance, In instances, Always | In a group or instance |
| Recording rate | how many times a second the readings are saved; saved when you release the slider | 1 to 5 Hz | 2 Hz |
| Keep at most | how many recordings are kept | 5 to 100 | 25 |
| Size limit | the estimated space they may take, in steps of 0.5 MB | 0.5 to 8 MB | 2 MB |
| Notice after a fight | a line in the window with *Open report*; never in chat, never a sound. On by default | on / off | on |
| Delete all recordings | removes every closed recording, after [the question](https://github.com/Finland6738/azeroth-threatwarden/wiki/Combat-Reports#deleting) that says how many | button | |

Past the number or the size limit the **oldest recordings are removed at once**. The card says how much space the
recordings take (an estimate) and reminds you that they keep the names of your companions, on this computer only.

## Reset

**Reset settings** puts the appearance, the language, the minimap button, the monitor settings, the alerts and Coach
and the recording settings back to the defaults, and drops the damaged data the addon had set aside for bug reports. It
asks for a second click, within a few seconds. Your recordings are not deleted here; the window's place is reset with
*Reset window*. With the [role profiles](#role-profiles), the settings of a profile go back to what the
profile in use holds when new, and the other two profiles are not touched.

## Read-only data

If your saved data was written by a newer version of the addon (or could not be updated), the page says so: the addon
works, but changes are not saved ([[Privacy and Data|Privacy-and-Data]]). A card where you try a change then says
*Not saved: your saved data is read-only.*
