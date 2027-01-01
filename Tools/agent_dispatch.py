#!/usr/bin/env python3
"""Local agentic review dispatcher: hand a committed branch to a read-only reviewer CLI.

    python Tools/agent_dispatch.py                # codex exec + openai/gpt-6.2-sol over OpenRouter
    python Tools/agent_dispatch.py --visible      # also tail the live log in a Windows Terminal tab
    python Tools/agent_dispatch.py --init-config  # append the OpenRouter block to ~/.codex/config.toml

Supervises a read-only reviewer CLI: wall and idle budgets, fail-fast on a prompt or an auth error,
a killed process tree; prompt, schema, grounding and rendering come from `Tools/fresh_review.py`.
Setup: `npm install -g @openai/codex`, export `$env:OPENROUTER_API_KEY`, run `--init-config`.
Exit 0 no `high` finding, 1 a `high` finding, 2 the dispatch failed (status on the first line):
`missing_input`, `diff_failed`, `missing_cli`, `missing_api_key`, `config_missing`, `invalid_command`,
`auth_required`, `permission_denied`, `rate_limited`, `idle_timeout`, `wall_timeout`, `invalid_output`,
`crash`; `--agent custom --cmd '"{python}" cli.py --schema {schema} --out {output}'` runs another CLI.
"""

from __future__ import annotations

import argparse
import codecs
import contextlib
import json
import os
import pathlib
import queue
import re
import shlex
import shutil
import signal
import subprocess
import sys
import threading
import time
import types
from typing import BinaryIO, TextIO

DEFAULT_AGENT = "codex"
DEFAULT_MODEL = "openai/gpt-6.2-sol"
DEFAULT_PROVIDER = "openrouter"
DEFAULT_BASE = "origin/main"
DEFAULT_TIMEOUT = 180.0
DEFAULT_IDLE_TIMEOUT = 60.0
OUT_DIR = pathlib.Path("reports") / "dispatch"
CONFIG_FILE = pathlib.Path(os.environ.get("CODEX_HOME") or pathlib.Path.home() / ".codex") / "config.toml"
PRIMARY_ENV_VAR = "OPENROUTER_API_KEY"
FALLBACK_ENV_VAR = "FRESH_REVIEW_API_KEY"
MODEL_ENV = "AGENT_DISPATCH_MODEL"
PROVIDER_ENV = "AGENT_DISPATCH_PROVIDER"
DISPATCH_EXIT_FAILURE = 2
DISPATCH_EXIT_BLOCKING = 1
MAX_SCAN_LINE_CHARS = 500
PROVIDER_HEADER = "[model_providers.{provider}]"
REDACTED = "[redacted]"
FAIL_EVENT_TYPES = ("error", "turn.failed")
DIFF_LINE_PREFIXES = ("diff --git", "+++ ", "--- ", "@@", "+", "-")
FAIL_PATTERNS: tuple[tuple[re.Pattern[str], str], ...] = (
    (re.compile(r"(?i)\[y/n\]|approve\?|allow (?:this )?tool|requires approval|permission denied"), "permission_denied"),
    (re.compile(r"(?i)401 unauthorized|invalid api key|not logged in|run [\w-]+ login|no api key"), "auth_required"),
    (re.compile(r"(?i)rate limit|insufficient credits|quota exceeded|\b429\b"), "rate_limited"),
)


def fresh_review_module() -> types.ModuleType:
    """`Tools/fresh_review.py` imported beside this script: one schema, parser and renderer."""
    here = str(pathlib.Path(__file__).resolve().parent)
    if here not in sys.path:
        sys.path.insert(0, here)
    import fresh_review

    return fresh_review


def persisted_windows_path() -> list[str]:
    """The Machine and User PATH a fresh terminal inherits, read from the registry."""
    if os.name != "nt":
        return []
    import winreg

    entries: list[str] = []
    locations = ((winreg.HKEY_LOCAL_MACHINE, r"SYSTEM\CurrentControlSet\Control\Session Manager\Environment"),
                 (winreg.HKEY_CURRENT_USER, "Environment"))
    for root, subkey in locations:
        try:
            with winreg.OpenKey(root, subkey) as key:
                value, _ = winreg.QueryValueEx(key, "Path")
        except OSError:
            continue
        if isinstance(value, str):
            entries.extend(os.path.expandvars(entry) for entry in value.split(";") if entry.strip())
    return entries


