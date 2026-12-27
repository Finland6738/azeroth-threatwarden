"""The data of the What's new popup (SPEC-13 §5, M25.4, ADR 0036): which versions it tells, in which words, in every language.

Reads AzerothThreatwarden_News/Data/Releases.lua (News.RELEASES: the structure), the 25 files of its Locales/ (the texts) and
its TOC (## X-News-Latest), and refuses (SPEC-13 §5.4):

  * the newest version of CHANGELOG.md that was released has an entry, from the version that turns the popup on (FIRST) on; every
    version of the data is in the changelog, but one newer than all of them (the release that is being prepared);
  * at most three versions, the newest first, none twice; from zero to four pieces each, with a different id each;
  * every text in **all** the languages of the core (the files of AzerothThreatwarden/Locales/), no key more, none empty, each
    language with its review mark (LANGUAGE_REVIEW: "source" for English only; "machine" for a text written by an AI);
  * the lengths of SPEC-13 §5.2 (in characters, a wide one counting two) and no `|`, `%`, line break, curly brace or word of
    the developers (a step number, a file, an API) in a text;
  * a detail (`steps` 2 or 3) has its *what it is* and its steps, a piece without has none; the icon is in the icon sheet; `open`
    is `features` or `settings:<card>` of SPEC-13 §5.5 and a card the Settings window has, and only a detail has it;
  * `## X-News-Latest` of the TOC is the newest version that has pieces (none when no version has);
  * the TOC lists Data\\Releases.lua before Data\\Offer.lua, which reads it, and every file of Locales/.

The fonts (every character has one, the text fits the window) are tools/check_fonts.py's. `promote_problems(version)` is what
tools/release_notes.py --promote asks before it renames *Unreleased*: the data rules, and an entry for that version.

Usage: python -I -X utf8 tools/check_news.py      (also called by tools/check_docs.py, with a self-test on made-up mistakes)
"""
import copy
import os
import re
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import check_addon  # noqa: E402  (the one parser of the TOC and of a line of a locale file)

FOLDER = check_addon.ON_DEMAND
FIRST = "0.24.0"            # the version that turns the popup on: from it on, a released version must have its entry
MAX_RELEASES, MAX_ITEMS = 3, 4
BASE = "enUS"
# SPEC-13 §5.2: (English, other languages), in characters; a character that takes the room of two counts two
LIMITS = {"T": (34, 48), "L": (60, 90), "W": (140, 210), "S": (64, 96)}
LIMIT_NAMES = {"T": "title", "L": "line", "W": "what it is", "S": "step"}
# SPEC-13 §4.3, §5.1: the words of the window
WINDOW_KEYS = ("NEWS_TITLE", "NEWS_SUMMARY", "NEWS_SKIPPED", "NEWS_OTHERS", "NEWS_OPEN", "NEWS_TIP_CLOSE", "NEWS_TIP_BACK",
               "NEWS_TIP_NEXT", "NEWS_TIP_DONE")
# SPEC-13 §5.5: the cards that the Settings view keeps by name
CARDS = ("profile", "combat", "monitor", "focus", "heatmap", "plates", "vigil", "alerts", "signals", "announce", "advice",
         "recording")
FORBIDDEN_CHARS = ("|", "%", "\n", "{", "}")
# what only a developer says (SPEC-13 §5.3): a step or question number, a specification, a file, a game API
DEV_WORDS = re.compile(r"\bM\d+(?:\.\d+)?\b|\bQ\d+\b|\b(?:SPEC|ADR|FT|WN|LOC|DAT|ARC)-\d+|\.lua\b|\.toc\b|\bC_[A-Z]\w+|\bns\.\w+")
VERSION = re.compile(r"\d+\.\d+\.\d+")
HEADING = re.compile(r"^## \[(\d+\.\d+\.\d+)\]", re.M)
ITEM = re.compile(r'^\s*\{ id = "([A-Z][A-Z0-9]*)", icon = "([\w-]+)"(?:, steps = (\d))?(?:, open = "([\w:]+)")? \},?\s*$')
RELEASE_OPEN = re.compile(r'^\s*\{ version = "([\d.]+)", items = \{\s*(\},?)?\s*\} ?\},?\s*$|^\s*\{ version = "([\d.]+)", items = \{\s*$')
REGISTER = re.compile(r'^News\.Register\(\s*"(\w+)"\s*,\s*\{(.*?)^\}\s*,\s*function\(\) return \{[ \t]*\n(.*?)^\} end\)', re.M | re.S)
LOCALE_LINE = check_addon.LOCALE_LINE


