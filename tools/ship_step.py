"""Ship a finished step: one squashed commit, push, pull request, fast-forward main (ADR 0006).

The owner authorised this automation: a milestone step (or a fix) reaches main without waiting for a manual review,
but ONLY when the local checks are green. They are the only gate: the check workflows on GitHub were removed on
2026-12-26 (ADR 0006). On any failure the script stops, with the reason printed; an open pull request stays open.

The full test suite is the owner's choice, made for each shipping (2026-12-31, ADR 0006). The question holds nothing up:
with neither --suite nor --no-suite the script asks in a terminal, and anywhere else it ships without the suite and says
so in its last line. A session asks the owner once and passes --suite only when they said yes.

Why a fast-forward and not GitHub's squash merge: GitHub writes the squash commit itself and authors it with the
account's primary email, which is personal, and it refuses the noreply address as --author-email ("Invalid email
address"). So the script squashes the step locally into ONE commit authored and committed by the noreply identity,
opens the pull request with exactly that commit, and then pushes the same commit to main as a fast-forward.
GitHub marks the pull request as merged because its head commit is now on main.

Usage, from the repository root, on the step branch (never on main):
  python -I -X utf8 tools/ship_step.py --title "M2: threat scanner" --body-file pr.md [--commit "message"]
  --suite | --no-suite  run, or do not run, the full test suite (Tests/run_tests.py): the owner's answer (none = no)
  --commit "message"   commit every pending change first (git add -A) with this message
  --no-merge           stop after the pull request is open
  --dry-run            print what would happen, change nothing

Steps:
  1. refuses to run on main or with a dirty tree (unless --commit);
  2. runs the local checks: tools/check_docs.py, check_probe.py, check_fonts.py, check_package.py and kit.py check (the
     kit is the one of its tag, ADR 0044; kit.py fetch first, for a working copy without it), and with --suite Tests/run_tests.py;
  3. merges origin/main into the branch if main moved (a conflict stops the script);
  4. squashes the branch into one commit on top of origin/main, message = --title, noreply author and committer,
     and applies the docs rule (tools/check_pr_docs.py) to the files it changes;
  5. pushes the branch (--force-with-lease: the squash rewrites it) and opens the pull request (or reuses it);
  6. fast-forwards main to the checked commit (git push origin <sha>:main), stopping if main moved meanwhile,
     deletes the branch, updates the local main and stops if the new main commit is not fully noreply.
The wiki is published by the "Wiki sync" workflow after the push to main, not by this script.
"""
import argparse
import os
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CO_AUTHOR = os.environ.get("AZTW_CO_AUTHOR", "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>")
# Personal addresses never go in the history (CLAUDE.md, Privacy): the step commit is authored and committed by the
# noreply identity, whatever the local git configuration says.
NAME = "Finland6738"
EMAIL = "200480737+Finland6738@users.noreply.github.com"
IDENTITY = ["-c", f"user.name={NAME}", "-c", f"user.email={EMAIL}"]


def run(cmd, check=True, capture=True, dry=False):
    print("$ " + " ".join(cmd))
    if dry:
        return subprocess.CompletedProcess(cmd, 0, "", "")
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=capture, text=True)
    if check and proc.returncode != 0:
        sys.exit(f"Stopped: {' '.join(cmd)} failed\n{proc.stderr or proc.stdout}")
    return proc


def out(cmd):
    return subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True).stdout.strip()


def local_checks(dry, suite):
    run([sys.executable, "-I", "-X", "utf8", "tools/check_docs.py"], capture=False, dry=dry)
    # No -I for the probe check and the tests: lupa may live in the user's site-packages, which isolated mode ignores.
    run([sys.executable, "-X", "utf8", "tools/check_probe.py", "--require"], capture=False, dry=dry)
    # check_docs.py runs isolated and does not see a fontTools in the user site: so they are checked on their own.
    run([sys.executable, "-X", "utf8", "tools/check_fonts.py"], capture=False, dry=dry)
    run([sys.executable, "-I", "-X", "utf8", "tools/check_package.py"], capture=False, dry=dry)
    run([sys.executable, "-I", "-X", "utf8", "tools/kit.py", "fetch"], capture=False, dry=dry)
    run([sys.executable, "-I", "-X", "utf8", "tools/kit.py", "check"], capture=False, dry=dry)
    tests = os.path.join(ROOT, "Tests", "run_tests.py")
    if not suite:
        print("The full test suite is not run.")
    elif os.path.isfile(tests):
        # The tests fetch the libraries themselves when they are missing.
        run([sys.executable, "-X", "utf8", tests], capture=False, dry=dry)


def choose_suite(choice):
    """The owner's choice about the full test suite: the flag, or their answer in a terminal. No answer means no."""
    if choice is not None:
        return choice
    if sys.stdin is not None and sys.stdin.isatty():
        try:
            return input("Run the full test suite before shipping? [y/N] ").strip().lower() in ("y", "yes", "s", "si")
        except EOFError:   # on Windows an empty input (NUL) says it is a terminal
            print()
    return False


