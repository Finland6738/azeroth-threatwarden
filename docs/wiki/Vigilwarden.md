# Vigilwarden

> **Not released yet.** Vigilwarden is in no version you can download: the zip of the latest release does not have it, and
> there is nothing to install or turn on. This page describes what is being built; it is planned for `v0.21.0`. Nothing of
> it has been tried in the game.

**Vigilwarden** will be a companion of Azeroth Threatwarden for small comforts, in a folder of its own like
[[Plateswarden|Plateswarden]]: whoever does not want them unticks one line in the game's *AddOns* list, and none of them
exists.

## What exists today

The module and its first three comforts, all switched off, in the source code of the project. With a copy made from the source
code you see *Azeroth Threatwarden: Vigilwarden* in the game's *AddOns* list, and it does nothing: no card in Settings,
no line in `/atw help`, and `/atw vw` answers *This arrives in a later version.*

## Why a setting cannot be changed

The first comfort. In the Settings window some choices are greyed out: the sounds of the alerts while alerts are off, the
*Reload now* button while the chosen language is already on screen, and so on. With Vigilwarden, pointing at one of them
says why, and what turns it back on (for example *Alerts are off. Turn them on in the Alerts card.*). When more than one
thing is in the way, the line names the first to fix. It can be turned off with *Explain disabled settings* on the
Vigilwarden card. Without the module, or with that switch off, nothing is added; the few hints the addon already gave stay.

## Your threat next to the pointer

The second comfort, off unless you turn it on with *Your threat near the cursor* on the Vigilwarden card. In combat, when
you point at an enemy that has you on its threat list, a small label next to the pointer says where you stand, in the same
words as the threat list:

| What the game lets the addon read | The label |
|---|---|
| the values | the state mark and your percentage (for example *72%*), *detected* |
| only the state | the state mark and its word (*SAFE*, *WARNING*, *DANGER*), with no number, *detected, state only* |
| nothing | *UNKNOWN* and why (secret value, out of date, not available) |

A mob that does not have you on its list shows nothing. The label never takes your clicks, shows only in combat, and uses
a reading the addon already has when there is a fresh one, else reads at most five times a second. Four sliders set how
far it sits from the pointer, its text size and its opacity.

## The game icon flashes on critical alerts

The third comfort, off unless you turn it on with *Flash the game icon on critical alerts* on the Vigilwarden card. It is
for when another window is in front of the game, or when you do not look at the screen: the game's icon in the taskbar
flashes when you take aggro, lose the mob as a tank or reach *Danger*. Nothing flashes on the screen.

It follows the alerts of the addon that are about you, so it works with their window, border effect and sound off too,
but not while alerts are off or muted, and never in the demo. It flashes at most once every 10 seconds; an alert in
between is skipped. The switch is greyed out when alerts are off or this game client has no such function. Whether the
icon really flashes on this client has not been tried.

## How it will work

Once a release turns it on:

| Where | What you do there |
|---|---|
| the game's *AddOns* list | untick *Azeroth Threatwarden: Vigilwarden* and type `/reload` to be without it; your choices stay saved |
| the *Vigilwarden* card of [Settings](https://github.com/Finland6738/azeroth-threatwarden/wiki/Settings) | turn it on or off at once, without a `/reload`; when the module is unticked, the card says how to enable it |
| `/atw vw`, `/atw vw on`, `/atw vw off` | the same from the chat box; the answer is only in your own chat |
| `/atw vw status` | says whether it is on, and which of its parts are |

It needs Azeroth Threatwarden of the **same version**: a Vigilwarden of another version does nothing, and both the card
and `/atw vw` say so. Azeroth Threatwarden works the same without it.

Like the rest of the addon, it stays on your computer: no network, no messages to other players, nothing posted in chat
([[Privacy and Data|Privacy-and-Data]]).

## What is planned for it

These are plans, and they can change: distance to enemies and a few more comforts. The plan is in the
[roadmap](https://github.com/Finland6738/azeroth-threatwarden/blob/main/ROADMAP.md).