def key_of(version, item_id, suffix):
    return f"N{version.replace('.', '_')}_{item_id}_{suffix}"


def number(version):
    return tuple(int(x) for x in version.split("."))


def width(text):
    """The length of a text for SPEC-13 §5.2: a wide character (Chinese, Japanese, Korean) counts two."""
    return sum(2 if unicodedata.east_asian_width(c) in ("W", "F") else 1 for c in text)


# --- reading the files ----------------------------------------------------------------------------------------------------

def read_releases(text, problems):
    """[{version, items: [{id, icon, steps, open}]}] of Data/Releases.lua, in the order written."""
    code = "\n".join(line.split("--", 1)[0] for line in text.splitlines())
    lines = [line for line in code.splitlines() if line.strip()]
    releases, state = [], "top"
    for line in lines:
        if state == "top":
            if re.fullmatch(r"\s*News\.RELEASES = \{\s*", line):
                state = "list"
            continue
        if state == "list":
            if re.fullmatch(r"\s*\}\s*", line):
                state = "done"
                continue
            m = re.fullmatch(r'\s*\{ version = "([\d.]+)", items = \{\s*\} \},?\s*', line)
            if m:
                releases.append({"version": m.group(1), "items": []})
                continue
            m = re.fullmatch(r'\s*\{ version = "([\d.]+)", items = \{\s*', line)
            if m:
                releases.append({"version": m.group(1), "items": []})
                state = "items"
                continue
        elif state == "items":
            if re.fullmatch(r"\s*\} \},?\s*", line):
                state = "list"
                continue
            m = ITEM.match(line)
            if m:
                releases[-1]["items"].append({"id": m.group(1), "icon": m.group(2), "steps": int(m.group(3) or 0),
                                              "open": m.group(4)})
                continue
        elif state == "done":
            problems.append(f"Data/Releases.lua: something after the table: {line.strip()[:60]}")
            continue
        problems.append(f"Data/Releases.lua: a line that is not a version or a piece: {line.strip()[:70]}")
    if state != "done":
        problems.append("Data/Releases.lua: News.RELEASES could not be read to its end")
    return releases


def read_locale(path, problems):
    """(code, {mark: text}, {key: text}) of a file of the folder's Locales/, or None."""
    name = os.path.basename(path)
    with open(path, encoding="utf-8") as f:
        text = f.read()
    m = REGISTER.search(text)
    if not m:
        problems.append(f"Locales/{name}: no News.Register(\"{name[:-4]}\", {{ marks }}, function() return {{ ... }} end)")
        return None
    code = m.group(1)
    if code != name[:-4]:
        problems.append(f"Locales/{name}: registers {code!r}, the file name says {name[:-4]!r}")
    marks, strings = {}, {}
    for block, into in ((m.group(2), marks), (m.group(3), strings)):
        for line in block.splitlines():
            if not line.strip() or line.strip().startswith("--"):
                continue
            entry = LOCALE_LINE.match(line)
            if not entry:
                problems.append(f"Locales/{name}: a line that is not one KEY = \"text\": {line.strip()[:60]}")
            elif entry.group(1) in into or (into is strings and entry.group(1) in marks):
                problems.append(f"Locales/{name}: {entry.group(1)} is defined twice")
            else:
                into[entry.group(1)] = check_addon.unescape(entry.group(2))
    return code, marks, strings


class Data:
    """What the checks read: made from the repository, or a copy of it with one mistake put in."""

    def __init__(self):
        self.releases = []
        self.files = {}              # code -> { "marks": {...}, "strings": {...} }
        self.languages = []          # the codes of the core's Locales/
        self.icons = set()
        self.cards = set()           # the cards of UI/Settings.lua
        self.changelog = []          # the released versions of CHANGELOG.md, newest first
        self.latest = None           # ## X-News-Latest of the TOC
        self.toc = []                # the files of the TOC, in order
        self.read_problems = []


