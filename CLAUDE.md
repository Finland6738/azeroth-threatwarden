# Instructions for development sessions

The owner speaks Italian: talk to them in Italian. Code, comments, commits, pull requests, issues, README and ADRs are
in English; the wiki is in English only (no `docs/wiki/*-it.md` page, `tools/check_docs.py` checks it,
[ADR 0028](docs/adr/0028-the-wiki-is-in-english-only.md)); the specification in `docs/specs/` is in Italian; the interface is English by default
with Italian, one locale file each ([ADR 0009](docs/adr/0009-interface-and-documentation-languages.md)).

## Where things are

- The owner's original specification: `docs/specs/source-specification.md` (the source of truth on **what** the addon
  does). Detailed specification: `docs/specs/` (SPEC-00…SPEC-09). Decisions: `docs/adr/` (index in
  `docs/adr/README.md`). User manual: `docs/wiki/`. Plan: `ROADMAP.md` and the milestone files in `docs/roadmap/` (take
  the first unticked step, tick it in the same PR with a short *Done* note).
- Open questions for the owner: `docs/specs/SPEC-09-risks-open-questions.md` (Q1, Q2…, each with a proposed answer that
  the code applies until the owner decides; each answer changes in one place).
- WoW Forever API dump: `../WoW-Addons/docs/api.json` (consult only, never copy,
  [ADR 0002](docs/adr/0002-wow-forever-target-and-api-dump.md)).
- Shared code comes from the library `azeroth-lib`, embedded at the tag in `.pkgmeta`, no more from a new copy of another
  addon ([ADR 0038](docs/adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md); only the modules of
  [ADR 0039](docs/adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md) are taken). The kit, `azeroth-kit`, is fetched by `tools/kit.py fetch`, not loaded and
  not shipped until M28.4 ([ADR 0044](docs/adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md)); `tools/kit.py` and the fetched copy are never edited here.
  The development tools are the kit's (M28.2): a file of `tools/` adds this addon's rules to them, their exceptions are in `kit.toml`. Only what neither it nor the kit has is
  copied, from the sibling projects, read only: `../azeroth-accord` (process, tools, Core, UI kit, tests) and
  `../azeroth-unspoken` (architecture document, UI review, assets pipeline); same owner, GPL-3.0
  ([ADR 0012](docs/adr/0012-reuse-accord-and-unspoken-foundations.md)). Each copied file says where it comes from.

## Rules of the code

- Every value shown has a reliability category (detected, calculated, estimated, predicted, hypothesis); unknown is
  shown as unknown, never invented; secret values are never read ([ADR 0003](docs/adr/0003-data-reliability-categories.md)).
- Every game API goes through Compat, `Core/Compat.lua` and the files of `Core/Compat/` and no other
  ([ADR 0045](docs/adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)), and is checked against the dump; no `UI/` file calls a game API.
- No network, no addon messages, nothing posted in chat by default ([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)).
- No globals except the addon's; saved data versioned with migrations; every visible string a locale key in `enUS`
  and `itIT`; no colour outside `UI/Theme.lua`; unfinished parts behind `Core/Features.lua`.
- No change without tests (`Tests/`, lupa and the mock client, [ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)).

## Git automation (authorized by the owner, ADR 0006)

For every milestone step or fix:

1. Branch from an up-to-date `main`: `step/m<N>-<k>-<name>` (or `fix/…`, `docs/…`, `chore/…`). Never commit to `main`.
2. Do the work. In the same branch update `CHANGELOG.md`, the affected specs/ADRs (and the ADR index), `README.md` when features or status change, `docs/wiki/` (English) for anything user-visible, and the
   step's checkbox in its milestone file.
3. Run `python -I -X utf8 tools/check_docs.py` and the test files your change touches
   (`python -X utf8 Tests/run_tests.py <filter>`, from M1.3).
4. **Ask the owner once whether to run the full test suite**: one short question, in Italian. It is their choice every
   time (owner, 2026-12-31, ADR 0006): never run the whole suite (`Tests/run_tests.py` with no filter) without their yes.
   The question holds nothing up: ship without waiting for the answer, and no answer means no.
5. Write the pull request body (what and why, what was **not** verified in the real client, which tests ran and whether
   the full suite did) and ship **without asking anything else**:
   `python -I -X utf8 tools/ship_step.py --title "M<N>: <summary>" --body-file <file> --commit "<message>"`
   (add `--suite` only when they already said yes). It runs the local checks (and the suite with `--suite`), squashes the step into one
   noreply commit, pushes, opens the PR and fast-forwards `main` to the checked commit. If it stops, leave the PR open and
   report why. When a review comes first, add `--no-merge`, and after it `python -I -X utf8 tools/ship_step.py --merge <sha>`.
   **No workflow checks a push or a pull request** (owner, 2026-12-26, ADR 0006): the local checks are the only
   gate, never skip them.
6. **Never** `gh pr merge` and never merge from the GitHub web UI (they would use the owner's personal email).
7. The wiki is published by the `Wiki sync` workflow after the merge: never edit the wiki on GitHub, and **never run
   `tools/kit.py sync-wiki`** (not even with `--help`): it publishes.

Do not decide alone what belongs to the owner (licence, names, scope, deleting their data): ask, or open an issue with
the options, and list it in SPEC-09.

## Sessions

One fresh session per step, started by the coordinating session ([docs/roadmap/README.md](docs/roadmap/README.md#sessions-one-fresh-session-per-step)).
A step session does only its step and reports in Italian: the pull request, the commit on `main`, the number of tests,
and what is not verified in the game.

## Privacy

No personal data in the repository: no real names, emails (only GitHub noreply addresses), or personal paths (use
`<WoW folder>` and similar). `tools/check_docs.py` fails on them. This includes git authorship: this repository's git
identity is the noreply address, and `ship_step.py` authors and commits every step with it. `prompt.txt` holds the
owner's notes and is git-ignored.