def search_path() -> str:
    """Inherited PATH plus the persisted one, so a stripped harness PATH still finds codex."""
    seen: set[str] = set()
    merged: list[str] = []
    inherited = [part for part in os.environ.get("PATH", "").split(os.pathsep) if part]
    for entry in inherited + persisted_windows_path():
        key = entry.strip().lower()
        if not key or key in seen:
            continue
        seen.add(key)
        merged.append(entry)
    return os.pathsep.join(merged)


def api_key() -> str:
    """The OpenRouter key from the environment: OPENROUTER_API_KEY, else FRESH_REVIEW_API_KEY."""
    return (os.environ.get(PRIMARY_ENV_VAR) or "").strip() or (os.environ.get(FALLBACK_ENV_VAR) or "").strip()


def child_env(key: str, config: pathlib.Path) -> dict[str, str]:
    """Environment for the child: merged PATH, the OpenRouter key and CODEX_HOME at --config's folder."""
    env = dict(os.environ)
    env["PATH"] = search_path()
    env["CODEX_HOME"] = str(config.parent)
    env[PRIMARY_ENV_VAR] = key
    return env


def openrouter_config_text() -> str:
    """The `[model_providers.openrouter]` block Codex reads from its user-level config.toml."""
    command, args = ('powershell', '["-NoProfile", "-Command", "Write-Output $env:OPENROUTER_API_KEY"]') if os.name == "nt" else ('sh', '["-c", "echo $OPENROUTER_API_KEY"]')
    head = ("\n[model_providers.openrouter]\n" + 'name = "OpenRouter"\n' + 'base_url = "https://openrouter.ai/api/v1"\n'
            + 'wire_api = "responses"\n' + "\n[model_providers.openrouter.auth]\n")
    return head + f'command = "{command}"\nargs = {args}\n'


def has_provider_section(text: str, provider: str) -> bool:
    """Whether the config text declares a live `[model_providers.<provider>]` table, not a comment."""
    return any(line.split("#", 1)[0].strip() == PROVIDER_HEADER.format(provider=provider) for line in text.splitlines())


def write_openrouter_config(path: pathlib.Path) -> bool:
    """Append the OpenRouter provider block; False when the file already declares it."""
    existing = path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""
    if has_provider_section(existing, "openrouter"):
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    separator = "" if not existing or existing.endswith("\n") else "\n"
    path.write_text(existing + separator + openrouter_config_text(), encoding="utf-8")
    return True


def has_provider_config(path: pathlib.Path, provider: str) -> bool:
    """Whether `path` declares `[model_providers.<provider>]`."""
    return path.is_file() and has_provider_section(path.read_text(encoding="utf-8", errors="replace"), provider)


def codex_command(binary: str, model: str, provider: str, schema_path: pathlib.Path, output_path: pathlib.Path) -> list[str]:
    """The non-interactive, read-only Codex invocation with a strict JSON answer file."""
    return [binary, "exec", "--sandbox", "read-only", "--ephemeral", "--json", "-m", model,
            "-c", f'model_provider="{provider}"', "-c", 'approval_policy="never"',
            "--output-schema", str(schema_path), "--output-last-message", str(output_path), "-"]


def custom_command(template: str, schema_path: pathlib.Path, output_path: pathlib.Path) -> list[str]:
    """A `--cmd` template split for the host shell, with the python, schema and answer placeholders filled."""
    fills = {"{python}": sys.executable, "{schema}": str(schema_path), "{output}": str(output_path)}
    command: list[str] = []
    for raw in shlex.split(template, posix=os.name != "nt"):
        token = raw
        for name, value in fills.items():
            token = token.replace(name, value)
        command.append(token.strip('"') if os.name == "nt" else token)
    return command