def squash(title, dry):
    """Leaves the branch as origin/main plus exactly one noreply commit with the same tree."""
    if not dry and out(["git", "rev-list", "--count", "origin/main..HEAD"]) in ("", "0"):
        sys.exit("Stopped: the branch has no change compared with origin/main.")
    run(["git", "reset", "--soft", "origin/main"], dry=dry)
    run(["git", *IDENTITY, "commit", "--author", f"{NAME} <{EMAIL}>", "-m", title + "\n\n" + CO_AUTHOR], dry=dry)


def docs_rule(dry):
    """The docs rule of the pull request, on the files of the squashed commit."""
    if dry:
        print("(dry run) would apply the docs rule")
        return
    with tempfile.TemporaryDirectory() as folder:
        changed = os.path.join(folder, "changed.txt")
        with open(changed, "w", encoding="utf-8") as f:
            f.write(out(["git", "-c", "core.quotepath=off", "diff", "--name-only", "origin/main..HEAD"]) + "\n")
        run([sys.executable, "-I", "-X", "utf8", "tools/check_pr_docs.py", "--files", changed])


def open_pr(branch, title, body_file, dry):
    existing = out(["gh", "pr", "view", branch, "--json", "number,state", "--jq", "select(.state==\"OPEN\") | .number"])
    if existing:
        print(f"Reusing the open pull request #{existing}.")
        return existing
    if dry:
        print("(dry run) would open a pull request")
        return "0"
    run(["gh", "pr", "create", "--base", "main", "--head", branch, "--title", title, "--body-file", body_file])
    return out(["gh", "pr", "view", branch, "--json", "number", "--jq", ".number"])


def fast_forward_main(branch, number, sha):
    run(["git", "fetch", "origin", "main"])
    if out(["git", "rev-parse", f"{sha}^"]) != out(["git", "rev-parse", "origin/main"]):
        sys.exit(f"Stopped: main moved meanwhile. Run the script again on {branch}: it merges main, "
                 f"checks and squashes again. Pull request #{number} stays open.")
    run(["git", "push", "origin", f"{sha}:refs/heads/main"])
    for _ in range(6):   # GitHub needs a moment to notice that the head commit is on main
        if out(["gh", "pr", "view", number, "--json", "state", "--jq", ".state"]) == "MERGED":
            break
        time.sleep(5)
    run(["git", "push", "origin", "--delete", branch], check=False)
    run(["git", "switch", "main"], check=False)
    run(["git", "pull", "--ff-only", "origin", "main"], check=False)
    run(["git", "branch", "-D", branch], check=False)
    emails = out(["git", "log", "-1", "--format=%ae %ce", "origin/main"]).split()
    if not emails or not all(e.endswith("@users.noreply.github.com") for e in emails):
        sys.exit(f"Stopped: the main commit of pull request #{number} is not authored and committed by a noreply "
                 "address. Tell the owner; do not ship anything else until it is fixed.")


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--title", required=True)
    ap.add_argument("--body-file", required=True)
    ap.add_argument("--commit")
    choice = ap.add_mutually_exclusive_group()
    choice.add_argument("--suite", dest="suite", action="store_true", default=None)
    choice.add_argument("--no-suite", dest="suite", action="store_false")
    ap.add_argument("--no-merge", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    dry = a.dry_run

    branch = out(["git", "branch", "--show-current"])
    if branch in ("", "main"):
        sys.exit("Stopped: run this on a step branch (step/m1-..., fix/..., docs/...), never on main.")
    if not os.path.isfile(os.path.join(ROOT, a.body_file)) and not os.path.isfile(a.body_file):
        sys.exit(f"Stopped: {a.body_file} not found.")

    dirty = out(["git", "status", "--porcelain"])
    if dirty and not a.commit:
        sys.exit("Stopped: there are uncommitted changes. Commit them or pass --commit \"message\".")
    suite = choose_suite(a.suite)
    if dirty:
        local_checks(dry, suite)
        run(["git", "add", "-A"], dry=dry)
        run(["git", *IDENTITY, "commit", "-m", a.commit + "\n\n" + CO_AUTHOR], dry=dry)
    else:
        local_checks(dry, suite)

    run(["git", "fetch", "origin", "main"], dry=dry)
    if out(["git", "rev-list", "--count", "HEAD..origin/main"]) not in ("", "0"):
        merge = run(["git", *IDENTITY, "merge", "--no-edit", "origin/main"], check=False, dry=dry)
        if merge.returncode != 0:
            run(["git", "merge", "--abort"], check=False, dry=dry)
            sys.exit("Stopped: merging origin/main gives conflicts. Resolve them by hand, run the checks, ship again.")
        local_checks(dry, suite)
    squash(a.title, dry)
    docs_rule(dry)

    run(["git", "push", "--force-with-lease", "-u", "origin", branch], dry=dry)
    number = open_pr(branch, a.title, a.body_file, dry)
    if dry:
        print("(dry run) would fast-forward main")
        return 0
    sha = out(["git", "rev-parse", "HEAD"])
    print("The local checks passed.")
    if a.no_merge:
        print(f"Pull request #{number} left open (--no-merge).")
        return 0
    fast_forward_main(branch, number, sha)
    print(f"Shipped pull request #{number}: main is now {sha[:7]}. The wiki is published by the 'Wiki sync' workflow.")
    if not suite:
        print("The full test suite did not run: it is the owner's choice. Ask them once whether they want it (ADR 0006).")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
