"""Threatwarden's check of the documents: the check of azeroth-kit, then the rules only this addon has (ADR 0028, M28.2).

The kit's check_docs (AzerothThreatwarden/Libs/AzerothKit/tools/check_docs.py, fetched by tools/kit.py fetch and never
edited) does the links and their #anchors, the ADR index, privacy (email addresses, personal paths, the names of
tools/local.ini, the identity of every commit and tag), LF line endings and UTF-8. Two things it does not know are told to
it here: where the licences of the fonts are, and the one old commit of the history that is not of the noreply identity.

The rules only this addon has:

  1. Every page of docs/wiki/ is listed in docs/wiki/_Sidebar.md. The wiki is in English only (ADR 0028): no Italian page
     <Page>-it.md; no [[Text|Page]] link inside a table row (the | splits the cell); every link to a wiki page and its
     anchor exists; no relative link to a repository file other than an image (the wiki sync publishes images only).
  2. The rule on documents for a pull request (the kit's tools/check_pr_docs.py) behaves as ADR 0008 says with the folders
     of kit.toml (a few fixed cases); every AzerothThreatwarden_* folder is listed there, and the shipped folders hold no
     Markdown, which the rule would take for a document.
  3. The probe (tools/check_probe.py), the addon (tools/check_addon.py, with the kit's check of an addon), the data of the
     What's new popup (tools/check_news.py), the colours (tools/check_colour_vision.py), the fonts (tools/check_fonts.py,
     fontTools), the release package (tools/check_package.py), the release notes and the mockup tools. Each runs only
     once its tool exists.

Usage: python -I -X utf8 tools/check_docs.py      (exit code 0 = all good, 1 = problems, listed one per line)
It needs the fetched kit: python -I -X utf8 tools/kit.py fetch.
"""
import os
import re
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, TOOLS)   # isolated mode (-I) leaves it out
import kit_bridge  # noqa: E402

FONT_LICENCE = re.compile(r"^AzerothThreatwarden/Media/Fonts/[^/]*(?:OFL|LICEN[CS]E)[^/]*\.txt$")
# Made on the site of GitHub on 2026-11-25, not with the noreply identity. It is on main, and main is never rewritten
# (ADR 0006): the check lets this one commit through, and no other.
OLD_COMMIT = "d9f3d913ed28c868822c7fd09111c5d9abd7dab6"
ADDON_PREFIX = "AzerothThreatwarden_"
WIKI_LINK = re.compile(r"\[\[(?:[^\]|]*\|)?([^\]]+)\]\]")


def load_kit_check():
    """The kit's check_docs, told where this addon differs."""
    check = kit_bridge.load("check_docs")
    check.THIRD_PARTY_LICENCE = FONT_LICENCE
    check.OWN_PATTERNS = ()   # it skips tools/check_docs.py, which here holds no pattern
    identity = check.identity_problems

    def identity_problems():
        found = []
        for problem in identity():
            commit = re.match(r"commit ([0-9a-f]+):", problem)
            if not (commit and OLD_COMMIT.startswith(commit.group(1))):
                found.append(problem)
        return found

    check.identity_problems = identity_problems
    return check


def read(path):
    with open(os.path.join(ROOT, path), "rb") as f:
        return f.read()


def check_wiki(problems):
    folder = os.path.join(ROOT, "docs", "wiki")
    if not os.path.isdir(folder):
        problems.append("docs/wiki/ is missing")
        return
    pages = {f[:-3] for f in os.listdir(folder) if f.endswith(".md")}
    if "Home" not in pages:
        problems.append("docs/wiki/Home.md is missing")
    sidebar = read("docs/wiki/_Sidebar.md").decode("utf-8") if "_Sidebar" in pages else ""
    listed = set(WIKI_LINK.findall(sidebar)) | set(re.findall(r"\]\(([A-Za-z0-9-]+)\)", sidebar))
    for page in sorted(pages - {"_Sidebar", "_Footer"}):
        if page not in listed:
            problems.append(f"docs/wiki/{page}.md is not listed in docs/wiki/_Sidebar.md")