def build_prompt(fresh_review: types.ModuleType, title: str, spec: str, review: str, diff: str) -> str:
    """The reviewer contract, a read-only workspace note, and the diff bundle from fresh_review."""
    workspace = (
        "## Workspace access\n"
        "You are running in read-only mode inside the repository checkout.\n"
        "You may read any file, inspect callers, docs under Docs/map/ and the tests to verify a\n"
        "claim before reporting it. Do not modify any file.\n"
        "Your final message must be the JSON answer only, with no prose around it.\n"
    )
    return "\n\n".join([fresh_review.system_prompt(), workspace, fresh_review.user_prompt(title, spec, review, diff)])


def match_fail(text: str) -> str:
    """The failure status for one message naming a prompt, an auth or a quota error."""
    for pattern, status in FAIL_PATTERNS:
        if pattern.search(text):
            return status
    return ""


def event_message(payload: dict[str, object]) -> str:
    """The message of a JSONL failure event; "" for any other event, whose text is never judged."""
    if str(payload.get("type") or "") not in FAIL_EVENT_TYPES:
        return ""
    error = payload.get("error")
    if isinstance(error, dict):
        return str(error.get("message") or error.get("type") or "")
    return str(payload.get("message") or error or "")


def classify_line(line: str) -> str:
    """A failure status when a line is a JSONL failure event, a prompt, an auth or a quota error."""
    stripped = line.strip()
    if not stripped or stripped.startswith(DIFF_LINE_PREFIXES):
        return ""
    if stripped[:1] in ("{", "["):
        try:
            payload = json.loads(stripped)
        except ValueError:
            return "" if stripped.startswith('{"') else match_fail(stripped)
        return match_fail(event_message(payload)) if isinstance(payload, dict) else ""
    if len(stripped) > MAX_SCAN_LINE_CHARS:
        return ""
    return match_fail(stripped)


def kill_tree(process: subprocess.Popen[bytes]) -> None:
    """Kill the child and every descendant it spawned, on Windows and POSIX alike."""
    if os.name == "nt":
        subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], check=False,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass
    with contextlib.suppress(subprocess.TimeoutExpired):
        process.wait(timeout=5)


def feed_stdin(stream: BinaryIO, payload: bytes) -> None:
    """Write the prompt to the child's stdin and close it without blocking the watchdog."""
    try:
        stream.write(payload)
        stream.flush()
        stream.close()
    except OSError:
        pass


def drain(stream: BinaryIO, events: queue.Queue[str | None]) -> None:
    """Push every output chunk the moment it lands, then a None sentinel at end of stream."""
    decoder = codecs.getincrementaldecoder("utf-8")(errors="replace")
    while True:
        chunk = stream.read1(4096)
        if not chunk:
            break
        events.put(decoder.decode(chunk))
    events.put(decoder.decode(b"", final=True))
    events.put(None)


def watch_loop(events: queue.Queue[str | None], log: TextIO, wall_timeout: float, idle_timeout: float, secret: str = "") -> str:
    """Announce a failure status when the wall or idle budget runs out or a prompt appears."""
    start = time.monotonic()
    last_output = start
    pending = held = ""
    keep = len(secret) - 1 if secret else 0
    try:
        while True:
            now = time.monotonic()
            if now - start >= wall_timeout:
                return "wall_timeout"
            idle_left = idle_timeout - (now - last_output)
            if idle_left <= 0:
                return "idle_timeout"
            try:
                item = events.get(timeout=min(idle_left, wall_timeout - (now - start), 0.2))
            except queue.Empty:
                continue
            if item is None:
                return ""
            last_output = time.monotonic()
            window = held + item
            clean = window.replace(secret, REDACTED) if secret else window
            cut = max(len(clean) - keep, 0)
            held = clean[cut:]
            log.write(clean[:cut])
            log.flush()
            pending += item
            *complete, pending = pending.split("\n")
            for segment in complete + [pending]:
                status = classify_line(segment)
                if status:
                    return status
    finally:
        if held:
            log.write(held)
            log.flush()


