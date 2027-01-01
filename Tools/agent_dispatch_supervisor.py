#!/usr/bin/env python3
"""Subprocess supervision, redaction and watchdog logic for Tools/agent_dispatch.py.

    imported by agent_dispatch.py; not a standalone gate

Why this exists: the dispatcher spawns a live reviewer CLI, so the wall and idle watchdogs,
whole-tree kill, chunked secret redaction and failure-line classification live here, keeping
each new script under the 500-line ceiling while the contract stays testable.
"""

from __future__ import annotations

import codecs
import contextlib
import json
import os
import pathlib
import queue
import re
import signal
import subprocess
import threading
import time
from typing import BinaryIO, TextIO

MAX_SCAN_LINE_CHARS = 500
REDACTED = "[redacted]"
FAIL_EVENT_TYPES = ("error", "turn.failed")
DIFF_LINE_PREFIXES = ("diff --git", "+++ ", "--- ", "@@", "+", "-")
FAIL_PATTERNS: tuple[tuple[re.Pattern[str], str], ...] = (
    (re.compile(r"(?i)\[y/n\]|approve\?|allow (?:this )?tool|requires approval|permission denied"), "permission_denied"),
    (re.compile(r"(?i)401 unauthorized|invalid api key|not logged in|run [\w-]+ login|no api key"), "auth_required"),
    (re.compile(r"(?i)rate limit|insufficient credits|quota exceeded|\b429\b"), "rate_limited"),
)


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


def redact_tail(text: str, secret: str) -> str:
    """Redact the longest suffix of `text` that is a prefix of `secret`, so an abort never leaks it."""
    if not secret:
        return text
    for size in range(min(len(text), len(secret) - 1), 0, -1):
        if text.endswith(secret[:size]):
            return text[:-size] + REDACTED
    return text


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
            clean = (held + item).replace(secret, REDACTED) if secret else held + item
            held = clean[max(len(clean) - keep, 0):]
            log.write(clean[:len(clean) - len(held)])
            log.flush()
            pending += item
            *complete, pending = pending.split("\n")
            for segment in complete + [pending]:
                status = classify_line(segment)
                if status:
                    return status
    finally:
        log.write(redact_tail(held, secret))
        log.flush()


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
        try:
            status = watch_loop(events, log, wall_timeout, idle_timeout, secret)
            if status:
                kill_tree(process)
            try:
                returncode = process.wait(timeout=max(wall_timeout - (time.monotonic() - started), 0.0))
            except subprocess.TimeoutExpired:
                kill_tree(process)
                returncode = process.returncode or 1
                status = status or "wall_timeout"
        finally:
            if process.poll() is None:
                kill_tree(process)
    output = log_path.read_text(encoding="utf-8", errors="replace")
    if not status and returncode != 0:
        status = "crash"
    return status, returncode, output
