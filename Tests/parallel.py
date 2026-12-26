"""Runs independent commands on several cores, one process each (ADR 0010).

It knows nothing about Threatwarden or Lua, so that a shared kit can take it as it is (ADR 0038). Tests/run_tests.py
gives it one unit for each test file.

What it promises:
  * a unit gets a process of its own, never one that ran something else: its result cannot depend on which units ran
    before it, nor on the number of workers;
  * the most expensive units start first, the results are delivered in the order of the list, each with its whole output;
  * silence is never a pass: a process that crashes, is killed, says nothing for `stall` seconds, or ends without the
    report it owes comes back with a `problem`;
  * no process outlives the run: run() kills what is running when it is left for any reason (Ctrl+C too), and a worker
    that calls watch_parent() ends by itself when its parent is gone, even killed.
"""
import json
import os
import queue
import shutil
import subprocess
import sys
import threading
import time

# Starts the line on which a worker reports; a NUL never starts a line of a test's output.
MARK = b"\0report "
STALL_SECONDS = 3600


class Unit:
    """A command to run. `payload` (JSON) is the first line of its standard input; `reports`: it must call report();
    `expected`: how many tests it must say it ran, None when unknown; `cost`: any number, the largest starts first."""

    def __init__(self, name, command, payload=None, reports=False, expected=None, cost=0, cwd=None, env=None):
        self.name, self.command, self.payload, self.reports = name, command, payload, reports
        self.expected, self.cost, self.cwd, self.env = expected, cost, cwd, env


class Result:
    def __init__(self, unit, output, data, code, problem, seconds):
        self.unit, self.output, self.data, self.code = unit, output, data, code
        self.problem, self.seconds = problem, seconds


def default_jobs():
    """One core stays free for whoever is using the machine."""
    return max(1, (os.cpu_count() or 1) - 1)


def python_command(script, *arguments):
    """This same interpreter with the same isolation, on `script`."""
    flags = ["-I"] if sys.flags.isolated else []
    return [sys.executable, *flags, "-X", "utf8", script, *arguments]


# The worker's side ------------------------------------------------------------------------------------------------

def read_payload():
    return json.loads(sys.stdin.buffer.readline())


def watch_parent():
    """Ends this process when the parent closes its end of the standard input, which the system does when it dies."""
    def wait():
        try:
            while os.read(0, 4096):   # not sys.stdin: its lock would be held when the interpreter ends
                pass
        except OSError:
            pass
        os._exit(3)
    threading.Thread(target=wait, daemon=True).start()


def report(data):
    """Sends the result and ends the process at once (there is nothing left to do, and the watcher holds the input)."""
    sys.stdout.flush()
    sys.stdout.buffer.write(b"\n" + MARK + json.dumps(data).encode("utf-8") + b"\n")
    sys.stdout.buffer.flush()
    os._exit(0)


# The parent's side ------------------------------------------------------------------------------------------------

class _Process:
    def __init__(self, unit, ended):
        self.unit, self.ended = unit, ended
        self.lines, self.data, self.stalled = [], None, 0
        self.started = self.heard = time.monotonic()
        command, options = unit.command, {}
        if os.name == "nt":
            options["creationflags"] = subprocess.BELOW_NORMAL_PRIORITY_CLASS   # its children inherit it
        elif shutil.which("nice"):
            command = ["nice", "-n", "10", *command]
        self.process = subprocess.Popen(command, cwd=unit.cwd, env=unit.env, stdin=subprocess.PIPE,
                                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **options)
        threading.Thread(target=self._talk, daemon=True).start()

    def _talk(self):
        try:
            if self.unit.payload is not None:
                try:
                    self.process.stdin.write(json.dumps(self.unit.payload).encode("utf-8") + b"\n")
                    self.process.stdin.flush()
                except OSError:
                    pass   # it is already gone: the missing report tells
            for line in self.process.stdout:
                self.heard = time.monotonic()
                if line.startswith(MARK):
                    self.data = line[len(MARK):]
                    if self.lines and self.lines[-1] == b"\n":
                        self.lines.pop()   # the one report() writes, so that the mark always starts a line
                else:
                    self.lines.append(line)
            self.process.wait()
        finally:
            self.ended()

    def check_stall(self, seconds):
        if not self.stalled and time.monotonic() - self.heard > seconds:
            self.stalled = seconds
            self.process.kill()

    def kill(self):
        self.process.kill()
        self.process.wait()

    def result(self):
        try:
            self.process.stdin.close()
        except OSError:
            pass
        unit, code, data, problem = self.unit, self.process.poll(), None, None
        if self.data is not None:
            try:
                data = json.loads(self.data)
            except ValueError:
                pass   # cut in the middle: no report
        if self.stalled:
            problem = f"no output for {self.stalled:g} s, the process was killed"
        elif unit.reports and data is None:
            problem = f"the process ended with code {code} without a result"
        elif unit.reports and code != 0:
            problem = f"the process ended with code {code} after its result"
        elif unit.reports and data.get("name") != unit.name:
            problem = f"the process answered for {data.get('name')}"
        elif unit.reports and unit.expected is not None and data["passed"] + data["failed"] != unit.expected:
            problem = f"{data['passed'] + data['failed']} tests ran, {unit.expected} were expected"
        output = b"".join(self.lines).decode("utf-8", "replace").replace("\r\n", "\n")
        return Result(unit, output, data, code, problem, time.monotonic() - self.started)


def run(units, jobs, deliver, stall=STALL_SECONDS):
    """Runs every unit, `jobs` at a time, and calls deliver(result) in the order of `units`."""
    waiting = sorted(range(len(units)), key=lambda i: (-units[i].cost, i))
    running, finished, delivered, ended = {}, {}, 0, queue.SimpleQueue()
    try:
        while waiting or running or finished:
            while waiting and len(running) < jobs:
                index = waiting.pop(0)
                try:
                    running[index] = _Process(units[index], lambda index=index: ended.put(index))
                except OSError as error:
                    finished[index] = Result(units[index], "", None, None, f"the process did not start: {error}", 0)
            while delivered in finished:
                deliver(finished.pop(delivered))
                delivered += 1
            if running:
                try:
                    index = ended.get(timeout=0.5)   # short, so that Ctrl+C is heard on Windows too
                except queue.Empty:
                    for process in running.values():
                        process.check_stall(stall)
                    continue
                finished[index] = running.pop(index).result()
    finally:
        for process in running.values():
            process.kill()