def launch_visible(log_path: pathlib.Path) -> bool:
    """Open a Windows Terminal tab tailing the live log; False when no terminal is available."""
    terminal = shutil.which("wt", path=search_path())
    tail = ["pwsh", "-NoExit", "-Command", f"Get-Content -LiteralPath '{log_path.resolve().as_posix()}' -Wait"]
    try:
        subprocess.Popen([terminal, "-w", "0", "new-tab"] + tail, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, TypeError):
        return False
    return bool(terminal)


def run_watched(command: list[str], prompt: str, env: dict[str, str], log_path: pathlib.Path,
                wall_timeout: float, idle_timeout: float, secret: str = "") -> tuple[str, int, str]:
    """(failure status or "", return code, captured output) for one supervised run."""
    events: queue.Queue[str | None] = queue.Queue()
    with log_path.open("w", encoding="utf-8", errors="replace") as log:
        try:
            process = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                       stderr=subprocess.STDOUT, env=env, start_new_session=os.name != "nt")
        except OSError as error:
            log.write(f"{error}\n")
            return "missing_cli", 127, ""
        if process.stdin is None or process.stdout is None:
            raise RuntimeError("piped stdio unavailable")
        started = time.monotonic()
        for thread in (threading.Thread(target=feed_stdin, args=(process.stdin, prompt.encode("utf-8")), daemon=True),
                       threading.Thread(target=drain, args=(process.stdout, events), daemon=True)):
            thread.start()
        status = watch_loop(events, log, wall_timeout, idle_timeout, secret)
        if status:
            kill_tree(process)
        try:
            returncode = process.wait(timeout=max(wall_timeout - (time.monotonic() - started), 0.0))
        except subprocess.TimeoutExpired:
            kill_tree(process)
            returncode = process.returncode or 1
            status = status or "wall_timeout"
    output = log_path.read_text(encoding="utf-8", errors="replace")
    if not status and returncode != 0:
        status = "crash"
    return status, returncode, output


def collect_diff(base: str, staged: bool, diff_file: pathlib.Path | None) -> str | None:
    """The unified diff to review: an explicit file, the index, or `base...HEAD`; None when git fails."""
    if diff_file is not None:
        return diff_file.read_text(encoding="utf-8", errors="replace")
    args = ["git", "diff", "--cached"] if staged else ["git", "diff", f"{base}...HEAD"]
    completed = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", check=False)
    if completed.returncode != 0:
        print(f"error: {' '.join(args)} failed: {completed.stderr.strip()}", file=sys.stderr)
        return None
    return completed.stdout


def read_optional(path: pathlib.Path | None) -> str:
    """The file's text, or "" when the path is unset or absent."""
    if path is None or not path.is_file():
        return ""
    return path.read_text(encoding="utf-8", errors="replace")


def read_input(path: pathlib.Path | None) -> str:
    """The file's text; an omitted option is empty, a supplied path that cannot be read raises."""
    return "" if path is None else path.read_text(encoding="utf-8", errors="replace")


def describe_grounding(dropped: list[str], downgraded: int) -> list[str]:
    """Notes naming what grounding removed or weakened instead of hiding it."""
    notes = [f"{len(dropped)} finding(s) named a file outside the diff and were dropped"] if dropped else []
    if downgraded:
        notes.append(f"{downgraded} high-confidence finding(s) without evidence or a file were downgraded to advisory")
    return notes


def finish_failure(status: str, detail: str, args: argparse.Namespace, model: str, paths: dict[str, pathlib.Path]) -> int:
    """Write the failure result JSON, print one verdict line, and return the dispatch failure code."""
    log_path, result_path = paths["log"], paths["result"]
    if not log_path.exists():
        log_path.write_text("", encoding="utf-8")
    payload = {"status": status, "agent": args.agent, "model": model, "detail": detail, "findings": 0, "blocking": 0,
               "log_path": str(log_path), "exit_code": DISPATCH_EXIT_FAILURE}
    result_path.write_text(json.dumps(payload, indent=2), encoding="utf-8")
    print(f"agent_dispatch: {status} - {detail}")
    print(f"log: {log_path}")
    return DISPATCH_EXIT_FAILURE


