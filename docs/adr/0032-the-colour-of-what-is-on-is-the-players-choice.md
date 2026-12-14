# 0032. The colour of what is on is the player's choice

- Status: Accepted (owner's decision of 2026-12-14)
- Date: 2026-12-14

## Context

Azeroth Accord, whose look this addon follows ([ADR 0015](0015-interface-follows-the-ecosystem-style.md)), moved its
active controls from the theme's accent to a teal (its ADR 0042), because the accents are near class colours and both
addons write names in class colours. Here a teal has two more neighbours to keep away from: the threat state SAFE and
the outcome `ok`. Accord's own teals are near `ok`: 6.3 apart (CIEDE2000) in Nebula and 9.6 in Aurora, where 10 reads
as clearly different.

The owner saw the same controls in both colours and decided: *"facciamo scegliere al player di default theme ma se
vogliono anche verde acqua"* (let the player choose: the theme by default, and teal too if they want it).

## Decision

1. **A setting, `account.settings.activeColour`**: `theme` (the default, the look of before) or `teal`. It is saved for
   the account like the theme, is not part of the role profiles, applies at once and goes back with *Reset settings*.
2. It covers **what is on in a control**: a switch, the chosen segment, the fill of a slider, the field with the
   keyboard and an open menu. With `theme` they are in `accent`, and the chosen segment in `raised`. Tabs, filled
   buttons, bars, the ring of the player's own row and the marks of a chosen row stay in `accent` in both.
3. **One teal per theme**, the token `control-active`: `#36B7AE` in Nebula, `#39B8AA` in Warden, `#00695F` in Aurora. The
   first two are at least 10 from SAFE and from `ok` in every palette, seen with normal vision and with the deficiency
   the palette is for, and at least 15 from every class colour.
4. **Aurora is a named exception against `ok`** (9.6 in the standard palette, 2.6 in the blue-yellow one). On a light
   surface the only teals that reach 10 are almost black. The owner chose `#00695F` on the mockups: the player asks for
   this colour, and a control also says its state with a place or a shape (the thumb of a switch, the fill of a
   segment), so nothing is read from the colour alone. It still keeps its distance from SAFE, like the others.

## Alternatives considered

- **Teal for everybody, as in Accord**: the owner prefers the theme's own colour as the default.
- **Accord's values**: too near `ok` in Nebula.
- **A free colour**: nothing would guarantee contrast nor the distance from the states ([SPEC-07 AC-05](../specs/SPEC-07-multi-target-heatmap-profiles.md#5-accessibilità-m84)).
- **An almost black petrol in Aurora** (`#133E48`, 11.4 from `ok`): it does not read as teal.

## Consequences

- The controls ask for a role (`active`, `on-active`, `segment`…), never for `accent` or `control-active`; a new control
  does the same and follows the choice by itself.
- The distances are checked by `tools/check_colour_vision.py` and `Tests/test_theme.lua`, the exceptions by name and with
  the value they must keep.
- Not verified in the game.
