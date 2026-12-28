"""Records the fixtures of v1.1.0 again (M26, Tests/fixtures/v1_1_0): the code of the tag is exported into a temporary
folder with `git archive`, its own offline tests run Tests/fixtures/v1_1_0/record.lua on the mock client, and the saved
texts and results it gives are written back here. The fixtures describe the version players have: run this only to add
to them, never to make a difference of today's addon go away.

Usage: python -I -X utf8 tools/make_fixtures.py
The libraries of this checkout are used (python -I -X utf8 tools/fetch_libs.py fetches them).
"""
import io
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TAG = "v1.1.0"
FIXTURES = os.path.join(ROOT, "Tests", "fixtures", "v1_1_0")
LIBS = os.path.join("AzerothThreatwarden", "Libs")

# Runs the runner of the tag on the one test file record.lua and takes what it logs: each result between the bytes 1, 2
# and 3, which no saved text or result holds (they are written with %q).
RUN = """
import contextlib, io, os, re, sys
sys.path.insert(0, os.path.join(sys.argv[1], "Tests"))
import run_tests
log = io.StringIO(newline="")
with contextlib.redirect_stdout(log):
    code = run_tests.main(["test_record"])
found = re.findall("\\x01([a-z0-9_]+)\\x02(.*?)\\x03", log.getvalue(), re.DOTALL)
if code or not found:
    sys.exit(log.getvalue()[-4000:])
for name, text in found:
    with open(os.path.join(sys.argv[2], name + ".txt"), "w", encoding="utf-8", newline="") as f:
        f.write(text)
"""


def main():
    libs = os.path.join(ROOT, LIBS)
    if not os.path.isdir(libs):
        sys.exit("The libraries are missing: python -I -X utf8 tools/fetch_libs.py")
    archive = subprocess.run(["git", "-C", ROOT, "archive", TAG], capture_output=True, check=True).stdout
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        tree = os.path.join(temp, "tree")
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            tar.extractall(tree, filter="data")
        shutil.copytree(libs, os.path.join(tree, LIBS))
        # the tag's runner, harness and mock client; its tests give way to the recording
        tests = os.path.join(tree, "Tests")
        for name in os.listdir(tests):
            if name.startswith("test_") and name.endswith(".lua"):
                os.remove(os.path.join(tests, name))
        os.makedirs(os.path.join(tests, "fixtures", "v1_1_0"))
        shutil.copyfile(os.path.join(FIXTURES, "common.lua"), os.path.join(tests, "fixtures", "v1_1_0", "common.lua"))
        shutil.copyfile(os.path.join(FIXTURES, "record.lua"), os.path.join(tests, "test_record.lua"))
        out = os.path.join(temp, "out")
        os.mkdir(out)
        # A process of its own: the modules it imports are those of the tag, not of this checkout. Not isolated (-I): lupa
        # may be installed for the user only.
        result = subprocess.run([sys.executable, "-X", "utf8", "-c", RUN, tree, out], cwd=out)
        if result.returncode:
            sys.exit(f"Recording on {TAG} failed; the fixtures are as they were.")
        for name in os.listdir(FIXTURES):
            if name.endswith(".txt"):
                os.remove(os.path.join(FIXTURES, name))
        for name in sorted(os.listdir(out)):
            shutil.copyfile(os.path.join(out, name), os.path.join(FIXTURES, name))
            print(f"{name}: {os.path.getsize(os.path.join(out, name))} bytes")


if __name__ == "__main__":
    main()
