"""Ship a finished step: one commit on origin/main, push, pull request, fast-forward of main (ADR 0006): the ship-step of
azeroth-kit, with this addon's local checks and its two habits on top (M28.2).

The owner authorised this automation: a milestone step (or a fix) reaches main without waiting for a manual review,
but ONLY when the local checks are green. They are the only gate: the check workflows on GitHub were removed on
2026-12-26 (ADR 0006). On any failure the script stops, with the reason printed; an open pull request stays open.

Usage, from the repository root, on the step branch (never on main):
  python -I -X utf8 tools/ship_step.py --title "M2: threat scanner" --body-file pr.md [--commit "message"]
  --suite | --no-suite  run, or do not run, the full test suite (Tests/run_tests.py): the owner's answer (none = no)
  --commit "message"    first commit every pending change (git add -A); the title goes above the message
  --no-merge            stop after the pull request is open
  --no-docs-needed      the docs rule does not apply (a refactor, tests only)
  --dry-run             say what would be done, change nothing

  python -I -X utf8 tools/ship_step.py --merge <sha>
      Moves main to a commit that --no-merge left in its pull request, after the review. Use this one, not
      `kit.py ship-step --merge`, which waits for checks on GitHub that this repository does not have.

What the kit's tool does (AzerothThreatwarden/Libs/AzerothKit/tools/ship_step.py, never edited): it refuses main, changes
that are not committed and any commit of the branch that the noreply identity did not author and commit; merges
origin/main when it moved; makes one commit on top of origin/main; pushes the branch and opens the pull request (or
reuses it). To move main it pushes exactly that commit, a fast-forward, never `gh pr merge` nor a merge button: GitHub
writes the commit of a squash merge itself, with the account's personal address. It then deletes the branch.

What is ours here:
  * the local checks, before anything is pushed: kit.py fetch and check, tools/check_docs.py, check_probe.py,
    check_fonts.py, check_package.py, the full suite with --suite, and the docs rule (kit.py check-pr-docs);
  * no wait for checks on GitHub;
  * --title heads the commit, also when the branch already has just one;
  * without --no-merge, main moves in the same run.
The wiki is published by the "Wiki sync" workflow after the push to main, not by this script.
"""
import argparse
import os
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))   # isolated mode (-I) leaves it out
import kit_bridge  # noqa: E402

CO_AUTHOR = "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"   # when no commit of the step names one
KIT = ["-I", "-X", "utf8", "tools/kit.py"]
# Arguments of Python for each local check. No -I for the probe, the fonts and the tests: lupa and fontTools may live in
# the user's site-packages, which isolated mode ignores (check_docs.py runs isolated and does not see them).
CHECKS = (KIT + ["fetch"],
          KIT + ["check"],
          ["-I", "-X", "utf8", "tools/check_docs.py"],
          ["-X", "utf8", "tools/check_probe.py", "--require"],
          ["-X", "utf8", "tools/check_fonts.py"],
          ["-I", "-X", "utf8", "tools/check_package.py"])
SUITE = ["-X", "utf8", "Tests/run_tests.py"]   # the tests fetch the libraries themselves when they are missing
DOCS_RULE = KIT + ["check-pr-docs"]


def planned(suite, no_docs_needed):
    return list(CHECKS) + ([SUITE] if suite else []) + ([] if no_docs_needed else [DOCS_RULE])


def local_checks(kit_ship, root, no_docs_needed=False, suite=False):
    environment = {name: value for name, value in os.environ.items() if name != "KIT_ADDON_ROOT"}
    for arguments in planned(suite, no_docs_needed):
        print("$ python " + " ".join(arguments), flush=True)
        if subprocess.run([sys.executable, *arguments], cwd=root, env=environment).returncode != 0:
            kit_ship.stop(f"python {' '.join(arguments)} failed: nothing was pushed")
    if not suite:
        print("The full test suite was not run: say it in the pull request.", flush=True)


def suite_wanted(root, options):
    """The owner's choice about the full test suite: the flag, or their answer in a terminal. No answer means no."""
    if options.suite is not None:
        return options.suite
    if sys.stdin is not None and sys.stdin.isatty():
        try:
            return input("Run the full test suite before shipping? [y/N] ").strip().lower() in ("y", "yes", "s", "si")
        except EOFError:   # on Windows an empty input (NUL) says it is a terminal
            print()
    return False


