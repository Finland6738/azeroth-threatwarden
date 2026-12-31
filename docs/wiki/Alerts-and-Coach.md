# Alerts and Coach

> **Not verified in the game yet.** Which threat data WoW Forever gives an addon, and whether the messages help in
> a real fight, are still to be checked; the cooldown and the wording are provisional.

## At a glance

| What you see | What it means | What to do |
|---|---|---|
| a coloured strip with a state badge | an **alert**: a risk has just begun | act on it: ease off, stop, or take the mob back |
| an orange strip with a speech bubble | **advice** from the Coach, with its reason | hold the mouse over it to read why |
| an ability icon after the advice | an ability your character knows that can help | use it if it is ready: the game's cooldown is on the icon |

A **warning** when a risk begins, and one short **piece of advice** with its reason. Both appear in a strip of the
[[Threat Monitor|Threat-Monitor]] tab, between the header of the enemy and the list. Alerts and advice are never written
in chat, yours included, and the addon never opens its window to show you an alert. (The only chat message of the addon
is a separate option, off until you turn it on: the
[[crowd control announcement|Settings#crowd-control-announcement]].)

## The strip

![The strip of a damage dealer: a predicted rise, with its confidence](../specs/mockups/previews/coach-dps-nebula.webp)

| In the strip | Meaning |
|---|---|
| Orange strip and speech bubble | **advice** from the Coach |
| Coloured strip and a state badge (icon and word) | an **alert**: it stays 4 seconds, then the advice comes back |
| Arrow of dots | the base is a *prediction* |
| *HIGH* / *MEDIUM* | the confidence of an estimate or a prediction |
| Struck bell | the alerts are muted |
| *Advice appears during combat* | out of combat |

An empty strip in combat means there is nothing to advise right now. Hover the strip to read the whole message, **why**
(on which data it rests), its kind (*detected*, *calculated*, *estimated*, *predicted*), its confidence, and since when
it shows. The reason never says what caused anything: the addon cannot know it.

In a very low window the strip stays and the header of the list is hidden to keep the rows.

## Alerts

An alert is raised only when something **begins**: your state rises to Warning or Danger, or the unit holding the enemy
changes. Which ones you get depends on your role: you near or on top of the enemy's threat list, your margin as a tank,
the enemy you lost, your pet taking it, or another player in Danger (by default only when you are the tank). The same
kind of alert about the same unit waits 8 seconds before it comes again.

![An alert, with the border of the window in the colour of its state](../specs/mockups/previews/alert-danger-warden.webp)

By default the alert shows in the strip and the **border** of the window takes the colour of its state once, for about
two seconds, without flashing. With the message turned off, the pill at the top shows the state's icon for the same
time, so colour never carries the meaning alone. A **sound** is off by default; when on, it plays only for Danger and
for losing or taking the enemy.

### What to do at Warning and Danger

For a damage dealer or a healer the alerts of your own threat say what to do:

| Your threat | Damage dealer | Healer |
|---|---|---|
| **Warning** (from 82 %) | *Threat 85 %: ease off, fewer casts or lower ranks* | the same |
| **Danger** (from 91 %) | *Threat 93 %: stop damage for a moment* | *Threat 93 %: stop healing for a moment* |

"Lower ranks" means a lower rank of the same spell, which makes less threat; the addon never names a spell or a class.
Alone, or in a group with no tank, you hear nothing when you pull an enemy: the badge reads **Danger**, but there is
nobody to give it back to. If it then goes to someone else, your pet included, while you are still at 91 % or more, you
are told to stop for a moment.

A tank is never told to stop: holding the enemy, it gets the margin alerts on the second (from 82 % and 91 %); a tank
that does not hold it gets only *close to taking aggro* or *very close to taking aggro*. With *state only* data the
alert says what the game shows, without numbers.

### Muting

- `/atw mute`, or the [[key you bind to it|Commands#key-binding]], silences every alert **until the end of the current
  fight**; out of combat, until the end of the next one. Again to unmute sooner. A reload also ends it. The Coach is
  not muted: it is text in the strip (turn it off in [[Settings|Settings#alerts]]).
- **One unit**: right-click its row in the list and choose **Mute alerts about this unit** (again to unmute). It lasts
  until a reload, and no name is saved. Your own row has no such menu.

![The strip while the alerts are muted](../specs/mockups/previews/alert-muted-warden.webp)

### The game's own threat warning

World of Warcraft has its own threat warning in the game options. If it is on, you may get two warnings for the same
thing: turn off one of them. The addon never changes the game's setting.

## Alerts about other mobs

By default the alerts speak only about the enemy the monitor follows. Turn on **Alerts about other mobs** in the
[[Alerts card|Settings#alerts]] to be told about the other mobs of a pull too (the ones of the
[[Dungeon Focus|Dungeon-Focus]]), when the game lets an addon read them.

| Alert | When | Who gets it |
|---|---|---|
| *A mob is on Kor* | someone who is not a tank takes a mob | as **Alerts about others** says (by default only a tank) |
| *Kor is about to pull a mob* | someone is close to taking a mob | as **Alerts about others** says |
| *A mob is not on the tank* | no tank is on the threat list of a mob (a warning, never with a sound) | as **Alerts about others** says |
| *Your threat on another mob is very high* | your own threat on another mob reaches Danger, close to taking it or holding it | you, unless you are the tank |

- Only a **new** condition speaks, and only a worse one: a mob that gets safer says nothing, a mob that cannot be read
  says nothing, and the mob that was your target says nothing when you leave it.
- The same mob waits the cooldown; the alerts about others come at most one every 3 seconds, the most serious first.
  The mute and the muted units apply, and a tank is never told about being close to pulling.
- With the window closed they reach you only while the **sound** is on.
- These alerts are not written in chat and nothing of them is recorded: reports and replay hold the monitored enemy only.

## The Coach

One tip at a time for your role (tank, damage dealer or healer), for example *Threat rising: consider delaying your
burst*, *Ease off: less damage, fewer casts or lower ranks* (from 82 %), *Very close to taking aggro: stop damage for a
moment* (from 91 %; a healer reads *healing* instead of *damage*) or, for a tank, *the second may overtake you*. Every tip has its reason. Its own words never name an ability or a class (it can show an
[ability your character knows](#class-aware-advice), named by the game),
and it says *Not enough data for advice* (with why) when the game does not give enough.

![Not enough data for advice, and why](../specs/mockups/previews/coach-unknown-nebula.webp)

![The strip of a tank: the second may overtake](../specs/mockups/previews/coach-tank-warden.webp)

Which threat data WoW Forever gives is still being checked: with *state only* data the messages have no numbers, and
with unreadable data there is nothing to alert about.

## The pet

> New in `v0.21.0`; not tried in the game yet.

Two more tips of the Coach are about your pet, for any role:

| Tip | When | What it is |
|---|---|---|
| *Your pet may have pulled on its own* | a pet set to aggressive entered combat while you had done nothing for 3 seconds | a **hypothesis**: an order to the pet cannot be seen; once per fight |
| *A mob is on your pet* | a mob is held by your pet, from its threat list or its target | read from the game; not for your own mob when you are alone, nor after the pet's alert, nor with the pet alerts off |

A third tip, *May flee and bring more enemies* (a **hypothesis**: a humanoid mob you fight with little readable health left),
is in the addon from `v1.0.0` but **stays silent**: it needs the number the game uses for a *humanoid* creature, which only
the probe can give, and the addon does not guess it. Until then it reads no enemy health for it.

The [[Features|Settings#features]] page has a switch for the pet's tips: off, the addon does not listen to the game for
them and reads nothing about your pet. Turning the Threat Coach off stops them too. *Signal: may flee* has a switch of
its own on the same page, on in a new installation.

## The Coach on the plates

With [[Plateswarden|Plateswarden#your-threat-on-the-plates]] the Coach also speaks **on the plates**: above the name of
each mob in Warning or Danger stands a short advice about that mob (*Ease off*, *Stop damage*, *Take it back*, *Margin
shrinking*…), judged on that mob with the same rules as the strip and in the colour of its badge, at the same time on
as many mobs as need it. The strip still shows **one** advice, as before, and its mob's plate shows the same one. The
rules about several mobs or about recorded drops stay in the strip. The *Advice above the name* option turns the plates'
advice off; with the Coach off there is none.

## Class-aware advice

> The [[Advice card|Settings#advice]] turns it off.

In Warning and Danger the Coach can add to its advice **one ability your character knows**, for its threat. Its icon,
with the game's own cooldown drawn on it, and its name (from the game, in the game's language) stand at the right of
the advice in the strip; on a Plateswarden plate they follow the short words above the name, on each plate that allows
one (the same ability may stand on several plates; a tool that needs another player, as *Protects another*, stays in
the strip). The general advice stays as
it is, word for word.

| Kind | For | When | The tooltip says |
|---|---|---|---|
| Drops threat | damage dealer, healer | the enemy is on you | *You can use …: it can drop your threat.* |
| Lowers threat | damage dealer, healer | Warning, Danger, the enemy on you, or a healer high on several mobs | *You can use …: it can lower your threat.* |
| Takes the mob back | tank | someone else has the mob or is above you | *You can use … to try to take the mob back.* |
| Protects another | tank | the second on the list is close | *You can use … on …: it can lower their threat.* |

**What the addon knows**

- Which abilities of its table **your character knows**, at the highest rank known. Anything the game does not answer
  clearly counts as not known.
- Whether the ability is ready, **only when the game lets an addon read it**. Otherwise the tooltip says *Whether it is
  ready: see its icon.*
- Whether it is usable now (stance, form, resources) and, in the tooltip, *Out of range now*, when the game says so.

**What it never knows**

- **Whether an ability worked** (resisted, missed, immune) or how much threat it removed: there is no combat log. The
  tooltip always ends with *Whether it works cannot be known.*
- Whether the effect is already on you or on the other player.
- Anything about pet, racial or item abilities: they are not in the table.

The table comes from Classic Era, which is not Forever: it is still to be checked class by class in the game
([per-class list](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/abilities.md)). Mage
and Warlock have no tool in it and get the general advice only. Turn the advice, or one kind of tool, off in the
[[Advice card|Settings#advice]].

## Tactical advice

> The [[Advice card|Settings#advice]] turns each rule off.

Besides threat, the Coach can say one more thing about a mob: **a tool your character knows** that could help. It is
always worded as a possibility (*you can*), never as a promise.

| Rule | For | When | The plate says |
|---|---|---|---|
| Interrupt | everyone | a mob you follow is casting and you know an interrupt, a silence or a stun | *Interrupt* |
| Control a mob | damage dealer, healer (never the tank) | a mob is on someone who is not a tank and you know a stun, a sheep-like spell, a root or a slow | *Control* |
| Weaken an elite | everyone | an elite or boss held by a tank, and you know a damage-lowering debuff | *Weaken* |
| Remove an enemy buff | everyone | only if the game shows enemy buffs (a probe check decides) | *Remove buff* |

A threat advice of the same urgency always wins: tactical advice never hides *Danger*. On a plate each mob gets its own
advice; the strip keeps one tip. The tooltip of an *aggro* advice for a healer or damage dealer may add *Moving towards
the tank may help it take the mob back*, with no distance and no direction.

**It needs the Plateswarden plates that read threat.** Tactical advice looks at one mob at a time, and the addon can
only follow a mob it can see on a plate; with the game's own nameplates, with Plateswarden off, or with *Your threat on
the nameplates* turned off in the [[Features page|Settings#features]], there is no tactical
advice ([SPEC-09 Q105](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/SPEC-09-risks-open-questions.md)).

### What it cannot do, and why

- **Where mobs are, where they go, how far they are, or a path.** The game does not tell an addon the position of an
  enemy, so there is no *move away*, no *the patrol is coming* in combat and no distance in meters.
- **Whether a mob can be affected** (immune, too high a level, the wrong creature type) or whether the ability worked:
  not readable, and there is no combat log. The tooltip says so.
- **Whether a mob can be interrupted** only when the game lets an addon read it, and in dungeons it usually does not. Then the
  strip says *you may be able to interrupt it* and the tooltip *Whether it can be interrupted is not known*. On the plate the
  game itself shows *Interrupt* only if the cast can be interrupted, without telling the addon; if nobody knows, the plate says
  *Interrupt?*. An *Interrupt* the addon is not sure of never replaces a threat advice such as *Ease off* on a plate.
- **Fears:** left out on purpose, a feared mob can run into other enemies.
- **Whether your debuff is already on the mob**, until a probe check shows that enemy buffs and debuffs can be read.

The per-class list of abilities is still to be checked in the game
([per-class list](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/abilities.md)).

## Role signals

> Settings has a [[Signals card|Settings#signals]] for it, and the demo shows one of the tips. The
> [[Features|Settings#features]] page has a switch for them; off, nothing is followed, the line of the drops leaves the
> report, and the three switches of the card are dimmed.

Four more tips for your role, from the same data the monitor already reads. They are **hypotheses** where the data
cannot say more: they say *probably*, they never name a cause, an ability or a class, and they are never an alert (no
sound, no border). Hold the mouse over the strip to read the reason and *Basis: hypothesis*; a hypothesis has neither
the prediction mark nor a confidence pill. The cause is never known: a threat can drop because of a full gap in the
readings, a change of who holds the enemy, or many things the addon cannot see.

![A role signal shown as a hypothesis: your threat probably dropped](../specs/mockups/previews/coach-hypothesis-nebula.webp)

*Design preview, not a screenshot, with invented data.*

| Tip | For | When it shows | What it is |
|---|---|---|---|
| *Kor may take another mob in about 4 s* | tank | another mob **you hold** may change hands within 10 s (needs the Dungeon Focus and Time-to-Pull) | predicted, with its confidence |
| *Kor's threat probably dropped: 80 % to 31 %* | tank | while you hold the enemy, someone who was at Warning or more fell by at least 25 points in a second | hypothesis; with the game's raw threat readable, *Kor's threat dropped* and a calculated fact |
| *High threat on 2 mobs: ease off healing* | healer | you are at Warning or above on at least 2 mobs (needs the Dungeon Focus) | calculated |
| *Your threat probably dropped: 90 % to 41 %* | damage dealer, healer | your own percentage fell by at least 25 points in a second, from at least 50 % | hypothesis, or calculated with raw threat |

A drop is counted only between readings that are close in time, with **no gap, no stale reading and no change of who
holds the enemy** in between, with the same holder for at least 3 seconds, and at most once every 3 seconds for the
same unit and enemy. Someone who **leaves the list** has not dropped. The tip stays 5 seconds and has the lowest
priority: a fact or a prediction about the same fight always comes first.

### What it cannot do, and why

The idea behind these tips was to also show resisted taunts, resisted threat drops, redirected threat and the
abilities that do these. WoW Forever gives addons **no combat log**, and recognising an ability means naming it,
which the addon does not do. So, signal by signal:

| Signal | Verdict | Why |
|---|---|---|
| A damage dealer closing in on the monitored enemy (tank) | **built** | it is the existing *the second may overtake you*: the percentage is already 100 at the pull, for melee and for ranged |
| A damage dealer closing in on **another** enemy (tank) | **built** | the tip about another mob above, with the pull time of the Dungeon Focus |
| The healer's threat on several enemies | **built** | a count of the enemies where the healer is at Warning or above |
| A threat drop seen in the readings | **built, as a hypothesis** | a calculated fall of the percentage; what caused it is not known |
| A resisted taunt | **waits** | it needs the combat log (not there) or recognising the taunt among the group's casts, i.e. naming abilities: waits for the probe and for your decision (SPEC-09 Q42) |
| A resisted threat drop | **waits** | without recognising the ability, the absence of a drop says nothing |
| Redirected threat | **not possible** | the amount cannot be told apart from the tank's other threat; seeing the aura would mean recognising it |
| Precise abilities, by name | **waits** | recognising them means naming them, which Threatwarden does not do (the Coach never names an ability or a class) |