def write_success(result_path: pathlib.Path, findings: list[dict[str, object]], blockers: list[dict[str, object]],
                  paths: dict[str, pathlib.Path], model: str, agent: str, duration: float, exit_code: int) -> None:
    """The structured verdict a caller reads instead of parsing the markdown report."""
    payload = {"status": "ok", "agent": agent, "model": model, "duration_sec": round(duration, 1), "findings": len(findings),
               "blocking": len(blockers), "exit_code": exit_code, "log_path": str(paths["log"]),
               "report_path": str(paths["report"]), "items": findings}
    result_path.write_text(json.dumps(payload, indent=2), encoding="utf-8")


def preflight_codex(binary_name: str, provider: str, config: pathlib.Path, key: str) -> tuple[str, str]:
    """("", binary path) when Codex can run, else (failure status, one-line reason)."""
    binary = shutil.which(binary_name, path=search_path())
    if not binary:
        return "missing_cli", f"`{binary_name}` not on PATH; install it with `npm install -g @openai/codex`"
    if not has_provider_config(config, provider):
        return "config_missing", f"{config} has no [model_providers.{provider}] block; run `--init-config`"
    if not key:
        return "missing_api_key", f"set {PRIMARY_ENV_VAR} (or {FALLBACK_ENV_VAR}); the key is never stored or printed"
    return "", binary


def build_command(args: argparse.Namespace, model: str, provider: str, schema_path: pathlib.Path,
                  answer_path: pathlib.Path, key: str) -> tuple[list[str], tuple[str, str]]:
    """The reviewer command and a (status, reason) failure pair; ("", "") means ready."""
    if args.agent == "custom":
        if not args.cmd.strip():
            return [], ("missing_cli", "`--agent custom` needs `--cmd` carrying {python}, {schema} and {output}")
        try:
            return custom_command(args.cmd, schema_path, answer_path), ("", "")
        except ValueError as error:
            return [], ("invalid_command", f"cannot parse `--cmd`: {error}")
    status, detail = preflight_codex(args.codex or "codex", provider, args.config, key)
    if status:
        return [], (status, detail)
    return codex_command(detail, model, provider, schema_path, answer_path), ("", "")


def build_parser() -> argparse.ArgumentParser:
    """The command line: branch base, agent adapter, model, budgets and the init helper."""
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--agent", choices=("codex", "custom"), default=DEFAULT_AGENT, help="Reviewer CLI adapter (default: codex).")
    parser.add_argument("--base", default=DEFAULT_BASE, help="Git ref the branch diff is taken against.")
    parser.add_argument("--staged", action="store_true", help="Review the staged index instead of base...HEAD.")
    parser.add_argument("--diff", type=pathlib.Path, default=None, help="Unified diff file to review.")
    parser.add_argument("--spec", type=pathlib.Path, default=None, help="Spec or PLAN file the diff is judged against.")
    parser.add_argument("--review", type=pathlib.Path, default=None, help="Second-pass review markdown (Tools/review_diff.gd output).")
    parser.add_argument("--model", default="", help=f"Model id (default: {MODEL_ENV} or {DEFAULT_MODEL}).")
    parser.add_argument("--provider", default="", help=f"Codex provider id (default: {PROVIDER_ENV} or {DEFAULT_PROVIDER}).")
    parser.add_argument("--cmd", default="", help="Command template for --agent custom; {python}, {schema} and {output} are filled.")
    parser.add_argument("--codex", default="", help="Codex binary name or path (default: codex on PATH).")
    parser.add_argument("--config", type=pathlib.Path, default=CONFIG_FILE, help="Codex user config.toml path.")
    parser.add_argument("--out-dir", type=pathlib.Path, default=OUT_DIR, help="Output folder for reports, results and logs.")
    parser.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT, help="Wall-clock budget in seconds.")
    parser.add_argument("--idle-timeout", type=float, default=DEFAULT_IDLE_TIMEOUT, help="Abort after this many silent seconds.")
    parser.add_argument("--visible", action="store_true", help="Tail the live log in a Windows Terminal tab.")
    parser.add_argument("--init-config", action="store_true", help="Append the OpenRouter block to the Codex config and exit.")
    return parser