def load(root=ROOT):
    data = Data()
    folder = os.path.join(root, FOLDER)
    read = check_addon._read
    releases = os.path.join(folder, "Data", "Releases.lua")
    if os.path.isfile(releases):
        data.releases = read_releases(read(releases), data.read_problems)
    else:
        data.read_problems.append(f"{FOLDER}/Data/Releases.lua is missing")
    locales = os.path.join(folder, "Locales")
    for name in sorted(os.listdir(locales)) if os.path.isdir(locales) else []:
        if name.endswith(".lua"):
            found = read_locale(os.path.join(locales, name), data.read_problems)
            if found:
                data.files[found[0]] = {"marks": found[1], "strings": found[2]}
    core = os.path.join(root, check_addon.NAME, "Locales")
    data.languages = sorted(n[:-4] for n in os.listdir(core) if n.endswith(".lua")) if os.path.isdir(core) else []
    assets = os.path.join(root, check_addon.NAME, "UI", "Assets.lua")
    if os.path.isfile(assets):
        body = re.search(r"Assets\.icons = \{(.*?)\}", read(assets), re.S)
        data.icons = set(re.findall(r'"([\w-]+)"', body.group(1))) if body else set()
    settings = os.path.join(root, check_addon.NAME, "UI", "Settings.lua")
    if os.path.isfile(settings):
        data.cards = set(re.findall(r"page\.cards\[#page\.cards \+ 1\] = f\.(\w+)Card\b", read(settings)))
    changelog = os.path.join(root, "CHANGELOG.md")
    if os.path.isfile(changelog):
        data.changelog = HEADING.findall(read(changelog))
    toc = os.path.join(folder, FOLDER + ".toc")
    if os.path.isfile(toc):
        meta, files = check_addon.read_toc(read(toc))
        data.latest = meta.get("X-News-Latest")
        data.toc = [f.replace("\\", "/") for f in files]
    else:
        data.read_problems.append(f"{FOLDER}/{FOLDER}.toc is missing")
    return data


# --- the rules ------------------------------------------------------------------------------------------------------------

def expected_keys(releases):
    """{key: kind} of every text the structure asks for: kind is the letter of LIMITS, "-" for the words of the window."""
    keys = {key: "-" for key in WINDOW_KEYS}
    for release in releases:
        for item in release["items"]:
            keys[key_of(release["version"], item["id"], "T")] = "T"
            keys[key_of(release["version"], item["id"], "L")] = "L"
            if item["steps"]:
                keys[key_of(release["version"], item["id"], "W")] = "W"
                for n in range(1, item["steps"] + 1):
                    keys[key_of(release["version"], item["id"], str(n))] = "S"
    return keys


def structure_problems(data):
    problems = []
    releases = data.releases
    if len(releases) > MAX_RELEASES:
        problems.append(f"Data/Releases.lua: {len(releases)} versions, at most {MAX_RELEASES} are kept (the oldest goes)")
    seen = set()
    for i, release in enumerate(releases):
        v = release["version"]
        if not VERSION.fullmatch(v):
            problems.append(f"Data/Releases.lua: {v!r} is not a version (MAJOR.MINOR.PATCH, without the v)")
            continue
        if v in seen:
            problems.append(f"Data/Releases.lua: version {v} is there twice")
        seen.add(v)
        if i and VERSION.fullmatch(releases[i - 1]["version"]) and number(releases[i - 1]["version"]) <= number(v):
            problems.append(f"Data/Releases.lua: {v} must come after a newer version: the newest goes first")
        if len(release["items"]) > MAX_ITEMS:
            problems.append(f"Data/Releases.lua: version {v} has {len(release['items'])} pieces, at most {MAX_ITEMS}")
        ids = set()
        for item in release["items"]:
            where = f"Data/Releases.lua: {v} {item['id']}"
            if item["id"] in ids:
                problems.append(f"{where}: the id is there twice")
            ids.add(item["id"])
            if item["icon"] not in data.icons:
                problems.append(f"{where}: the icon {item['icon']!r} is not in the icon sheet (UI/Assets.lua)")
            if item["steps"] not in (0, 2, 3):
                problems.append(f"{where}: steps = {item['steps']}: a detail has two or three steps")
            open_ = item["open"]
            if open_ is not None:
                if not item["steps"]:
                    problems.append(f"{where}: open = {open_!r} but no detail: only a detail has a button")
                if open_ != "features":
                    card = open_.split(":", 1)[1] if open_.startswith("settings:") else None
                    if card not in CARDS:
                        problems.append(f"{where}: open = {open_!r} is not features or settings:<card> "
                                        f"(SPEC-13 §5.5: {', '.join(CARDS)})")
                    elif data.cards and card not in data.cards:
                        problems.append(f"{where}: the Settings window has no card {card!r} (UI/Settings.lua)")
    return problems


