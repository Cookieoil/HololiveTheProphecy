#!/usr/bin/env python3
"""Regression suite for Tools/agent_dispatch.py - redaction, abort and confinement edges.

    python Tools/agent_dispatch_safety_test.py

Why this exists: the dispatcher supervises a reviewer CLI that can stream a secret in chunks,
abort before flushing its error line, spawn grandchildren or fail on a malformed command. The
stub CLI reproduces each shape offline so a red gate is this tool and not the network.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import pathlib
import shutil
import sys
import tempfile
import time

MODULE = pathlib.Path(__file__).with_name("agent_dispatch.py")
WORK = pathlib.Path(tempfile.mkdtemp(prefix="agent-dispatch-safety-"))

spec = importlib.util.spec_from_file_location("agent_dispatch", MODULE)
agent_dispatch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(agent_dispatch)

results: list[tuple[str, bool, str]] = []

DIFF = (
    "diff --git a/Core/Card.gd b/Core/Card.gd\n"
    "--- a/Core/Card.gd\n"
    "+++ b/Core/Card.gd\n"
    "@@ -1 +1 @@\n"
    "-old\n"
    "+new\n"
)
DIFF_FILE = WORK / "branch.diff"
DIFF_FILE.write_text(DIFF, encoding="utf-8")

STUB_SOURCE = '''
import json, os, subprocess, sys, time

mode = os.environ.get("STUB_MODE", "clean")
argv = sys.argv[1:]
out = argv[argv.index("--out") + 1] if "--out" in argv else ""


def answer(items):
    payload = json.dumps({"findings": items})
    if out:
        with open(out, "w", encoding="utf-8") as handle:
            handle.write(payload)
    print(payload)


if mode == "tree_hang":
    child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(30)"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    pid_file = os.environ.get("STUB_CHILD_PID_FILE", "")
    if pid_file:
        with open(pid_file, "w", encoding="utf-8") as handle:
            handle.write(str(child.pid))
    time.sleep(60)
elif mode == "stdin_check":
    received = sys.stdin.read()
    markers = [marker for marker in os.environ.get("STUB_STDIN_MARKERS", "").split("|") if marker]
    if markers and all(marker in received for marker in markers):
        answer([])
    else:
        print("stdin markers missing", flush=True)
        sys.exit(4)
elif mode == "auth":
    print("401 Unauthorized: invalid api key", flush=True)
    time.sleep(30)
elif mode == "auth_split_key":
    key = os.environ.get("OPENROUTER_API_KEY", "")
    sys.stdout.write("401 unauthorized for key " + key[:20])
    sys.stdout.flush()
    time.sleep(0.2)
    sys.stdout.write(key[20:] + chr(10))
    sys.stdout.flush()
    time.sleep(30)
elif mode == "non_ascii":
    arrow = chr(8594)
    answer([{"category": "semantic_bug", "confidence": "high", "file": "Core/Card.gd", "line": 2,
             "claim": "arrow " + arrow + " in claim", "evidence": "evidence " + arrow, "fix": "fix " + arrow}])
elif mode == "bad_exit":
    answer([])
    sys.exit(3)
elif mode == "echo_key_long":
    key = os.environ.get("OPENROUTER_API_KEY", "")
    sys.stdout.write("key is " + key[:20])
    sys.stdout.flush()
    time.sleep(0.2)
    sys.stdout.write(key[20:] + chr(10))
    sys.stdout.flush()
    answer([])
elif mode == "echo_trimmed_key":
    key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    sys.stdout.write("key is " + key[:7])
    sys.stdout.flush()
    time.sleep(0.2)
    sys.stdout.write(key[7:] + chr(10))
    sys.stdout.flush()
    answer([])
else:
    answer([])
'''
STUB = WORK / "stub_cli.py"
STUB.write_text(STUB_SOURCE, encoding="utf-8")

CODEX_STUB_SOURCE = '''
import sys

sys.stdin.read()
print('{"findings": []}', flush=True)
'''
CODEX_STUB = WORK / "codex_stub.py"
CODEX_STUB.write_text(CODEX_STUB_SOURCE, encoding="utf-8")


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run_dispatch(args: list[str], mode: str, env_overrides: dict[str, str] | None = None) -> tuple[int, str, str]:
    """Run `agent_dispatch.main` against the stub CLI; (exit code, stdout, stderr)."""
    template = f'"{sys.executable}" "{STUB.as_posix()}" --out {{output}}'
    argv = ["--agent", "custom", "--cmd", template, "--diff", str(DIFF_FILE), "--out-dir", str(WORK / "out")] + args
    saved = {name: os.environ.get(name) for name in {
        agent_dispatch.PRIMARY_ENV_VAR, agent_dispatch.FALLBACK_ENV_VAR, "STUB_MODE", *(env_overrides or {}),
    }}
    os.environ.pop(agent_dispatch.PRIMARY_ENV_VAR, None)
    os.environ.pop(agent_dispatch.FALLBACK_ENV_VAR, None)
    os.environ["STUB_MODE"] = mode
    if env_overrides:
        os.environ.update(env_overrides)
    out, err = io.StringIO(), io.StringIO()
    try:
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = agent_dispatch.main(argv)
    finally:
        for name, value in saved.items():
            if value is None:
                os.environ.pop(name, None)
            else:
                os.environ[name] = value
    return code, out.getvalue(), err.getvalue()


def newest_log() -> str:
    """The run.log of the most recent dispatch, or "" when none exists."""
    logs = sorted((WORK / "out").rglob("run.log"), key=lambda path: path.stat().st_mtime)
    return logs[-1].read_text(encoding="utf-8", errors="replace") if logs else ""


def newest_result() -> dict[str, object]:
    """The structured verdict the last dispatch wrote, or {} when none exists."""
    found = sorted((WORK / "out").rglob("result.json"), key=lambda path: path.stat().st_mtime)
    if not found:
        return {}
    return json.loads(found[-1].read_text(encoding="utf-8"))


def pid_alive(pid: int) -> bool:
    """Whether the process with this PID is still running on this host."""
    if os.name == "nt":
        import ctypes
        from ctypes import wintypes

        kernel32 = ctypes.windll.kernel32
        kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
        kernel32.OpenProcess.restype = wintypes.HANDLE
        kernel32.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]
        kernel32.GetExitCodeProcess.restype = wintypes.BOOL
        kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
        kernel32.CloseHandle.restype = wintypes.BOOL
        handle = kernel32.OpenProcess(0x1000, False, pid)
        if not handle:
            return False
        code = wintypes.DWORD()
        kernel32.GetExitCodeProcess(handle, ctypes.byref(code))
        kernel32.CloseHandle(handle)
        return code.value == 259
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    return True


quick = ["--timeout", "20", "--idle-timeout", "5"]

stdin_spec = WORK / "stdin-spec.md"
stdin_spec.write_text("STDIN-SPEC-MARKER-55 names Core/Card.gd.", encoding="utf-8")
stdin_code, stdin_out, _ = run_dispatch(
    quick + ["--spec", str(stdin_spec)], "stdin_check",
    {"STUB_STDIN_MARKERS": "STDIN-SPEC-MARKER-55|diff --git a/Core/Card.gd"},
)
check(
    "the spec and the diff arrive on the reviewer CLI's stdin",
    stdin_code == 0 and "no semantic finding" in stdin_out,
    stdin_out[-200:],
)

child_pid_file = WORK / "tree-child.pid"
started = time.monotonic()
tree_code, tree_out, _ = run_dispatch(
    ["--timeout", "20", "--idle-timeout", "2"], "tree_hang",
    {"STUB_CHILD_PID_FILE": str(child_pid_file)},
)
tree_elapsed = time.monotonic() - started
child_pid = int(child_pid_file.read_text(encoding="utf-8")) if child_pid_file.is_file() else 0
deadline = time.monotonic() + 2
while child_pid and pid_alive(child_pid) and time.monotonic() < deadline:
    time.sleep(0.05)
check(
    "a timeout kills the reviewer CLI's whole process tree",
    tree_code == 2 and tree_out.startswith("agent_dispatch: idle_timeout - ") and tree_elapsed < 10
    and child_pid > 0 and not pid_alive(child_pid),
    f"{tree_elapsed:.1f}s pid={child_pid} {tree_out[-200:]}",
)

interrupt_pid_file = WORK / "interrupt-child.pid"
supervisor_mod = agent_dispatch.tools_module("agent_dispatch_supervisor")
real_watch_loop = supervisor_mod.watch_loop


def _interrupt_watch(*_args: object, **_kwargs: object) -> str:
    deadline = time.monotonic() + 3
    while not interrupt_pid_file.is_file() and time.monotonic() < deadline:
        time.sleep(0.05)
    raise KeyboardInterrupt


saved_env = {name: os.environ.get(name) for name in ("STUB_MODE", "STUB_CHILD_PID_FILE")}
os.environ["STUB_MODE"] = "tree_hang"
os.environ["STUB_CHILD_PID_FILE"] = str(interrupt_pid_file)
supervisor_mod.watch_loop = _interrupt_watch
interrupted = False
try:
    supervisor_mod.run_watched(
        [sys.executable, str(STUB), "--out", str(WORK / "interrupt-answer.json")],
        "", dict(os.environ), WORK / "interrupt-run.log", 20, 20, "",
    )
except KeyboardInterrupt:
    interrupted = True
finally:
    supervisor_mod.watch_loop = real_watch_loop
    for name, value in saved_env.items():
        if value is None:
            os.environ.pop(name, None)
        else:
            os.environ[name] = value
interrupt_pid = int(interrupt_pid_file.read_text(encoding="utf-8")) if interrupt_pid_file.is_file() else 0
deadline = time.monotonic() + 2
while interrupt_pid and pid_alive(interrupt_pid) and time.monotonic() < deadline:
    time.sleep(0.05)
check(
    "a KeyboardInterrupt still kills the reviewer CLI's whole process tree",
    interrupted and interrupt_pid > 0 and not pid_alive(interrupt_pid),
    f"interrupted={interrupted} pid={interrupt_pid}",
)

auth_key = "sk-or-SENTINEL-auth-error-with-extra-padding"
auth_code, auth_out, _ = run_dispatch(
    ["--timeout", "30", "--idle-timeout", "30"], "auth", {"OPENROUTER_API_KEY": auth_key}
)
auth_log = newest_log()
check(
    "an abort with a key set still writes the held error line to run.log",
    auth_code == 2 and auth_out.startswith("agent_dispatch: auth_required - ")
    and "401 Unauthorized: invalid api key" in auth_log and auth_key not in auth_log,
    auth_log[-200:],
)

split_key = "sk-or-SENTINEL-split-on-auth-line"
split_code, split_out, _ = run_dispatch(
    ["--timeout", "30", "--idle-timeout", "30"], "auth_split_key", {"OPENROUTER_API_KEY": split_key}
)
split_log = newest_log()
check(
    "an auth error line that splits the key never leaks its prefix on abort",
    split_code == 2 and split_out.startswith("agent_dispatch: auth_required - ")
    and "[redacted]" in split_log and split_key[:12] not in split_log,
    split_log[-200:],
)

echo_secret = "sk-or-SENTINEL-echoed-by-the-cli"
long_code, long_out, _ = run_dispatch(quick, "echo_key_long", {"OPENROUTER_API_KEY": echo_secret})
long_log = newest_log()
check(
    "a key echoed in a first chunk longer than half the key is still redacted",
    long_code == 0 and echo_secret not in long_out and echo_secret not in long_log and "[redacted]" in long_log,
    long_log[-200:],
)

trimmed_key = "sk-or-SENTINEL-marked-key"
trim_code, trim_out, _ = run_dispatch(quick, "echo_trimmed_key", {"OPENROUTER_API_KEY": trimmed_key + "\r"})
trim_log = newest_log()
check(
    "a raw env key with stray whitespace is stripped for both the child and the redactor",
    trim_code == 0 and trimmed_key not in trim_out and trimmed_key not in trim_log and "[redacted]" in trim_log,
    trim_log[-200:],
)
child = agent_dispatch.child_env("sk-or-test", WORK / "codex-home" / "config.toml")
check(
    "the child environment carries the exact stripped key",
    child[agent_dispatch.PRIMARY_ENV_VAR] == "sk-or-test",
    child.get(agent_dispatch.PRIMARY_ENV_VAR, ""),
)

malformed_code, malformed_out, _ = run_dispatch(["--cmd", '"unclosed'], "clean")
check(
    "a malformed --cmd is invalid_command with exit 2, not a traceback",
    malformed_code == 2 and malformed_out.startswith("agent_dispatch: invalid_command - ")
    and newest_result().get("status") == "invalid_command",
    malformed_out[-200:],
)

bad_code, bad_out, _ = run_dispatch(quick, "bad_exit")
check(
    "a CLI that exits non-zero after writing an answer is crash on line 1",
    bad_code == 2 and bad_out.startswith("agent_dispatch: crash - "),
    bad_out[-200:],
)

narrow_bytes = io.BytesIO()
narrow_stdout = io.TextIOWrapper(narrow_bytes, encoding="cp1252", errors="strict")
saved_streams = (sys.stdout, sys.stderr)
saved_ascii_env = {name: os.environ.get(name) for name in (
    agent_dispatch.PRIMARY_ENV_VAR, agent_dispatch.FALLBACK_ENV_VAR, "STUB_MODE")}
os.environ.pop(agent_dispatch.PRIMARY_ENV_VAR, None)
os.environ.pop(agent_dispatch.FALLBACK_ENV_VAR, None)
os.environ["STUB_MODE"] = "non_ascii"
sys.stdout, sys.stderr = narrow_stdout, io.StringIO()
try:
    ascii_code = agent_dispatch.main([
        "--agent", "custom", "--cmd", f'"{sys.executable}" "{STUB.as_posix()}" --out {{output}}',
        "--diff", str(DIFF_FILE), "--out-dir", str(WORK / "out"), "--timeout", "20", "--idle-timeout", "5",
    ])
finally:
    narrow_stdout.flush()
    sys.stdout, sys.stderr = saved_streams
    for name, value in saved_ascii_env.items():
        if value is None:
            os.environ.pop(name, None)
        else:
            os.environ[name] = value
ascii_out = narrow_bytes.getvalue().decode("utf-8", errors="replace")
check(
    "a non-cp1252 finding prints without crashing a redirected Windows stdout",
    ascii_code == 1 and "BLOCKING" in ascii_out,
    ascii_out[-200:],
)

if os.name == "nt":
    quoted = agent_dispatch.custom_command(
        f'"{sys.executable}" review.py --out="{{output}}"',
        WORK / "schema.json", WORK / "a b" / "answer.json",
    )
    check(
        "a Windows --cmd token with a quoted value loses both quotes",
        len(quoted) == 3 and quoted[2].startswith("--out=") and '"' not in quoted[2],
        str(quoted),
    )

codex_config = WORK / "codex-config.toml"
codex_config.write_text("[model_providers.openrouter]\n", encoding="utf-8")
fake_bin = WORK / "fake-bin"
fake_bin.mkdir(parents=True, exist_ok=True)
if os.name == "nt":
    codex_launcher = fake_bin / "codex.cmd"
    codex_launcher.write_text(f'@"{sys.executable}" "{CODEX_STUB}" %*\r\n', encoding="utf-8")
else:
    codex_launcher = fake_bin / "codex"
    codex_launcher.write_text(f'#!/bin/sh\nexec "{sys.executable}" "{CODEX_STUB}" "$@"\n', encoding="utf-8")
    codex_launcher.chmod(0o755)
saved_path = os.environ.get("PATH", "")
os.environ["PATH"] = str(fake_bin) + os.pathsep + saved_path
try:
    codex_code, codex_out, _ = run_dispatch(
        ["--agent", "codex", "--config", str(codex_config), "--timeout", "20", "--idle-timeout", "5"],
        "clean", {"OPENROUTER_API_KEY": "sk-or-test"},
    )
finally:
    os.environ["PATH"] = saved_path
check(
    "a codex run that exits 0 without its answer file is invalid_output",
    codex_code == 2 and codex_out.startswith("agent_dispatch: invalid_output - ") and "not written" in codex_out,
    codex_out[-200:],
)

trailing = WORK / "trailing-comment-config" / "config.toml"
trailing.parent.mkdir(parents=True, exist_ok=True)
trailing.write_text("[model_providers.openrouter] # mine\n", encoding="utf-8")
check(
    "a provider header with a trailing comment is already the provider block",
    agent_dispatch.has_provider_config(trailing, "openrouter") is True
    and agent_dispatch.write_openrouter_config(trailing) is False,
    trailing.read_text(encoding="utf-8"),
)

visible_calls: list[list[str]] = []
real_popen, real_which = agent_dispatch.subprocess.Popen, agent_dispatch.shutil.which


class _RecordingPopen:
    def __init__(self, command: list[str], **kwargs: object) -> None:
        visible_calls.append(command)


def _fake_which(_name: str, path: str | None = None) -> str:
    return "wt"


relative_log = pathlib.Path("reports") / "dispatch" / "visible" / "run.log"
agent_dispatch.subprocess.Popen = _RecordingPopen
agent_dispatch.shutil.which = _fake_which
try:
    visible_ok = agent_dispatch.launch_visible(relative_log)
finally:
    agent_dispatch.subprocess.Popen = real_popen
    agent_dispatch.shutil.which = real_which
check(
    "the --visible tab tails the resolved log path",
    visible_ok and bool(visible_calls) and relative_log.resolve().as_posix() in visible_calls[0][-1],
    str(visible_calls),
)


def _headless_launch(_log_path: pathlib.Path) -> bool:
    return False


real_launch_visible = agent_dispatch.launch_visible
agent_dispatch.launch_visible = _headless_launch
try:
    visible_code, visible_out, visible_err = run_dispatch(quick + ["--visible"], "auth")
finally:
    agent_dispatch.launch_visible = real_launch_visible
visible_lines = visible_out.splitlines()
check(
    "a headless --visible fallback keeps the failure status on stdout line 1",
    visible_code == 2 and bool(visible_lines)
    and visible_lines[0].startswith("agent_dispatch: auth_required - ")
    and "no Windows Terminal" in visible_err,
    f"out={visible_out[:160]!r} err={visible_err[:160]!r}",
)


failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
