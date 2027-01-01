# In-game checklists

The offline tests prove that the code agrees with our assumptions about the client; these checklists prove that the
client agrees with the code. Each milestone ends with one, `M<N>.md`, written in its last step and run by the owner in
WoW Forever ([SPEC-08 §4](../specs/SPEC-08-quality-probe-release.md#4-prove-nel-client)); `release.md` is the full check
before `v1.0.0`: it gathers the package, the saved data, the probe, every checklist and the Definition of Done, and
ends with the go / no-go for `v1.0.0`. By the owner's decision of 2026-12-13 they were to run on `v0.23.0`; by that of 2026-12-22 `v1.0.0` came out first; they run on the latest published version, now `v1.3.0`. Results are
reported with the *In-game test report* issue form.

| Checklist | Milestone | State |
|---|---|---|
| [M1.md](M1.md) | M1 Foundations | written, **not run yet** |
| [M2.md](M2.md) | M2 Threat Monitor | written, **not run yet** (run it with the [M0 probe](../spike/README.md)) |
| [M3.md](M3.md) | M3 Alerts and Threat Coach | written, **not run yet** (after or with M2; the switches are on from `v0.3.0`) |
| [M4.md](M4.md) | M4 Recording and report, MVP check | written, **not run yet** (after or with M2 and M3) |
| [M5.md](M5.md) | M5 Threat Timeline and Replay | written, **not run yet** (after or with M4; the switches are on from `v0.5.0`) |
| [M6.md](M6.md) | M6 Threat Analytics and export | written, **not run yet** (after or with M5; the switches are on from `v0.6.0`) |
| [M7.md](M7.md) | M7 Multi-target and Dungeon Focus | written, **not run yet** (with checks P5 and P6 of the probe; the switch is on from `v0.7.0`) |
| [M8.md](M8.md) | M8 Profiles, heatmap, accessibility, window comfort, translations | written, **not run yet** (with checks P9–P11 of the probe; the switches are on from `v0.8.0`) |
| [M9.md](M9.md) | M9 Zero-clutter | written, **not run yet** (the switch is on from `v0.9.0`; with `release.md`, before `v1.0.0`) |
| [M10.md](M10.md) | M10 "Why did we lose aggro?" | written, **not run yet** (the switch is on from `v0.10.0`; needs a party, probe P6) |
| [M11.md](M11.md) | M11 Time-to-Pull, mob window, Settings window | written, **not run yet** (windows from `v0.11.0`; the `timetopull` switch is on from `v1.0.0`; with checks P2, P3, P5, P6 and P10 of the probe) |
| [M12.md](M12.md) | M12 Role signals | written, **not run yet** (the `rolesignals` switch is on from `v0.12.0`; needs a party; with checks P2, P3, P5, P6, P7, P9, P10 of the probe) |
| [M13.md](M13.md) | M13 Pre-aggro | written, **not run yet** (the `preaggro` switch is on from `v1.0.0`, the option off until you tick it; with checks P10 and P13 of the probe) |
| [M14.md](M14.md) | M14 Plateswarden: own enemy nameplates | written, **not run yet** (the `plates` switch is on from `v0.15.0`; with checks P10 and P14 of the probe) |
| [M15.md](M15.md) | M15 Threat on the nameplates | written, **not run yet** (the `platethreat` and `plates` switches are on from `v0.15.0`; with checks P2, P3, P5, P6, P9 and P10 of the probe) |
| [M16.md](M16.md) | M16 Class-aware advice | written, **not run yet** (the `classadvice` switch is on from `v0.16.0`; with check P15 of the probe) |
| [M17.md](M17.md) | M17 Tactical advice | written, **not run yet** (the `tactics` switch is on from `v0.17.0`; needs the Plateswarden plates; with check P16 of the probe) |
| [M18.md](M18.md) | M18 Call icons | written, **not run yet** (the `callicons` switch is on from `v0.18.0`; needs a second player and the Plateswarden plates; with check P17 of the probe; section 11, about 10 minutes, for what is new in `v1.3.0`) |
| [M19.md](M19.md) | M19 Interface translations | written, **not run yet** (no switch; with check P18 of the probe; on `v0.23.0`) |
| [M20.md](M20.md) | M20 Coach signals and Vigilwarden | written, **not run yet** (six switches, five on from `v0.21.0`, *may flee* off; *may flee* needs check P16 of the probe; on `v0.23.0`) |
| [M21.md](M21.md) | M21 Distance bands and aggro proximity | written, **not run yet** (four switches, on from `v0.21.0`; with check P19 of the probe; on `v0.23.0`) |
| [M22.md](M22.md) | M22 Behind the camera and the distance of group members | written, **not run yet** (two switches, on from `v0.22.0`; with check P20 of the probe; also the themes and colour vision change; on `v0.23.0`) |
| [M23.md](M23.md) | M23 The player chooses the features | written, **not run yet** (the `featuretoggles` switch is on from `v0.23.0`; on `v0.23.0`) |
| [M24.md](M24.md) | M24 Crowd control announcement and ground pool alert | written, **not run yet** (two switches, on from `v0.23.0`; the announcement needs a second player; on `v0.23.0`) |
| [M25.md](M25.md) | M25 The What's new popup | written, **not run yet** (the `news` switch is on and the folder in the package from `v0.24.0`: run it on that release; one step edits a line of the saved file) |
| [M26.md](M26.md) | M26 The shared library | written, **not run yet** (no switch; one client and one character, about 20 minutes; on `v1.2.0`; the owner used M26 in the game on 2026-12-28 and found nothing wrong) |
| [M27.md](M27.md) | M27 The reports loaded when they are opened | written, **not run yet** (no switch; one client and one character, about 15 minutes; on the release after `v1.3.0`, or a build of `main`) |
| [abilities.md](abilities.md) | M16 The ability table, class by class | written, **not run yet** (the `classadvice` switch is on from `v0.16.0`; with check P15 of the probe) |
| [release.md](release.md) | Full release check and go / no-go for `v1.0.0` | written, **not run yet** (`v1.0.0` came out before it, by the owner's decision of 2026-12-22, [SPEC-09 Q31](../specs/SPEC-09-risks-open-questions.md); it runs on the latest published version, now `v1.3.0`) |