WIKI_URL = "https://github.com/Finland6738/azeroth-threatwarden/wiki/"
WIKI_TAG = re.compile(r"\[\[(?:[^\]|]*\|)?([^\]]+)\]\]")
TABLE_WIKI_TAG = re.compile(r"\[\[[^\]]*\|[^\]]*\]\]")
MD_LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)\)")


def anchor(heading):
    """The anchor GitHub gives a heading: lower case, punctuation dropped, spaces to hyphens."""
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", lambda m: m.group(1), heading.strip().lower())
    text = re.sub(r"[`*_]", "", text)
    return re.sub(r"[^\w\- ]", "", text).replace(" ", "-")


def wiki_problems(texts):
    """texts: {page name: Markdown text} of docs/wiki. Returns what would break the published wiki (ADR 0028):
    - an Italian page <Page>-it: the wiki is in English only;
    - a [[Text|Page]] link inside a table row: the | splits the cell and the link shows as text;
    - a relative Markdown link to a page, [Text](Page): it breaks where the page is served at /wiki (the Home, and the
      sidebar shown there); write [[Text|Page]], or the full wiki address inside a table;
    - a relative link to a repository file other than an image: the wiki sync publishes images only;
    - a link (wiki tag, full wiki address or #anchor) to a page or an anchor that does not exist."""
    problems = []
    anchors = {}
    bodies = {}
    for page, text in texts.items():
        body = re.sub(r"```.*?```", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
        anchors[page] = {anchor(m.group(1)) for m in re.finditer(r"^#{1,6}\s+(.+?)\s*#*$", body, re.M)}
        bodies[page] = re.sub(r"`[^`\n]*`", "", body)
    for page in sorted(texts):
        where = f"docs/wiki/{page}.md"
        if page.endswith("-it"):
            problems.append(f"{where}: the wiki is in English only (ADR 0028), remove the Italian page")
        body = bodies[page]
        for number, line in enumerate(body.splitlines(), 1):
            if line.lstrip().startswith("|") and TABLE_WIKI_TAG.search(line):
                problems.append(f"{where}:{number}: [[Text|Page]] inside a table breaks the cell, write"
                                f" [Text]({WIKI_URL}Page)")
        refs = [(m.start(), m.group(1)) for m in WIKI_TAG.finditer(body)]
        for m in MD_LINK.finditer(body):     # a link may run over two lines
            target, number = m.group(1), body.count("\n", 0, m.start()) + 1
            if target.startswith(WIKI_URL):
                refs.append((m.start(), target[len(WIKI_URL):]))
            elif target.startswith("#"):
                refs.append((m.start(), page + target))
            elif re.match(r"^[A-Za-z0-9-]+(#.*)?$", target):
                problems.append(f"{where}:{number}: relative page link ({target}) breaks on the wiki's front page,"
                                " write [[Text|Page]] (or the full wiki address inside a table)")
            elif not re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I):
                problems.append(f"{where}:{number}: relative link {target} does not work on the published wiki,"
                                " use the full GitHub address")
        for start, ref in refs:
            number = body.count("\n", 0, start) + 1
            target, _, part = ref.strip().partition("#")
            target = target.strip() or page
            if target not in texts:
                problems.append(f"{where}:{number}: link to a missing wiki page -> {ref}")
            elif part and part.lower() not in anchors[target]:
                problems.append(f"{where}:{number}: link to a missing anchor -> {ref}")
    return problems


