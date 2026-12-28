# 0040. The reports have a window of their own, and Escape closes one window at a time

- Status: Accepted (the owner's decision on the approved design; what the real client does with it is not tried yet)
- Date: 2026-12-28

## Context

Until M18.10 the reports were the wide layout of the Monitor's window: opening them turned the small window over the
game into a large one, and closing them turned it back. The owner asked for a window of their own, so that the Monitor
is never changed by reading a report.

A second window makes `Esc` matter. The client hides, in one press, **every** shown frame named in `UISpecialFrames`
(azeroth-kit, client facts I8). With one name for each window, one press would close the Monitor, the reports, the
replay and Settings together.

## Decision

1. **`UI/ReportsWindow.lua` is a window of its own.** It is only the shell; the content is the view of `UI/Reports.lua`.
   It never opens by itself, it keeps its place and size for each character, and it changes nothing in the Monitor. The
   word *Reports* in the Monitor is a button that opens and closes it.
2. **The addon writes one name in `UISpecialFrames`,** a stand-in frame (`UI/Widgets/Escape.lua`). When the client hides
   it, the addon closes the one surface on top and shows the stand-in again on the next frame if others are left.
3. **The order:** a menu, then a dialog or a box, then Settings, then the windows, the last opened first. A window that a
   rule opened by itself goes under the ones the player opened.
4. **It is a temporary module.** The kit ([ADR 0038](0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)) brings
   the windows and their `Esc` order. No generic window class is built here.

## Alternatives considered

- **One name for each window.** Nothing to write, but one press closes everything, which the design refuses.
- **Keys read by each window** (`OnKeyDown` and `SetPropagateKeyboardInput`). Changing the propagation is protected in
  combat, so `Esc` would not work in a fight, where the windows are open.
- **The reports as a second layout of the Monitor, moved aside.** The player cannot then have both on the screen.

## Consequences

- One press closes one thing, with any number of the addon's windows open.
- After a press the stand-in is shown again one frame later: a second press on the same frame does nothing of ours.
- That the client behaves so with a frame shown again after it hid it **cannot be proved offline**; it is in the list of
  things to try in the game.
- The wide size of the old layout (`char.ui.size.wide`) and `char.ui.lastTab` stay in the saved data and are no longer
  read. No migration and no new schema.