def main(argv: list[str] | None = None) -> int:
    """Dispatch one review: preflight, supervise the CLI, grade and render the answer."""
    args = build_parser().parse_args(argv)
    if args.init_config:
        created = write_openrouter_config(args.config)
        print(f"{'appended' if created else 'already present'}: {args.config}")
        return 0
    fresh_review = fresh_review_module()
    model = args.model or os.environ.get(MODEL_ENV, "").strip() or DEFAULT_MODEL
    provider = args.provider or os.environ.get(PROVIDER_ENV, "").strip() or DEFAULT_PROVIDER
    stem = args.out_dir / time.strftime("%Y%m%d_%H%M%S")
    run_dir, suffix = stem / args.agent, 2
    while run_dir.exists():
        run_dir, suffix = stem / f"{args.agent}-{suffix}", suffix + 1
    run_dir.mkdir(parents=True)
    paths = {name: run_dir / filename for name, filename in (
        ("log", "run.log"), ("report", "review.md"), ("schema", "answer.schema.json"),
        ("answer", "answer.json"), ("result", "result.json"))}
    try:
        diff_text = collect_diff(args.base, args.staged, args.diff)
        spec, review = read_input(args.spec), read_input(args.review)
    except OSError as error:
        return finish_failure("missing_input", f"cannot read {error.filename or 'an input file'}", args, model, paths)
    if diff_text is None:
        return finish_failure("diff_failed", "the git diff command failed; its error is on stderr above", args, model, paths)
    if not diff_text.strip():
        print("agent_dispatch: no diff to review")
        return 0
    paths["schema"].write_text(json.dumps(fresh_review.ANSWER_SCHEMA, indent=2), encoding="utf-8")
    key = api_key()
    command, (status, detail) = build_command(args, model, provider, paths["schema"], paths["answer"], key)
    if status:
        return finish_failure(status, detail, args, model, paths)
    prompt = build_prompt(fresh_review, args.base, spec, review, diff_text)
    if args.visible:
        paths["log"].write_text("", encoding="utf-8")
        if not launch_visible(paths["log"]):
            print("agent_dispatch: no Windows Terminal (wt) found; continuing headless", file=sys.stderr)
    started = time.monotonic()
    status, returncode, output = run_watched(command, prompt, child_env(key, args.config), paths["log"],
                                             args.timeout, args.idle_timeout, key)
    duration = time.monotonic() - started
    if status:
        reason = f"the reviewer CLI stopped after {duration:.1f}s with status {status} (exit {returncode})"
        return finish_failure(status, reason, args, model, paths)
    answer = read_optional(paths["answer"]) or output
    if key:
        answer = answer.replace(key, REDACTED)
        if paths["answer"].is_file():
            paths["answer"].write_text(answer, encoding="utf-8")
    findings, readable = fresh_review.extract_findings(answer)
    if not readable:
        reason = f"the answer after {duration:.1f}s was outside the JSON contract; see the log"
        return finish_failure("invalid_output", reason, args, model, paths)
    kept, dropped, downgraded = fresh_review.ground_findings(findings, diff_text)
    notes = describe_grounding(dropped, downgraded)
    report = fresh_review.render(model, kept, notes=notes, usage=f"_Dispatched via `{args.agent}` in {duration:.1f}s._")
    paths["report"].write_text(report, encoding="utf-8")
    blockers = fresh_review.blocking(kept)
    exit_code = DISPATCH_EXIT_BLOCKING if blockers else 0
    write_success(paths["result"], kept, blockers, paths, model, args.agent, duration, exit_code)
    print(report)
    print(f"report: {paths['report']}")
    print(f"log: {paths['log']}")
    return exit_code


if __name__ == "__main__":
    sys.exit(main())

