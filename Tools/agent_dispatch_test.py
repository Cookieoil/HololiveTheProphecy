#!/usr/bin/env python3
"""Regression suite for Tools/agent_dispatch.py - the local reviewer-CLI supervisor.

    python Tools/agent_dispatch_test.py

Why this exists: the dispatcher spends tokens on a live CLI and can hang on an interactive
prompt, so every way it can stall, leak a secret or misread an answer is pinned offline. The
reviewer CLI is a Python stub the suite writes itself - nothing here installs Codex, opens a
socket or calls a model - so a red gate is this tool and not the network.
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
WORK = pathlib.Path(tempfile.mkdtemp(prefix="agent-dispatch-test-"))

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
elif mode == "hang":
    time.sleep(60)
elif mode == "chatty":
    while True:
        print("working...", flush=True)
        time.sleep(0.05)
elif mode == "prompt":
    print("Allow this tool? [y/N]", flush=True)
    time.sleep(30)
elif mode == "auth":
    print("401 Unauthorized: invalid api key", flush=True)
    time.sleep(30)
elif mode == "prose":
    print("Looks good to me, ship it.")
elif mode == "prompt_raw":
    sys.stdout.write("Approve? [y/N]")
    sys.stdout.flush()
    time.sleep(30)
elif mode == "prompt_bracket":
    sys.stdout.write("[y/N]")
    sys.stdout.flush()
    time.sleep(30)
elif mode == "eof_hang":
    with open(out, "w", encoding="utf-8") as handle:
        handle.write(json.dumps({"findings": []}))
    os.close(1)
    os.close(2)
    time.sleep(5)
elif mode == "jsonl_split":
    sys.stdout.write('{"type":"error","message":"429 Too')
    sys.stdout.flush()
    time.sleep(0.3)
    sys.stdout.write(' Many Requests"}' + chr(10))
    sys.stdout.flush()
    time.sleep(30)
elif mode == "echo_key":
    key = os.environ.get("OPENROUTER_API_KEY", "")
    sys.stdout.write("key is " + key[:7])
    sys.stdout.flush()
    time.sleep(0.2)
    sys.stdout.write(key[7:] + chr(10))
    sys.stdout.flush()
    answer([])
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
elif mode == "leaky_finding":
    answer([{"category": "semantic_bug", "confidence": "high", "file": "Core/Card.gd", "line": 2,
             "claim": "leaks the key", "evidence": "key " + os.environ.get("OPENROUTER_API_KEY", ""),
             "fix": "redact it"}])
elif mode == "steady":
    for _ in range(6):
        print("working...", flush=True)
        time.sleep(0.25)
    answer([])
elif mode == "echoed":
    print("+| rate_limited | quota or 429 from OpenRouter | permission denied |", flush=True)
    answer([])
elif mode == "jsonl_error":
    print(json.dumps({"type": "error", "message": "429 Too Many Requests"}), flush=True)
    time.sleep(30)
elif mode == "jsonl_echo":
    print(json.dumps({"type": "item.completed", "item": {"type": "agent_message", "text": "rate limit 429 in diff"}}), flush=True)
    answer([])
elif mode == "clean":
    answer([])
elif mode == "high":
    answer([{"category": "semantic_bug", "confidence": "high", "file": "Core/Card.gd", "line": 2,
             "claim": "the diff flips the card", "evidence": "the hunk reverses the value", "fix": "restore it"}])
elif mode == "hallucinated":
    answer([{"category": "semantic_bug", "confidence": "high", "file": "Core/DoesNotExist.gd", "line": 1,
             "claim": "wrong", "evidence": "made up", "fix": "made up"}])
else:
    print("unknown stub mode", mode, file=sys.stderr)
    sys.exit(3)
'''
STUB = WORK / "stub_cli.py"
STUB.write_text(STUB_SOURCE, encoding="utf-8")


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


command = agent_dispatch.codex_command("codex", agent_dispatch.DEFAULT_MODEL, "openrouter", WORK / "s.json", WORK / "a.json")
check(
    "codex exec runs read-only, ephemeral and non-interactive",
    "--sandbox" in command
    and command[command.index("--sandbox") + 1] == "read-only"
    and "--ephemeral" in command
    and command[-1] == "-",
    str(command),
)
check(
    "codex exec pins the OpenRouter provider and the gpt-6.2-sol model",
    'model_provider="openrouter"' in command
    and command[command.index("-m") + 1] == "openai/gpt-6.2-sol",
    str(command),
)
check(
    "codex exec gets the strict answer schema and answer file",
    "--output-schema" in command and "--output-last-message" in command,
    str(command),
)
check(
    "codex exec streams JSONL events and never asks for approval",
    "--json" in command and 'approval_policy="never"' in command,
    str(command),
)

config_path = WORK / "codex-home" / "config.toml"
config_path.parent.mkdir(parents=True, exist_ok=True)
config_path.write_text('model = "gpt-6"\n', encoding="utf-8")
created = agent_dispatch.write_openrouter_config(config_path)
config_text = config_path.read_text(encoding="utf-8")
check(
    "--init-config appends the OpenRouter provider block beside existing settings",
    created
    and "[model_providers.openrouter]" in config_text
    and 'base_url = "https://openrouter.ai/api/v1"' in config_text
    and 'model = "gpt-6"' in config_text,
    config_text,
)
check(
    "--init-config is idempotent",
    agent_dispatch.write_openrouter_config(config_path) is False,
    config_text,
)

fresh_review = agent_dispatch.fresh_review_module()
prompt = agent_dispatch.build_prompt(
    fresh_review, "origin/main", "ZXQ-acceptance-criterion-4271 names Core/Card.gd.", "ZXQ-review-marker-9918", DIFF
)
check(
    "the prompt carries the contract, the spec, the review and the diff",
    all(marker in prompt for marker in ("semantic_bug", "read-only", "ZXQ-acceptance-criterion-4271",
                                        "ZXQ-review-marker-9918", "+new")),
    prompt[-300:],
)

spaced = agent_dispatch.custom_command(
    f'"{sys.executable}" "review.py" --schema {{schema}} --out {{output}}',
    WORK / "a b" / "answer.schema.json", WORK / "a b" / "answer.json",
)
check(
    "placeholders expand inside one argument, spaces and all",
    len(spaced) == 6 and "a b" in spaced[3] and spaced[3].endswith("answer.schema.json"),
    str(spaced),
)

expected_auth = "Write-Output $env:OPENROUTER_API_KEY" if os.name == "nt" else "echo $OPENROUTER_API_KEY"
check(
    "the generated auth command reads the key with this host's shell syntax",
    expected_auth in agent_dispatch.openrouter_config_text(),
    agent_dispatch.openrouter_config_text(),
)

commented = WORK / "comment-config" / "config.toml"
commented.parent.mkdir(parents=True, exist_ok=True)
commented.write_text("# [model_providers.openrouter]\n", encoding="utf-8")
check(
    "a commented-out provider header is not a provider block",
    agent_dispatch.has_provider_config(commented, "openrouter") is False
    and agent_dispatch.write_openrouter_config(commented) is True
    and agent_dispatch.has_provider_config(commented, "openrouter") is True,
    commented.read_text(encoding="utf-8"),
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

child = agent_dispatch.child_env("sk-or-test", WORK / "codex-home" / "config.toml")
check(
    "the child's CODEX_HOME is the folder of --config, so preflight and codex read one file",
    child["CODEX_HOME"] == str(WORK / "codex-home"),
    child["CODEX_HOME"],
)
check(
    "the child environment carries the exact stripped key",
    child[agent_dispatch.PRIMARY_ENV_VAR] == "sk-or-test",
    child.get(agent_dispatch.PRIMARY_ENV_VAR, ""),
)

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
clean_code, clean_out, _ = run_dispatch(quick, "clean")
check(
    "a clean answer exits 0 and reports no semantic finding",
    clean_code == 0 and "no semantic finding" in clean_out and newest_result().get("status") == "ok",
    clean_out[-300:],
)
high_code, high_out, _ = run_dispatch(quick, "high")
check(
    "a high-confidence finding blocks with exit 1",
    high_code == 1 and "BLOCKING" in high_out and newest_result().get("blocking") == 1,
    high_out[-300:],
)
hall_code, hall_out, _ = run_dispatch(quick, "hallucinated")
check(
    "a finding naming a file outside the diff is dropped, not blocking",
    hall_code == 0 and "dropped" in hall_out and "BLOCKING" not in hall_out,
    hall_out[-300:],
)



started = time.monotonic()
idle_code, idle_out, _ = run_dispatch(["--timeout", "20", "--idle-timeout", "0.8"], "hang")
idle_elapsed = time.monotonic() - started
check(
    "a silent hang is killed by the idle timeout",
    idle_code == 2 and "idle_timeout" in idle_out and idle_elapsed < 10,
    f"{idle_elapsed:.1f}s {idle_out[-200:]}",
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
    tree_code == 2 and "idle_timeout" in tree_out and tree_elapsed < 10
    and child_pid > 0 and not pid_alive(child_pid),
    f"{tree_elapsed:.1f}s pid={child_pid} {tree_out[-200:]}",
)

started = time.monotonic()
wall_code, wall_out, _ = run_dispatch(["--timeout", "1.5", "--idle-timeout", "20"], "chatty")
wall_elapsed = time.monotonic() - started
check(
    "a chatty loop is killed by the wall timeout",
    wall_code == 2 and "wall_timeout" in wall_out and wall_elapsed < 10,
    f"{wall_elapsed:.1f}s {wall_out[-200:]}",
)

started = time.monotonic()
prompt_code, prompt_out, _ = run_dispatch(["--timeout", "30", "--idle-timeout", "30"], "prompt")
prompt_elapsed = time.monotonic() - started
check(
    "an interactive prompt fails fast as permission_denied",
    prompt_code == 2 and "permission_denied" in prompt_out and prompt_elapsed < 10,
    f"{prompt_elapsed:.1f}s {prompt_out[-200:]}",
)

auth_code, auth_out, _ = run_dispatch(["--timeout", "30", "--idle-timeout", "30"], "auth")
check(
    "an auth failure fails fast as auth_required",
    auth_code == 2 and "auth_required" in auth_out,
    auth_out[-200:],
)

auth_key = "sk-or-SENTINEL-auth-error-with-extra-padding"
auth_key_code, auth_key_out, _ = run_dispatch(
    ["--timeout", "30", "--idle-timeout", "30"], "auth", {"OPENROUTER_API_KEY": auth_key}
)
auth_key_logs = sorted((WORK / "out").rglob("run.log"), key=lambda path: path.stat().st_mtime)
auth_key_log = auth_key_logs[-1].read_text(encoding="utf-8", errors="replace") if auth_key_logs else ""
check(
    "an abort with a key set still writes the held error line to run.log",
    auth_key_code == 2 and "auth_required" in auth_key_out
    and "401 Unauthorized: invalid api key" in auth_key_log and auth_key not in auth_key_log,
    auth_key_log[-200:],
)

started = time.monotonic()
steady_code, steady_out, _ = run_dispatch(["--timeout", "20", "--idle-timeout", "0.6"], "steady")
steady_elapsed = time.monotonic() - started
check(
    "an active run that outlasts the idle budget is not killed",
    steady_code == 0 and steady_elapsed > 1.2 and "no semantic finding" in steady_out,
    f"{steady_elapsed:.1f}s {steady_out[-200:]}",
)

echo_code, echo_out, _ = run_dispatch(quick, "echoed")
check(
    "an echoed diff line carrying a quota word is not a failure",
    echo_code == 0 and "rate_limited" not in echo_out,
    echo_out[-200:],
)

jsonl_code, jsonl_out, _ = run_dispatch(["--timeout", "20", "--idle-timeout", "20"], "jsonl_error")
check(
    "a JSONL error event fails fast as rate_limited",
    jsonl_code == 2 and "rate_limited" in jsonl_out,
    jsonl_out[-200:],
)

event_code, event_out, _ = run_dispatch(quick, "jsonl_echo")
check(
    "a normal JSONL event quoting a quota word is not a failure",
    event_code == 0 and "rate_limited" not in event_out,
    event_out[-200:],
)

prose_code, prose_out, _ = run_dispatch(quick, "prose")
check(
    "prose outside the JSON contract is invalid_output",
    prose_code == 2 and "invalid_output" in prose_out,
    prose_out[-200:],
)

started = time.monotonic()
raw_code, raw_out, _ = run_dispatch(["--timeout", "30", "--idle-timeout", "30"], "prompt_raw")
raw_elapsed = time.monotonic() - started
check(
    "a prompt with no trailing newline still fails fast as permission_denied",
    raw_code == 2 and "permission_denied" in raw_out and raw_elapsed < 10,
    f"{raw_elapsed:.1f}s {raw_out[-200:]}",
)

started = time.monotonic()
bracket_code, bracket_out, _ = run_dispatch(["--timeout", "30", "--idle-timeout", "30"], "prompt_bracket")
bracket_elapsed = time.monotonic() - started
check(
    "a bare [y/N] prompt is a prompt, not malformed JSON",
    bracket_code == 2 and "permission_denied" in bracket_out and bracket_elapsed < 10,
    f"{bracket_elapsed:.1f}s {bracket_out[-200:]}",
)

started = time.monotonic()
split_code, split_out, _ = run_dispatch(["--timeout", "20", "--idle-timeout", "20"], "jsonl_split")
split_elapsed = time.monotonic() - started
check(
    "a JSONL failure event split across reads is still rate_limited",
    split_code == 2 and "rate_limited" in split_out and split_elapsed < 10,
    f"{split_elapsed:.1f}s {split_out[-200:]}",
)

echo_secret = "sk-or-SENTINEL-echoed-by-the-cli"
echo_key_code, echo_key_out, _ = run_dispatch(quick, "echo_key", {"OPENROUTER_API_KEY": echo_secret})
echo_logs = sorted((WORK / "out").rglob("run.log"), key=lambda path: path.stat().st_mtime)
echo_log = echo_logs[-1].read_text(encoding="utf-8", errors="replace") if echo_logs else ""
check(
    "a key echoed by the reviewer CLI is redacted, even across two writes",
    echo_key_code == 0 and echo_secret not in echo_key_out and echo_secret not in echo_log and "[redacted]" in echo_log,
    echo_log[-200:],
)

long_code, long_out, _ = run_dispatch(quick, "echo_key_long", {"OPENROUTER_API_KEY": echo_secret})
long_logs = sorted((WORK / "out").rglob("run.log"), key=lambda path: path.stat().st_mtime)
long_log = long_logs[-1].read_text(encoding="utf-8", errors="replace") if long_logs else ""
check(
    "a key echoed in a first chunk longer than half the key is still redacted",
    long_code == 0 and echo_secret not in long_out and echo_secret not in long_log and "[redacted]" in long_log,
    long_log[-200:],
)
trimmed_key = "sk-or-SENTINEL-marked-key"
trim_code, trim_out, _ = run_dispatch(quick, "echo_trimmed_key", {"OPENROUTER_API_KEY": trimmed_key + "\r"})
trim_logs = sorted((WORK / "out").rglob("run.log"), key=lambda path: path.stat().st_mtime)
trim_log = trim_logs[-1].read_text(encoding="utf-8", errors="replace") if trim_logs else ""
check(
    "a raw env key with stray whitespace is stripped for both the child and the redactor",
    trim_code == 0 and trimmed_key not in trim_out and trimmed_key not in trim_log and "[redacted]" in trim_log,
    trim_log[-200:],
)

leak_code, leak_out, _ = run_dispatch(quick, "leaky_finding", {"OPENROUTER_API_KEY": echo_secret})
leak_files = [path.read_text(encoding="utf-8", errors="replace") for path in (WORK / "out").rglob("*") if path.is_file()]
check(
    "a key quoted inside a finding never reaches the report, the result or stdout",
    leak_code == 1 and echo_secret not in leak_out and not any(echo_secret in text for text in leak_files),
    leak_out[-200:],
)

started = time.monotonic()
eof_code, eof_out, _ = run_dispatch(["--timeout", "1", "--idle-timeout", "30"], "eof_hang")
eof_elapsed = time.monotonic() - started
check(
    "a child that keeps running after closing its output is still held to the wall budget",
    eof_code == 2 and "wall_timeout" in eof_out and eof_elapsed < 4,
    f"{eof_elapsed:.1f}s {eof_out[-200:]}",
)

input_code, input_out, _ = run_dispatch(quick + ["--spec", str(WORK / "absent-plan.md")], "clean")
check(
    "an unreadable --spec is missing_input instead of a silently empty spec",
    input_code == 2 and "missing_input" in input_out,
    input_out[-200:],
)

spawn_code, spawn_out, _ = run_dispatch(["--agent", "custom", "--cmd", "definitely-not-a-real-reviewer"], "clean")
check(
    "a reviewer binary that cannot spawn is missing_cli, not a traceback",
    spawn_code == 2 and "missing_cli" in spawn_out and newest_result().get("status") == "missing_cli",
    spawn_out[-200:],
)

malformed_code, malformed_out, _ = run_dispatch(["--cmd", '"unclosed'], "clean")
check(
    "a malformed --cmd is invalid_command with exit 2, not a traceback",
    malformed_code == 2 and "invalid_command" in malformed_out
    and newest_result().get("status") == "invalid_command",
    malformed_out[-200:],
)

git_out = io.StringIO()
with contextlib.redirect_stdout(git_out), contextlib.redirect_stderr(io.StringIO()):
    git_code = agent_dispatch.main(
        ["--agent", "custom", "--cmd", f'"{sys.executable}" "{STUB.as_posix()}" --out {{output}}',
         "--base", "definitely-not-a-git-ref", "--out-dir", str(WORK / "out")]
    )
check(
    "a git diff that fails is diff_failed, never a clean review",
    git_code == 2 and "diff_failed" in git_out.getvalue(),
    git_out.getvalue()[-200:],
)

missing_code, missing_out, _ = run_dispatch(
    ["--agent", "codex", "--codex", "definitely-not-a-real-codex-binary"], "clean"
)
check(
    "a missing codex binary is missing_cli",
    missing_code == 2 and "missing_cli" in missing_out,
    missing_out[-300:],
)

absent_config = WORK / "absent-config" / "config.toml"
config_code, config_out, _ = run_dispatch(
    ["--agent", "codex", "--codex", sys.executable, "--config", str(absent_config)],
    "clean",
    {"OPENROUTER_API_KEY": "sk-or-test"},
)
check(
    "a codex config without the provider block is config_missing",
    config_code == 2 and "config_missing" in config_out,
    config_out[-300:],
)

key_code, key_out, _ = run_dispatch(
    ["--agent", "codex", "--codex", sys.executable, "--config", str(config_path)], "clean"
)
check(
    "an unset API key is missing_api_key before any CLI spawn",
    key_code == 2 and "missing_api_key" in key_out,
    key_out[-300:],
)

secret = "sk-or-SENTINEL-value-never-printed"
secret_code, secret_out, _ = run_dispatch(quick, "clean", {"OPENROUTER_API_KEY": secret})
leaked = secret in secret_out or any(
    secret in path.read_text(encoding="utf-8", errors="replace")
    for path in (WORK / "out").rglob("*")
    if path.is_file()
)
check(
    "the API key never reaches stdout, the report, the result or the log",
    secret_code == 0 and not leaked,
    secret_out[-200:],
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

init_target = WORK / "init" / "config.toml"
init_out = io.StringIO()
with contextlib.redirect_stdout(init_out):
    init_code = agent_dispatch.main(["--init-config", "--config", str(init_target)])
check(
    "--init-config creates the file and exits 0",
    init_code == 0
    and "[model_providers.openrouter]" in init_target.read_text(encoding="utf-8"),
    init_out.getvalue(),
)


failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