def check_wiki_links(problems):
    folder = os.path.join(ROOT, "docs", "wiki")
    texts = {f[:-3]: read(f"docs/wiki/{f}").decode("utf-8") for f in os.listdir(folder) if f.endswith(".md")}
    problems.extend(wiki_problems(texts))
    # the check's own cases: (pages, expected number of problems)
    url = WIKI_URL
    cases = [
        ({"Home": "[[Settings]] and [[the settings|Settings]]", "Settings": ""}, 0),
        ({"Home": f"| a | [Settings]({url}Settings) |", "Settings": ""}, 0),
        ({"Home": "| a | [[Settings|Settings]] |", "Settings": ""}, 1),
        ({"Home": "| a | [[Settings]] |", "Settings": ""}, 0),
        ({"Home": "[x](Settings)", "Settings": ""}, 1),
        ({"Home": "", "Home-it": ""}, 1),
        ({"Home": "[[Missing]]"}, 1),
        ({"Home": f"[x]({url}Missing)"}, 1),
        ({"Home": f"[x]({url}Settings#the-window)", "Settings": "## The window"}, 0),
        ({"Home": f"[x]({url}Settings#the-door)", "Settings": "## The window"}, 1),
        ({"Home": "[[Card|Settings#combat-view]]", "Settings": "## Combat view"}, 0),
        ({"Home": "## Start here\n[x](#start-here) [y](#nowhere)"}, 1),
        ({"Home": "![logo](../../assets/logo.webp) [x](../adr/0001.md) [y](https://example.com)"}, 1),
        ({"Home": "`| [[a|b]] |`"}, 0),
        ({"Home": "## Why did we lose aggro?\n[[x|Home#why-did-we-lose-aggro]]"}, 0),
    ]
    for texts_, expected in cases:
        got = len(wiki_problems(texts_))
        if got != expected:
            problems.append(f"tools/check_docs.py: wiki check gave {got} problem(s) for {texts_}, expected {expected}")


def check_rules(kit_check, folders, problems):
    """The kit's rule on documents, with this addon's folders, on a few fixed cases."""
    rule = kit_bridge.load("check_pr_docs")
    cases = [
        (["docs/specs/README.md"], [], True),
        (["AzerothThreatwarden/Core/Config.lua"], [], False),
        (["AzerothThreatwarden/Core/Config.lua", "CHANGELOG.md"], [], False),
        (["AzerothThreatwarden/Core/Config.lua", "CHANGELOG.md", "docs/wiki/Home.md"], [], True),
        (["AzerothThreatwarden/Core/Config.lua"], ["no-docs-needed"], True),
        (["AzerothThreatwarden_Reports/Module.lua"], [], False),
    ]
    for files, labels, expected in cases:
        ok, _ = rule.evaluate(files, labels, folders)
        if ok != expected:
            problems.append(f"the rule on documents (check_pr_docs): {files} {labels} gave {ok}, expected {expected}")


def check_shipped_folders(files, folders, problems):
    """What the rule on documents needs, see rule 2 above. `files` are paths from the root, with /."""
    folders = [f.rstrip("/") for f in folders]
    for top in sorted({f.split("/")[0] for f in files if "/" in f}):
        if top.startswith(ADDON_PREFIX) and top not in folders:
            problems.append(f"kit.toml: `folders` does not list {top}, so the rule on documents and the package check "
                            "would not see it")
    for path in files:
        if path.lower().endswith(".md") and any(path.startswith(f + "/") for f in folders):
            problems.append(f"{path}: no Markdown in a shipped folder, the rule on documents would take it for a document")


def check_optional(module, problems):
    """Runs tools/<module>.py's check() once that tool exists (from M1.2 on)."""
    if not os.path.isfile(os.path.join(ROOT, "tools", module + ".py")):
        return
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    __import__(module).check(problems)


def main():
    try:
        kit_check = load_kit_check()
    except kit_bridge.Missing as e:
        print(f"check_docs: {e}")
        return 1
    try:
        status = kit_check.main()
    except kit_check.repo.ToolError as e:
        print(f"check_docs: {e}")
        return 1
    import kit

    problems = []
    check_wiki(problems)
    check_wiki_links(problems)
    try:
        folders = kit.read_settings(ROOT).folders
    except kit.KitError as e:
        problems.append(str(e))
    else:
        check_rules(kit_check, folders, problems)
        check_shipped_folders(kit_check.tracked_files(), folders, problems)
    check_optional("check_probe", problems)
    check_optional("check_addon", problems)
    check_optional("check_news", problems)
    check_optional("check_colour_vision", problems)
    check_optional("check_fonts", problems)
    check_optional("check_package", problems)
    check_optional("release_notes", problems)
    check_optional("make_mockups", problems)
    check_optional("make_curseforge", problems)
    check_optional("make_animation", problems)
    for p in problems:
        print(p)
    print(f"Threatwarden's rules: {len(problems)} problem(s).")
    return 1 if status or problems else 0


if __name__ == "__main__":
    sys.exit(main())
