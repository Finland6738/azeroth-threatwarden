"""Loads a tool of azeroth-kit, so that a file of ours can add Threatwarden's rules to it (ADR 0044, M28.2).

The tools of the kit are in AzerothThreatwarden/Libs/AzerothKit/tools, fetched by tools/kit.py fetch and never edited. A
tool that needs no rule of ours runs as `python tools/kit.py <command>` and does not come through here.

Several of our files have the name of the tool of the kit they add to (check_docs, check_package...), so the kit's is
loaded under another name and what it imports is looked for among the kit's files, then forgotten.
"""
import contextlib
import importlib.util
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "AzerothThreatwarden", "Libs", "AzerothKit", "tools")
FETCH = "python -I -X utf8 tools/kit.py fetch"


class Missing(Exception):
    """The kit is not in this working copy."""


@contextlib.contextmanager
def imports():
    """Inside it a bare `import x` finds tools/x.py of the kit, not ours of the same name."""
    if not os.path.isfile(os.path.join(TOOLS, "kit.py")):
        raise Missing(f"azeroth-kit is not here: run {FETCH} first")
    theirs = [n[:-3] for n in os.listdir(TOOLS) if n.endswith(".py")]
    path = list(sys.path)
    ours = {n: sys.modules.pop(n) for n in theirs if n in sys.modules}
    sys.path.insert(0, TOOLS)
    try:
        yield
    finally:
        for name in theirs:
            sys.modules.pop(name, None)
        sys.modules.update(ours)
        sys.path[:] = path


def load(name):
    """tools/<name>.py of the kit, told that it works on this repository."""
    os.environ["KIT_ADDON_ROOT"] = ROOT
    with imports():
        spec = importlib.util.spec_from_file_location("azerothkit_" + name, os.path.join(TOOLS, name + ".py"))
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
    return module
