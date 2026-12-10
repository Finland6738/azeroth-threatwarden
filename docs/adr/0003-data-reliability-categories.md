# 0003. Every value shown has a reliability category; unknown is shown, never invented

- Status: Accepted
- Date: 2026-11-25 ([specification](../specs/source-specification.md) §3, binding for every feature)

## Context

The product's value is trust: a threat meter that shows a confident number that is wrong is worse than none. Some data
comes straight from the client, some is computed, some is a projection of a trend, and some explanations can never be
proven from the data the client gives.

## Decision

1. Every value the addon shows, records or reports carries one category: **detected** (read from an API or event),
   **calculated** (derived from detected values), **estimated** (from incomplete samples), **predicted** (a projection
   of a trend) or **hypothesis** (an interpretation that cannot be proven).
2. The interface shows the difference: estimated and predicted values have a visible marker and a tooltip that says so;
   hypotheses are worded as possibilities ("probably", "may"), never as causes.
3. When the client does not expose a value, or answers with a secret value, `nil` or stale data, the addon shows an
   explicit state (**Unknown**, **Not available**, **Insufficient data**), never a guessed number.
4. The data model keeps the category (`ThreatRecord.source`, `confidence`) next to each value, so recordings and
   reports keep it too ([SPEC-02](../specs/SPEC-02-data-model-storage.md)).
5. The Coach never states an exact cause of an aggro loss without evidence, and never recommends a class ability whose
   availability it cannot verify.

## Consequences

- Positive: players can trust what is shown; the limits of the client are visible instead of hidden.
- Negative: more states to design and test; some screens will say "Unknown" often if the client restricts threat.

## Update 2026-12-02: the Coach may name an ability the character knows

The owner asked for advice that depends on the class and on the abilities the character has
([SPEC-09 Q60](../specs/SPEC-09-risks-open-questions.md)). Point 5 of the decision now reads: the Coach never states
an exact cause of an aggro loss without evidence, and **names a class ability only when the game says the character
knows it**. Whether the ability is ready is said only where the game lets the addon read it; where the cooldown is a
secret value the icon carries the game's own cooldown, drawn by the game
([ADR 0024](0024-secret-values-may-be-handed-to-display-widgets-unread.md)), and the addon says nothing about it. An
advice is worded as a possibility (*you can*), never as an effect (*this will*): without the combat log the addon
never knows whether an ability worked. This replaces the answers to SPEC-09 Q11 and Q42 from
[M16](../roadmap/M16-class-advice.md) on; until its switch is on, the Coach names no ability.

Point 3 is unchanged for every value the addon reasons about; what a nameplate may draw of a secret value without
reading it is in ADR 0024.

## Update 2026-12-10: distance bands to enemies

By the owner's decision of 2026-12-10, a **distance band** to an enemy built from the game's yes-or-no range answers
(`11–20 yd`) may be shown, as **detected**; an exact distance or a position of an enemy is still never shown, and an
aggro radius, which cannot be read, is at most **estimated**
([ADR 0031](0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)). Points 1–5 are unchanged: the band is one
more detected value, and a secret or missing answer is *no answer*.
