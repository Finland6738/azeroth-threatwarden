# 0038. Shared code comes from azeroth-lib and the kit, embedded in the package

- Status: Accepted (the owner's decision; the *Jobs* module is embedded since M26.3; the kit is fetched since M28.1 and not loaded yet, [ADR 0044](0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)). Which modules are taken, and what *not embedded* means in point 6, is [ADR 0039](0039-only-jobs-of-azeroth-lib-is-taken-now.md). Amends points 2 and 3 of [ADR 0012](0012-reuse-accord-and-unspoken-foundations.md) and point 2 of [ADR 0015](0015-interface-follows-the-ecosystem-style.md)
- Date: 2026-12-26

## Context

ADR 0012 (foundations from Accord and Unspoken) and ADR 0015 (the look of the family) chose copies and no shared library, so that the addons could be installed together and evolve separately. Both named the cost: duplicated code to keep in step by hand.

On 2026-12-26 the owner's six addons were compared. The copies have drifted apart, and fixes made in one did not reach the others. The owner wants a change to be made once, in a shared place. The earlier objections were against a shared addon that players install, or against one addon depending on another. Neither is needed: shared code can travel inside the package, as Ace3 already does here.

## Decision

1. **Shared code comes from two repositories** ([azeroth-lib ADR 0003](https://github.com/Finland6738/azeroth-lib/blob/main/docs/adr/0003-one-library-for-everybody-one-kit-for-the-owners-addons.md)):
   - **`azeroth-lib`** (MIT), generic modules that run in the game, each a LibStub library: events, long messages, and in time timers, guarded calls, the player's identity, saved variables, long work and the error report;
   - **the kit** ([`azeroth-kit`](https://github.com/Finland6738/azeroth-kit), GPL-3.0), the interface of the family (theme engine, common themes, motion, widgets, media) and the development tools (mock client, checks, release scripts, workflows). Its interface files are embedded and run in this addon's own namespace, so another addon never changes the look of this one.
2. **The addon stays independent.** Both are embedded at a fixed tag. The player installs nothing more, there is no load order between addons, and no addon comes to need another one because of them.
3. **Our own code stays until its replacement is ready:** the module or the kit part is released, the tests of this addon pass with it, and one pull request makes the change. Only what the addon uses is embedded.
4. **Until then the copies are valid.** A fix found in one copy is carried to the others by hand, and to the shared module when there is one. No new code is copied from another addon when the library or the kit already has it.
5. **What stays here:** threat, recordings and nameplates, the combat window, the Warden theme and the state colours, the settings, and the wrappers of client functions that only Threatwarden uses.
6. **No network, as before** ([ADR 0001](0001-local-only-addon-no-network.md)): the modules that send messages are not embedded.

## Alternatives considered

- **Go on with copies.** No work now, and every fix must be repeated in each addon, or is lost.
- **A library addon that players install.** Still rejected, for the reason given before: one more thing to install and update.
- **The interface as a LibStub library.** The newest copy would serve every addon, so a release of one would restyle the others.

## Consequences

- Positive: a fix is written and tested once, and the addons stop drifting apart.
- Negative: this addon must raise its tag and be released to receive a fix, and moving to the shared code is work spread over many steps.
- For `azeroth-lib` the newest copy embedded by any addon is the one that runs in the game, so its released functions must keep working.
- Not verified in the game: what has moved (*Jobs*, M26.3) was never tried there with this addon.
