# 0006. Git flow and automated shipping of milestone steps

- Status: Accepted
- Date: 2026-11-25 (same rules as Azeroth Accord, ADR 0012 there)

## Context

The project is developed in milestone steps by automated sessions, one fresh session per step, while the owner is
often away. The owner asked that every finished step is committed, pushed, opened as a pull request and merged
**automatically**, and that the wiki follows every change.

## Decision

1. `main` is always working; nobody commits to it directly (the only exception is the empty repository's first commit).
2. One branch per step from an up-to-date `main`: `step/m<N>-<k>-<name>` for roadmap steps, `fix/…`, `docs/…`,
   `chore/…` for the rest.
3. Messages, pull requests and issues in English.
4. **Authorized automation**: `python -I -X utf8 tools/ship_step.py --title … --body-file …` runs the local checks,
   merges `origin/main` if needed, squashes the step into **one commit authored and committed by the noreply address**,
   pushes, opens the pull request, waits for the required CI checks on that exact commit and, only if they are green,
   **fast-forwards `main` to it** and deletes the branch. On any failure it stops and the pull request stays open.
5. Every pull request says honestly what was **not** verified, especially anything that needs the real client.
6. Never `--force` on `main`, never rewrite published history, never skip hooks.
7. GitHub's own merge (`gh pr merge`, the web button) is never used: it authors the commit with the account's personal
   email.
8. Choices that belong to the owner (licence, names, scope, deleting their data) are not made autonomously: they are
   asked, or listed in [SPEC-09](../specs/SPEC-09-risks-open-questions.md) with a proposed answer that the code applies
   until the owner decides.

## Consequences

- Positive: one readable commit per step on `main`, no manual merge work, CI as the gate.
- Negative: no human review before merge; the checks must be good enough to be trusted.

## Update (2026-12-13): the check workflows are suspended

The owner suspended the checks on GitHub for now, because every code step waited about 20 minutes for them. The
workflows *CI*, *Long tests*, *Docs rule* and *DCO* are **disabled** on GitHub (their files stay); *Wiki sync* and
*Release* publish and stay on.

- `tools/ship_step.py` asks GitHub for the state of *CI* and *Docs rule*. When both are disabled it does not wait; in
  any other case, or when it cannot tell, it waits as in point 4.
- The local checks are then the only gate. The script now also runs the probe check, the font check, the package check and
  the docs rule.
- Not covered meanwhile: a clean Linux machine, and the long scenarios with the frame budgets, unless somebody runs
  `python -X utf8 Tests/run_tests.py --long`.
- To resume: `gh workflow enable` for the four workflows; nothing else changes.

## Update (2026-12-26): the check workflows are removed

The owner decided that the tests no longer run on GitHub at a push or a pull request. The files `ci.yml`, `long-tests.yml` (its
weekly run and its manual start too), `docs-check.yml` and `dco.yml` are deleted; *Release* and *Wiki sync* stay as they were.

- `tools/ship_step.py` no longer asks GitHub about checks and never waits for them: point 4 now reads *runs the local checks, squashes,
  pushes, opens the pull request, fast-forwards `main`*. All the local checks stay, the short suite and the docs rule included.
- **What is lost.** Nobody checks a pull request from outside automatically: the maintainer runs the checks on it by hand before taking it.
  The long tests run only when somebody runs `python -X utf8 Tests/run_tests.py --long`. No clean Linux machine tries the project, except
  for the package checks of a release.
- To go back, take the four files from the history (the commit before this update) and the wait in `ship_step.py` with them.

## Update (2026-12-31): the full test suite is the owner's choice

The suite ran at every shipping, even for a change of a few words, and takes long on the owner's computer. The owner
decided that running it is a choice they make each time.

- A session runs the test files its change touches, then asks the owner once whether to run the whole suite. It ships without waiting:
  no answer means no (the owner's choice, the same day; at first the script stopped until it had an answer).
- `tools/ship_step.py` takes the answer as `--suite` or `--no-suite`. With neither it asks in a terminal, and
  anywhere else it ships without the suite and says so in its last line. It always runs the other local checks.
- The pull request says whether the suite ran.
- **What is lost.** Without the suite, a change can break a part it does not seem to touch and reach `main` unseen, until
  somebody runs the suite.

## Update (2027-01-02): the shipping script stands on the kit's (M28.2)

`tools/ship_step.py` keeps its command and now loads the `ship-step` of `azeroth-kit`, adding this repository's local checks and no wait for
checks on GitHub. The docs rule is the kit's (`tools/kit.py check-pr-docs`).

- New: `--merge <sha>` moves `main` to a commit left in its pull request by `--no-merge`, after a review; `--no-docs-needed`.
- A commit of the branch that the noreply identity did not author and commit stops the script; it is never rewritten without a word.
- The commit keeps the text of `--commit` under the title. A failed local check now leaves that commit on the branch.
- After moving `main` the script deletes the branch; a `main` checked out in another working copy is left as it is.