def text_problems(code, strings, kinds):
    problems = []
    for key, text in sorted(strings.items()):
        kind = kinds.get(key)
        if kind is None:
            continue
        where = f"Locales/{code}.lua: {key}"
        if not text.strip():
            problems.append(f"{where} is empty")
            continue
        for char in FORBIDDEN_CHARS:
            if char in text:
                problems.append(f"{where} has {'a line break' if char == chr(10) else repr(char)}: not allowed in a news text")
        if DEV_WORDS.search(text):
            problems.append(f"{where} holds {DEV_WORDS.search(text).group(0)!r}: say it for a player, not a developer (SPEC-13 §5.3)")
        if kind in LIMITS:
            limit = LIMITS[kind][0 if code == BASE else 1]
            if width(text) > limit:
                problems.append(f"{where} is {width(text)} characters, the {LIMIT_NAMES[kind]} holds {limit} in "
                                f"{'English' if code == BASE else 'a translation'} (SPEC-13 §5.2)")
    return problems


def language_problems(data):
    problems = []
    kinds = expected_keys(data.releases)
    for code in data.languages:
        if code not in data.files:
            problems.append(f"Locales/{code}.lua is missing: every text goes out in all {len(data.languages)} languages (SPEC-13 §0)")
    for code in sorted(data.files.keys() - set(data.languages)):
        problems.append(f"Locales/{code}.lua: the core has no language {code}")
    for code, file in sorted(data.files.items()):
        strings, marks = file["strings"], file["marks"]
        review = marks.get("LANGUAGE_REVIEW")
        if review not in check_addon.REVIEWS:
            problems.append(f"Locales/{code}.lua: LANGUAGE_REVIEW is {review!r}, expected one of {', '.join(check_addon.REVIEWS)}")
        elif (review == "source") != (code == BASE):
            problems.append(f"Locales/{code}.lua: LANGUAGE_REVIEW \"source\" belongs to {BASE} only")
        for key in sorted(marks.keys() - {"LANGUAGE_REVIEW"}):
            problems.append(f"Locales/{code}.lua: {key} is not a mark of a news file (only LANGUAGE_REVIEW)")
        for key in sorted(kinds.keys() - strings.keys()):
            problems.append(f"Locales/{code}.lua: {key} is missing: a news text goes out in every language")
        for key in sorted(strings.keys() - kinds.keys()):
            problems.append(f"Locales/{code}.lua: {key} is not a key of Data/Releases.lua or of the window (left over?)")
        problems.extend(text_problems(code, strings, kinds))
    return problems


def newest_with_items(releases):
    found = [r["version"] for r in releases if r["items"] and VERSION.fullmatch(r["version"])]
    return max(found, key=number) if found else None


def changelog_problems(data):
    problems = []
    versions = {r["version"] for r in data.releases}
    if not data.changelog:
        return problems
    released = max(data.changelog, key=number)
    if number(released) >= number(FIRST) and released not in versions:
        problems.append(f"CHANGELOG.md: {released} was released and Data/Releases.lua has no entry for it: add one in all "
                        "languages (a version with nothing to tell the player is an entry with no pieces)")
    newer = [v for v in versions if VERSION.fullmatch(v) and number(v) > number(released)]
    for v in sorted(versions - set(data.changelog), key=number):
        if v in newer and len(newer) == 1:
            continue   # the release that is being prepared
        problems.append(f"Data/Releases.lua: version {v} is not in CHANGELOG.md" +
                        (" (only the release being prepared may be newer than the changelog)" if v in newer else ""))
    return problems


def toc_problems(data):
    problems = []
    expect = newest_with_items(data.releases) or "none"
    if data.latest != expect:
        problems.append(f"{FOLDER} TOC: ## X-News-Latest is {data.latest!r}, the newest version with pieces is {expect!r}")
    listed = data.toc
    for rel in ("Data/Releases.lua", "Data/Offer.lua", "Data/Texts.lua"):
        if rel not in listed:
            problems.append(f"{FOLDER} TOC does not list {rel}")
    if "Data/Releases.lua" in listed and "Data/Offer.lua" in listed and listed.index("Data/Releases.lua") > listed.index("Data/Offer.lua"):
        problems.append(f"{FOLDER} TOC: Data\\Releases.lua must come before Data\\Offer.lua, which reads it")
    for code in data.files:
        rel = f"Locales/{code}.lua"
        if rel not in listed:
            problems.append(f"{FOLDER} TOC does not list {rel}")
        elif "Data/Texts.lua" in listed and listed.index(rel) < listed.index("Data/Texts.lua"):
            problems.append(f"{FOLDER} TOC: {rel} must come after Data\\Texts.lua, which it registers with")
    return problems


