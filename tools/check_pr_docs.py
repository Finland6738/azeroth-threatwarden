"""Docs rule for pull requests (ADR 0008).

A PR that changes the addon (the AzerothThreatwarden/ folder, or any AzerothThreatwarden_* folder added later) must also
change CHANGELOG.md and at least one documentation file, unless it carries the label `no-docs-needed` (pure refactors,
tests only).

Used by tools/ship_step.py on the files of the squashed commit; the rule is plain Python so that check_docs.py can try it.

Usage:
  python tools/check_pr_docs.py --files changed.txt [--labels labels.txt]
  changed.txt: one changed path per line (forward slashes);
  labels.txt:  one label name per line.
Exit code 0 = rule satisfied (or not applicable), 1 = something to update.
"""
import argparse
import sys

ADDON_DIRS = ("AzerothThreatwarden/",)
ADDON_PREFIX = "AzerothThreatwarden_"
CHANGELOG = "CHANGELOG.md"
DOC_FILES = ("README.md", "ROADMAP.md")
DOC_DIRS = ("docs/",)   # includes docs/specs/, docs/adr/ and docs/wiki/
SKIP_LABEL = "no-docs-needed"


def is_addon_change(path):
    return path.startswith(ADDON_DIRS) or (path.startswith(ADDON_PREFIX) and "/" in path)


def is_doc(path):
    return path in DOC_FILES or path.startswith(DOC_DIRS)


def evaluate(files, labels):
    """Returns (ok, message). `message` explains what to update when ok is False."""
    files = [f.strip().replace("\\", "/") for f in files if f.strip()]
    addon = [f for f in files if is_addon_change(f)]
    if not addon:
        return True, "No change under AzerothThreatwarden/: the docs rule does not apply."
    if SKIP_LABEL in labels:
        return True, f"Label `{SKIP_LABEL}` is set: the docs rule is skipped ({len(addon)} addon files changed)."
    missing = []
    if CHANGELOG not in files:
        missing.append("CHANGELOG.md: add an entry in the \"Unreleased\" section, in the group of your step or fix.")
    if not any(is_doc(f) for f in files):
        missing.append(
            "at least one documentation file, whichever describes what you changed: docs/specs/ (the specification), "
            "docs/adr/ (a decision), docs/wiki/ (the user manual: required for any user-visible change), "
            "README.md (features, commands, status) or ROADMAP.md.")
    if not missing:
        return True, "The PR changes the addon and also updates CHANGELOG.md and the documentation."
    shown = ", ".join(addon[:5]) + (f" and {len(addon) - 5} more" if len(addon) > 5 else "")
    lines = [f"This PR changes the addon ({shown}) but the documentation is not up to date. Please also update:"]
    lines += [f"  - {m}" for m in missing]
    lines += ["",
              "Every step or fix PR updates CHANGELOG, the affected docs and the affected wiki pages in docs/wiki/ "
              "in the same PR (see CONTRIBUTING.md, section 5).",
              f"If this PR is a pure refactor or tests only and nothing needs documenting, run this "
              f"script with --labels and a file that holds `{SKIP_LABEL}`, and say so in the PR."]
    return False, "\n".join(lines)


def read_lines(path):
    if not path:
        return []
    with open(path, encoding="utf-8") as f:
        return [line.strip() for line in f.read().splitlines() if line.strip()]


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--files", required=True, help="file with the changed paths, one per line")
    ap.add_argument("--labels", help="file with the PR labels, one per line")
    args = ap.parse_args(argv)
    ok, message = evaluate(read_lines(args.files), read_lines(args.labels))
    print(message)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
