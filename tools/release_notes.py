"""Release notes from CHANGELOG.md, and the "Unreleased" to "[x.y.z]" step of a release (docs/RELEASING.md): the
release-notes of azeroth-kit, with the one rule of this addon in front of it (M28.2).

  python -I -X utf8 tools/release_notes.py v1.0.0 [--out notes.md]
      Prints (or writes) the notes of a tag. The release workflow uses it for the body of the GitHub Release.
  python -I -X utf8 tools/release_notes.py --promote 1.0.0 [--date 2026-12-01]
      `## [Unreleased]` becomes `## [1.0.0] - <date>`, with a new empty Unreleased above it. Run it in the release pull
      request, before the tag.

Which section a tag takes, the absolute links and the rewrite of CHANGELOG.md are the kit's
(AzerothThreatwarden/Libs/AzerothKit/tools/release_notes.py, never edited: python -I -X utf8 tools/kit.py fetch). Ours:
--promote is refused (from the version that turns the What's new popup on, M25.4, SPEC-13 §5.4) for a version that has no
entry in the popup's data in every language: tools/check_news.py says what to write.

Also called by tools/check_docs.py: `check(problems)` says when CHANGELOG.md has no Unreleased section.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))   # isolated mode (-I) leaves it out
import kit_bridge  # noqa: E402

CHANGELOG = os.path.join(ROOT, "CHANGELOG.md")


def check(problems):
    if os.path.isfile(CHANGELOG):
        with open(CHANGELOG, encoding="utf-8") as f:
            if not re.search(r"^## \[Unreleased\]", f.read(), re.M):
                problems.append("CHANGELOG.md has no `## [Unreleased]` section")


def version_to_promote(argv):
    """The X.Y.Z given to --promote, or None."""
    for index, argument in enumerate(argv):
        name, sep, value = argument.partition("=")
        if len(name) > 2 and "--promote".startswith(name):   # argparse takes a shortened option too
            if not sep:
                value = argv[index + 1] if index + 1 < len(argv) else ""
            return value if re.fullmatch(r"\d+\.\d+\.\d+", value) else None
    return None


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    version = version_to_promote(argv)
    if version:
        import check_news
        news = check_news.promote_problems(version)
        if news:
            print(f"Not promoted: the news of {version} are not ready (SPEC-13 §5.4):")
            for problem in news:
                print(f"  {problem}")
            return 1
    try:
        notes = kit_bridge.load("release_notes")
        with kit_bridge.imports():   # --promote imports another tool of the kit
            return notes.main(argv)
    except kit_bridge.Missing as e:
        print(e, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