def problems_of(data, changelog=True):
    return (list(data.read_problems) + structure_problems(data) + language_problems(data) + toc_problems(data)
            + (changelog_problems(data) if changelog else []))


def promote_problems(version, root=ROOT):
    """What stops `release_notes.py --promote`: the data rules, and no entry for the version being released."""
    data = load(root)
    problems = problems_of(data, changelog=False)
    if number(version) >= number(FIRST) and version not in {r["version"] for r in data.releases}:
        problems.append(f"{FOLDER}/Data/Releases.lua has no entry for {version}: write its pieces (or an entry with no pieces when "
                        "there is nothing to tell the player) in the 25 files of Locales/, keep the three newest versions and set "
                        "## X-News-Latest (docs/RELEASING.md, \"The news\")")
    return problems


# --- the self-test --------------------------------------------------------------------------------------------------------

def _mutations():
    """(label, a function that puts one mistake into a copy of the real data, the words the problem must have)."""
    def release(version, *ids):
        return {"version": version, "items": [{"id": i, "icon": "bell", "steps": 0, "open": None} for i in ids]}

    def told(d):
        return next(r for r in d.releases if r["items"])   # the newest version may have no pieces

    def first_item(d):
        return told(d)["items"][0]

    def detail(d):
        return next(i for r in d.releases for i in r["items"] if i["steps"])

    def detail_key(d, suffix):
        # the key of the first piece with a detail, in whichever kept version has one
        r, i = next((r, i) for r in d.releases for i in r["items"] if i["steps"])
        return key_of(r["version"], i["id"], suffix)

    def plain(d):
        return next(i for r in d.releases for i in r["items"] if not i["steps"])

    def to_card(d, card):
        detail(d)["open"] = "settings:" + card
        d.cards.discard(card)

    def en(d):
        return d.files[BASE]["strings"]

    def other(d):
        return d.files["deDE"]["strings"]

    def set_text(d, code, key, text):
        d.files[code]["strings"][key] = text

    def drop(d, code, key):
        del d.files[code]["strings"][key]

    def key(d, suffix):
        return key_of(told(d)["version"], first_item(d)["id"], suffix)

    def put(d, *changes):
        for fn in changes:
            fn(d)

    def append_release(d, rel):
        d.releases.append(rel)

    def swap(d):
        d.releases[0], d.releases[1] = d.releases[1], d.releases[0]

    def drop_language(d):
        del d.files["koKR"]

    return [
        ("the version released last has no entry", lambda d: d.changelog.insert(0, "99.0.0"), "has no entry for it"),
        ("a version of the data that the changelog lacks", lambda d: d.changelog.remove(d.releases[-1]["version"]),
         "is not in CHANGELOG.md"),
        ("two versions newer than the changelog", lambda d: d.changelog.__setitem__(slice(None), ["0.23.0"]), "is not in CHANGELOG.md"),
        ("four versions", lambda d: append_release(d, release("0.22.0", "A")), "at most 3 are kept"),
        ("the same version twice", lambda d: d.releases.__setitem__(1, release(d.releases[0]["version"], "A")), "is there twice"),
        ("the newest not first", swap, "the newest goes first"),
        ("five pieces", lambda d: told(d).__setitem__("items", release("0.1.0", "A", "B", "C", "D", "E")["items"]), "at most 4"),
        ("the same id twice", lambda d: told(d)["items"].append(dict(first_item(d))), "the id is there twice"),
        ("an icon that is not in the sheet", lambda d: first_item(d).__setitem__("icon", "dragon-egg"), "not in the icon sheet"),
        ("a detail of one step", lambda d: first_item(d).__setitem__("steps", 1), "two or three steps"),
        ("a button without a detail", lambda d: plain(d).__setitem__("open", "features"), "only a detail has a button"),
        ("a destination that does not exist", lambda d: first_item(d).__setitem__("open", "settings:everything"), "is not features or settings"),
        ("a card the Settings window lacks", lambda d: to_card(d, "announce"), "has no card 'announce'"),
        ("a language without its file", drop_language, "Locales/koKR.lua is missing"),
        ("a language the core does not have", lambda d: d.files.__setitem__("xxXX", dict(d.files["deDE"])), "the core has no language xxXX"),
        ("a text missing in a language", lambda d: drop(d, "deDE", key(d, "T")), "is missing"),
        ("a key more", lambda d: set_text(d, "deDE", "N0_1_0_GONE_T", "x"), "left over"),
        ("an empty text", lambda d: set_text(d, "deDE", key(d, "L"), "  "), "is empty"),
        ("a title too long in English", lambda d: set_text(d, BASE, key(d, "T"), "x" * 35), "title holds 34 in English"),
        ("a title too long in another language", lambda d: set_text(d, "deDE", key(d, "T"), "x" * 49),
         "title holds 48 in a translation"),
        ("a wide letter counts twice", lambda d: set_text(d, "zhCN", key(d, "T"), "字" * 25), "title holds 48 in a translation"),
        ("a line too long", lambda d: set_text(d, BASE, key(d, "L"), "x" * 61), "line holds 60 in English"),
        ("a pipe", lambda d: set_text(d, "deDE", key(d, "L"), "a | b"), "'|'"),
        ("a percent sign", lambda d: set_text(d, "deDE", key(d, "L"), "100%"), "'%'"),
        ("a line break", lambda d: set_text(d, "deDE", key(d, "L"), "a\nb"), "a line break"),
        ("a template that was not filled", lambda d: set_text(d, "deDE", key(d, "L"), "Page {PAGE_ABOUT}"), "'{'"),
        ("a step number in a text", lambda d: set_text(d, BASE, key(d, "L"), "Built in M25.4"), "say it for a player"),
        ("a file name in a text", lambda d: set_text(d, BASE, key(d, "L"), "See Releases.lua"), "say it for a player"),
        ("a detail without its what-it-is", lambda d: drop(d, BASE, detail_key(d, "W")), "is missing"),
        ("a step that the data does not ask for", lambda d: set_text(d, BASE, detail_key(d, "4"), "x"), "left over"),
        ("English marked machine", lambda d: d.files[BASE]["marks"].__setitem__("LANGUAGE_REVIEW", "machine"), "\"source\" belongs"),
        ("another language marked source", lambda d: d.files["deDE"]["marks"].__setitem__("LANGUAGE_REVIEW", "source"), "\"source\" belongs"),
        ("a language without a mark", lambda d: d.files["deDE"]["marks"].pop("LANGUAGE_REVIEW"), "LANGUAGE_REVIEW is None"),
        ("X-News-Latest that is not the newest", lambda d: setattr(d, "latest", "0.23.1"), "X-News-Latest is"),
        ("X-News-Latest none with pieces", lambda d: setattr(d, "latest", "none"), "X-News-Latest is"),
        ("Offer.lua before Releases.lua", lambda d: (d.toc.remove("Data/Releases.lua"), d.toc.append("Data/Releases.lua")),
         "must come before"),
        ("a language file the TOC does not list", lambda d: d.toc.remove("Locales/deDE.lua"), "does not list Locales/deDE.lua"),
    ]