def load():
    """The kit's ship_step, with this repository's checks and choice of the suite."""
    kit_ship = kit_bridge.load("ship_step")
    kit_ship.local_checks = lambda root, no_docs_needed=False, suite=False: local_checks(
        kit_ship, root, no_docs_needed, suite)
    kit_ship.suite_wanted = suite_wanted
    return kit_ship


def head_the_commit(kit_ship, root, options):
    """--title above the message and a co-author under it: the kit writes them only when it makes a commit itself."""
    if options.commit and options.commit.split("\n", 1)[0].strip() != options.title.strip():
        options.commit = options.title + "\n\n" + options.commit
    if options.dry_run or kit_ship.out(root, "branch", "--show-current") in ("", "main"):
        return   # the kit refuses main before it changes anything
    kit_ship.out(root, "fetch", "origin", "main")
    shas = kit_ship.commits(root, "origin/main..HEAD")
    if len(shas) != 1 or kit_ship.out(root, "status", "--porcelain"):
        return
    message = kit_ship.out(root, "log", "-1", "--format=%B", "HEAD")
    wanted = kit_ship.commit_message(message, title=options.title, co_author=options.co_author)
    if wanted != message:   # the title or the co-author is missing
        kit_ship.require_identity(root, shas)
        kit_ship.git(root, "commit", "--amend", "-m", wanted)


def ship(kit_ship, options):
    if options.merge:
        kit_ship.merge(ROOT, options)
        return
    head_the_commit(kit_ship, ROOT, options)
    kit_ship.prepare(ROOT, options)
    if options.dry_run:
        suite = bool(options.suite)
        print("The local checks would be:")
        for arguments in planned(suite, options.no_docs_needed):
            print("  python " + " ".join(arguments))
        print("and main would " + ("stay where it is (--no-merge)." if options.no_merge else "move to the checked commit."))
        return
    sha = kit_ship.out(ROOT, "rev-parse", "HEAD")
    if options.no_merge:
        print("main was not moved (--no-merge). After the review, in this working copy (not with kit.py, which waits for "
              f"checks on GitHub): python -I -X utf8 tools/ship_step.py --merge {sha}")
        return
    print("Moving main to the checked commit.")
    for _ in range(6):   # GitHub needs a moment to show the new head of the pull request
        if any(p["headRefOid"] == sha for p in kit_ship.open_pulls(ROOT)):
            break
        time.sleep(5)
    kit_ship.merge(ROOT, argparse.Namespace(merge=sha, no_checks=True, dry_run=False))
    print("The wiki is published by the 'Wiki sync' workflow.")


def main(argv):
    parser = argparse.ArgumentParser(prog="ship_step", description=__doc__.split("\n")[0])
    parser.add_argument("--title")
    parser.add_argument("--body-file")
    parser.add_argument("--commit")
    choice = parser.add_mutually_exclusive_group()
    choice.add_argument("--suite", dest="suite", action="store_true", default=None)
    choice.add_argument("--no-suite", dest="suite", action="store_false")
    parser.add_argument("--no-merge", action="store_true")
    parser.add_argument("--no-docs-needed", action="store_true")
    parser.add_argument("--co-author", default=os.environ.get("AZTW_CO_AUTHOR", CO_AUTHOR))
    parser.add_argument("--merge", metavar="SHA")
    parser.add_argument("--dry-run", action="store_true")
    options = parser.parse_args(argv)
    if options.merge:
        if options.title or options.body_file or options.commit:
            parser.error("--merge takes the reviewed commit and nothing to commit or to open")
    elif not options.title or not options.body_file:
        parser.error("--title and --body-file are needed (or --merge SHA)")
    options.no_checks = True   # no workflow checks a pull request here (ADR 0006)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace", line_buffering=True)
    if not os.path.isdir(kit_bridge.TOOLS) and subprocess.run([sys.executable, *KIT, "fetch"], cwd=ROOT).returncode:
        return 1
    try:
        kit_ship = load()
    except kit_bridge.Missing as e:
        print(f"Stopped: {e}", file=sys.stderr)
        return 1
    try:
        ship(kit_ship, options)
    except (kit_ship.repo.ToolError, OSError) as e:
        print(f"Stopped: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