def self_test(problems):
    """The rules must accept the real data and refuse each kind of mistake put into a copy of it."""
    real = load()
    clean = problems_of(real)
    if clean:
        return   # the real data are wrong: check() reports that, and a mutation of them proves nothing
    for label, mutate, expect in _mutations():
        data = copy.deepcopy(real)
        try:
            mutate(data)
        except Exception as e:  # noqa: BLE001 - a broken test case is a problem of the checker
            problems.append(f"tools/check_news.py: the case '{label}' could not be made: {e!r}")
            continue
        found = problems_of(data)
        if not any(expect in p for p in found):
            problems.append(f"tools/check_news.py: '{label}' was not caught (wanted '{expect}', got {found[:2]})")
    # a made-up data of a good version with nothing to say is accepted, and promoting is refused without an entry
    empty = copy.deepcopy(real)
    empty.releases.insert(0, {"version": "0.24.1", "items": []})
    if any("X-News-Latest" in p for p in problems_of(empty)):
        problems.append("tools/check_news.py: a version with no pieces must not change X-News-Latest")
    if not any("has no entry for 0.99.0" in p for p in promote_problems("0.99.0")):
        problems.append("tools/check_news.py: promoting a version without an entry was not refused")
    if any("has no entry" in p for p in promote_problems("0.23.1")):
        problems.append("tools/check_news.py: promoting a version before the popup (0.23.1) must not need an entry")


def check(problems):
    found = problems_of(load())
    problems.extend(f"news: {p}" for p in found)
    self_test(problems)


def main():
    problems = []
    check(problems)
    for p in problems:
        print(p)
    print(f"News check: {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
