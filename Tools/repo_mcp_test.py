#!/usr/bin/env python3
"""Regression suite for Tools/repo_mcp.py - the stdio server a coding client launches.

    python Tools/repo_mcp_test.py

Why this exists: this server is the one tool in `Tools/` whose output is not read by a human
first. A protocol mistake does not print a wrong answer - the client either hangs waiting for a
reply it never gets, or desynchronises on a stray line, and the session that loses its tool calls
looks exactly like a session whose model stopped working. So the framing, the notification rule,
the error envelopes and the result cap are pinned here, each against the failure that would
otherwise be invisible.

The protocol cases drive the real process over stdin/stdout, the way the client does, rather than
calling `handle_message` - a suite that imports the handler would pin a copy of the framing
instead of the transport. The handler cases use `--root` against a scratch tree, so no case needs
this repository's generated `Docs/` index or the engine.
"""

from __future__ import annotations

import datetime
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import types

import compare_snapshots
import session_health

SCRIPT = pathlib.Path(__file__).with_name("repo_mcp.py")
WORK = pathlib.Path(tempfile.mkdtemp(prefix="repo-mcp-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def execute(arguments: list[str], stdin: str = "") -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(SCRIPT), *arguments],
        input=stdin,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )


def session(messages: list[dict[str, object]], root: pathlib.Path) -> list[dict[str, object]]:
    """One server lifetime: every message written, stdin closed, every reply parsed back."""
    payload = "".join(json.dumps(message) + "\n" for message in messages)
    completed = execute(["--root", str(root)], stdin=payload)
    replies: list[dict[str, object]] = []
    for line in completed.stdout.splitlines():
        if line.strip():
            replies.append(json.loads(line))
    check(
        "the server wrote only JSON-RPC on stdout",
        len(replies) == len([line for line in completed.stdout.splitlines() if line.strip()]),
        completed.stdout,
    )
    return replies


# ------------------------------------------------------------------ the advertised registry
listing = execute(["--list-tools"])
registry: dict[str, object] = {}
try:
    registry = json.loads(listing.stdout)
except json.JSONDecodeError:
    registry = {}
tools = registry.get("tools") if isinstance(registry, dict) else None
entries = tools if isinstance(tools, list) else []
check("--list-tools answers with a parseable registry", bool(entries), listing.stderr)
names = [entry.get("name") for entry in entries if isinstance(entry, dict)]
check("the registry advertises every tool exactly once", len(set(names)) == len(entries), str(names))
check("every tool carries a description a caller can choose on",
      all(str(entry.get("description", "")).strip() for entry in entries if isinstance(entry, dict)))
schemas_ok = True
for entry in entries:
    if not isinstance(entry, dict):
        schemas_ok = False
        continue
    schema = entry.get("inputSchema")
    schemas_ok = schemas_ok and isinstance(schema, dict) and schema.get("type") == "object"
    schemas_ok = schemas_ok and isinstance(schema.get("properties"), dict) and isinstance(schema.get("required"), list)
    # The schema is the contract the client validates against: a required key that is not a
    # declared property is a tool the model can never call.
    schemas_ok = schemas_ok and all(key in schema["properties"] for key in schema["required"])
check("every inputSchema is an object whose required keys are declared", schemas_ok, str(entries))

# `repo_verify_edits` is the one tool in the registry that writes to the working tree, so its opt-out
# belongs in the schema the client validates against: a key the schema does not declare is one a
# model cannot send, and a turn that must not touch the tree would have no way to say so.
by_name = {str(entry.get("name")): entry for entry in entries if isinstance(entry, dict)}
verify_schema = by_name.get("repo_verify_edits", {}).get("inputSchema", {})
verify_props = verify_schema.get("properties", {}) if isinstance(verify_schema, dict) else {}
check("repo_verify_edits declares its autofix opt-out in the schema, not only in the handler",
      isinstance(verify_props, dict) and {"run_tests", "autofix"} <= set(verify_props),
      json.dumps(verify_props)[:300])

# The summary check's two sources are equally reachable, so neither may be required: a schema that
# still demanded `summary` would make the transcript path uncallable from a client, which is the
# single-session case it exists for.
summary_schema = by_name.get("repo_verify_summary", {}).get("inputSchema", {})
summary_props = summary_schema.get("properties", {}) if isinstance(summary_schema, dict) else {}
summary_required = summary_schema.get("required", []) if isinstance(summary_schema, dict) else []
check("repo_verify_summary asks for no required key, so the transcript source is callable",
      isinstance(summary_props, dict) and not summary_required, json.dumps(summary_required))
check("...and declares the task_dir that names which transcript to read",
      isinstance(summary_props, dict) and {"summary", "task_dir"} <= set(summary_props),
      json.dumps(summary_props)[:300])

# The server spawns quick_check, the sweep and the suites, and each of them resolves `python` from
# PATH. A client launches the server with its own launcher's PATH, which need not contain the
# interpreter running the server - and the cost of that gap is a red verdict reading "python not
# found" over a tree where every tool runs. The child environment puts it first, no configuration.
sys.path.insert(0, str(SCRIPT.parent))
import repo_mcp  # noqa: E402  - imported after the path is set up, on purpose

child_path = repo_mcp.child_environment().get("PATH", "")
check("a child shell resolves the interpreter that runs this server, even when PATH lacks it",
      child_path.split(os.pathsep)[0] == str(pathlib.Path(sys.executable).parent),
      child_path[:300])

# The same gap hides the other tools: a launcher started before `godot`, `node` or `deno` was
# installed hands every child a PATH without them, so `repo_bg_run` reads its own sweep as a missing
# tool over a host where the tool runs. The host's persisted PATH is what a new terminal would get.
child_parts = [part.lower() for part in child_path.split(os.pathsep) if part]
persisted = repo_mcp.windows_path_entries()
check("a tool the launcher's own PATH never heard of still reaches the child shell",
      all(entry.lower() in child_parts for entry in persisted),
      str([entry for entry in persisted if entry.lower() not in child_parts])[:300])
check("...read from the host's registry on Windows, and empty where there is no such registry",
      bool(persisted) if sys.platform == "win32" else persisted == [], str(persisted[:3]))
repeated = repo_mcp.ordered_path(["C:/tools", "c:/tools", "", "C:/other"])
check("a PATH is collapsed to its first spelling of each directory",
      repeated == (["C:/tools", "C:/other"] if sys.platform == "win32"
                   else ["C:/tools", "c:/tools", "C:/other"]), str(repeated))

# WHY: the Cline host hands PATHEXT=.CPL and no ComSpec, so Get-Command searched one extension.
stripped_child = repo_mcp.repaired_executable_resolution({"PATH": "C:/tools", "PATHEXT": ".CPL"})
stripped_extensions = stripped_child.get("PATHEXT", "").upper().split(";")
check("a child shell can still resolve an `.exe` when the launcher truncated PATHEXT",
      {".EXE", ".BAT", ".CMD"} <= set(stripped_extensions), stripped_child.get("PATHEXT", ""))
check("...keeping the extension the launcher did hand it, first",
      stripped_extensions[:1] == [".CPL"], stripped_child.get("PATHEXT", ""))
check("...and can still run a `.cmd` shim when the launcher dropped ComSpec",
      stripped_child.get("COMSPEC", "").lower().endswith("system32\\cmd.exe"),
      stripped_child.get("COMSPEC", ""))
kept_comspec = repo_mcp.repaired_executable_resolution({"ComSpec": "D:\\shell\\cmd.exe"})
check("...never overriding a ComSpec the launcher did set",
      kept_comspec.get("COMSPEC") == "D:\\shell\\cmd.exe", str(kept_comspec.get("COMSPEC")))
pathext_keys = [key for key in repo_mcp.child_environment() if key.upper() == "PATHEXT"]
check("...with one PATHEXT key in the environment, whatever spelling the host used",
      len(pathext_keys) <= 1 and (not pathext_keys or pathext_keys[0] == "PATHEXT"), str(pathext_keys))

# A client reads these hints to decide what it may auto-approve and what it must not repeat, so a
# tool that omits them is one every call has to ask about.
annotated = {
    str(entry.get("name")): entry.get("annotations")
    for entry in entries
    if isinstance(entry, dict)
}
check("every tool advertises its MCP annotations",
      all(
          isinstance(block, dict)
          and {"title", "readOnlyHint", "destructiveHint", "idempotentHint", "openWorldHint"} <= set(block)
          for block in annotated.values()
      ),
      json.dumps(annotated)[:400])
check("...marking the read-only calls as safe to approve in advance",
      all(
          annotated[name].get("readOnlyHint") is True  # type: ignore[union-attr]
          for name in ("repo_context", "repo_hydrate", "repo_refs", "repo_read_symbol",
                       "repo_gate_ledger", "repo_diff_summary", "repo_log_tail")
      ),
      json.dumps(annotated.get("repo_context"))[:300])
check("...and the one destructive, non-idempotent tool as exactly that",
      annotated["repo_task_progress"].get("destructiveHint") is True  # type: ignore[union-attr]
      and annotated["repo_task_progress"].get("idempotentHint") is False,  # type: ignore[union-attr]
      json.dumps(annotated.get("repo_task_progress"))[:300])
check("...with no tool claiming open-world access, because none reaches the network",
      all(block.get("openWorldHint") is False for block in annotated.values() if isinstance(block, dict)),
      "")

# The runbook is where a client's reader learns which names to auto-approve, and it drifts
# silently when a tool lands: a name the table never mentions is a call the reader cannot choose.
runbook = SCRIPT.parent.parent / ".agents" / "runbooks" / "repo-mcp.md"
runbook_text = runbook.read_text(encoding="utf-8") if runbook.is_file() else ""
check("the runbook documents every advertised tool",
      bool(names) and all(f"`{name}`" in runbook_text for name in names), str(names))
# Both directions, because the count on its own is a number someone has to remember to bump: the
# table is the reader's list and the registry is the client's, so a tool in one and not the other is
# either a call with no documented row or a row documenting a tool that no longer exists.
documented = set(re.findall(r"^\|\s*`(repo_[a-z_]+)`\s*\|", runbook_text, re.MULTILINE))
check("...and the runbook's call table holds exactly the advertised tools, both ways",
      bool(documented) and documented == set(names),
      f"table {sorted(documented)} vs registry {sorted(set(names))}")
approvals = re.findall(r'"(repo_[a-z_]+)"', re.split(r"^## The\b.*\bcalls$", runbook_text, flags=re.MULTILINE)[0])
check("...and the autoApprove example it prints names advertised tools, not renamed ones",
      bool(approvals) and all(name in names for name in approvals), str(approvals))
check("...including the read-only tools a retro and a commit reach for",
      {"repo_diff_summary", "repo_diagnostics", "repo_log_tail"} <= set(approvals),
      str(approvals))

# WHY: the live card reprints only when the verdict changed, and a JSON caller must never get prose.
class _StubHealth(types.ModuleType):
    def __init__(self) -> None:
        super().__init__("session_health")
        self.lines: list[str] = []
        self.document: dict[str, object] = {}
        self.unreadable = False
        # WHY: the real thresholding function is the subject, so the stub carries it rather than a copy.
        self.live_signature = session_health.live_signature
        # WHY: live_guard keys on the real marker, so the stub answers with the same constant.
        self.UNREADABLE = session_health.UNREADABLE

    def report(self, root: object, limit: int = 8, live: bool = False) -> tuple[list[str], dict[str, object]]:  # noqa: ARG002
        if self.unreadable:
            return [], {self.UNREADABLE: "unreadable"}
        return list(self.lines), dict(self.document)


def drive_guard(stub: _StubHealth, root: pathlib.Path) -> str:
    saved = sys.modules.get("session_health")
    sys.modules["session_health"] = stub
    try:
        return repo_mcp.live_guard(root)
    finally:
        if saved is not None:
            sys.modules["session_health"] = saved
        else:
            sys.modules.pop("session_health", None)


saved_interval = repo_mcp.LIVE_GUARD_INTERVAL
saved_state = {key: dict(value) for key, value in repo_mcp._GUARD_STATE.items()}
repo_mcp.LIVE_GUARD_INTERVAL = 0.0
repo_mcp._GUARD_STATE.clear()
try:
    stub = _StubHealth()
    stub.lines = ["loop-guard: 3 compaction(s) in 120 messages - compress"]
    stub.document = {"compactions": 3, "total_cost": 2.10, "provider_cache_misses": 0,
                     "identical_streak": 0, "error_streak": 0, "opened": {}, "summary_claim": ""}
    check("the live guard prints a looping session's card",
          "## Session health (live)" in drive_guard(stub, WORK), "")
    stub.lines = ["loop-guard: 3 compaction(s) in 167 messages - compress"]
    stub.document = {"compactions": 3, "total_cost": 2.18, "provider_cache_misses": 0,
                     "identical_streak": 0, "error_streak": 0, "opened": {}, "summary_claim": ""}
    check("...and does not reprint it when only the message count and pennies moved",
          drive_guard(stub, WORK) == "", "reprinted")
    stub.document = {**stub.document, "compactions": 4}
    check("...but a genuinely new verdict reprints", "## Session health (live)" in drive_guard(stub, WORK), "")
    repo_mcp._GUARD_STATE.clear()
    other_root = WORK / "guard-other"
    other_root.mkdir(parents=True, exist_ok=True)
    stub.lines = ["loop-guard: 3 compaction(s) in 5 messages - compress"]
    stub.document = {"compactions": 3, "total_cost": 2.10, "provider_cache_misses": 0,
                     "identical_streak": 0, "error_streak": 0, "opened": {}, "summary_claim": ""}
    both = bool(drive_guard(stub, WORK)) and bool(drive_guard(stub, other_root))
    check("each checkout keeps its own guard state, so one root cannot mute another", both, "")
finally:
    repo_mcp.LIVE_GUARD_INTERVAL = saved_interval
    repo_mcp._GUARD_STATE.clear()
    repo_mcp._GUARD_STATE.update(saved_state)

# WHY: report() returns an unreadable marker (not an exception), so the guard reads it first.
transient_interval = repo_mcp.LIVE_GUARD_INTERVAL
transient_state = {key: dict(value) for key, value in repo_mcp._GUARD_STATE.items()}
repo_mcp.LIVE_GUARD_INTERVAL = 0.0
repo_mcp._GUARD_STATE.clear()
try:
    transient_root = WORK / "guard-transient"
    transient_root.mkdir(parents=True, exist_ok=True)
    stub = _StubHealth()
    stub.lines = ["loop-guard: 3 compaction(s) in 120 messages - compress"]
    stub.document = {"compactions": 3, "total_cost": 2.10, "provider_cache_misses": 0,
                     "identical_streak": 0, "error_streak": 0, "opened": {}, "summary_claim": ""}
    first = drive_guard(stub, transient_root)
    key = repo_mcp._guard_key(transient_root)
    at_before = repo_mcp._GUARD_STATE[key]["at"]
    stub.unreadable = True
    muted = drive_guard(stub, transient_root)
    at_after = repo_mcp._GUARD_STATE[key]["at"]
    stub.unreadable = False
    after = drive_guard(stub, transient_root)
    check("a store rewriting itself under the guard keeps the card: `at` holds and the next unchanged read is silent",
          "## Session health (live)" in first and muted == "" and at_after == at_before and after == "",
          f"first={bool(first)} muted={muted!r} at={at_before}->{at_after} after={after!r}")
finally:
    repo_mcp.LIVE_GUARD_INTERVAL = transient_interval
    repo_mcp._GUARD_STATE.clear()
    repo_mcp._GUARD_STATE.update(transient_state)

check("a JSON request is recognised so no prose footer is appended to it",
      repo_mcp.wants_json({"json": True}) and repo_mcp.wants_json({"mode": "json"})
      and not repo_mcp.wants_json({"mode": "open"}) and not repo_mcp.wants_json({}), "")

# WHY: a JSON switch `wants_json` misses is the one call the footer would corrupt.
schemas = {tool["name"]: tool["inputSchema"].get("properties") or {} for tool in repo_mcp.tool_list()}
json_flag_tools = [name for name, props in schemas.items() if "json" in props]
mode_json_tools = [name for name, props in schemas.items()
                   if "json" in (props.get("mode", {}).get("enum") or [])]
mode_plain_tools = [name for name, props in schemas.items()
                    if "mode" in props and "json" not in (props.get("mode", {}).get("enum") or [])]
check("every tool advertising a JSON output is recognised by `wants_json`",
      bool(json_flag_tools) and bool(mode_json_tools)
      and all(repo_mcp.wants_json({"json": True}) for _ in json_flag_tools)
      and all(repo_mcp.wants_json({"mode": "json"}) for _ in mode_json_tools),
      f"json={json_flag_tools} mode={mode_json_tools}")
check("...and a token mode that is not `json` is not mistaken for one",
      bool(mode_plain_tools) and all(not repo_mcp.wants_json({"mode": "status"}) for _ in mode_plain_tools),
      f"modes={mode_plain_tools}")

# WHY: a JSON answer is parsed downstream, so the footer is skipped for it and kept for prose.
real_guard, real_notice = repo_mcp.live_guard, repo_mcp.pressure_notice


def _sentinel_guard(root: object) -> str:  # noqa: ARG001
    return "GUARD-SENTINEL"


def _sentinel_notice(root: object) -> str:  # noqa: ARG001
    return "NOTICE-SENTINEL"


try:
    repo_mcp.live_guard = _sentinel_guard
    repo_mcp.pressure_notice = _sentinel_notice
    json_text = repo_mcp.call_tool("repo_task_progress", {"mode": "json"}, WORK)["content"][0]["text"]
    parsed = True
    try:
        json.loads(json_text)
    except json.JSONDecodeError:
        parsed = False
    check("a JSON-mode tool stays parseable JSON even when the guard would fire",
          parsed and "GUARD-SENTINEL" not in json_text and "NOTICE-SENTINEL" not in json_text,
          json_text[:200])
    open_text = repo_mcp.call_tool("repo_task_progress", {"mode": "open"}, WORK)["content"][0]["text"]
    check("...while a plain result still carries the guard and the pressure notice",
          "GUARD-SENTINEL" in open_text and "NOTICE-SENTINEL" in open_text, open_text[:200])
finally:
    repo_mcp.live_guard, repo_mcp.pressure_notice = real_guard, real_notice

# ---------------------------------------------------------------------------- the transport
reply = session([
    {"jsonrpc": "2.0", "id": 1, "method": "initialize",
     "params": {"protocolVersion": "2025-06-18", "capabilities": {}}},
    {"jsonrpc": "2.0", "method": "notifications/initialized"},
    {"jsonrpc": "2.0", "id": 2, "method": "tools/list"},
], WORK)
check("a notification is never answered, so the request after it is still the second reply",
      len(reply) == 2 and reply[1].get("id") == 2, json.dumps(reply))
initialized = reply[0].get("result") if reply else {}
check("initialize echoes a protocol version the client offered",
      isinstance(initialized, dict) and initialized.get("protocolVersion") == "2025-06-18",
      str(reply[0] if reply else ""))
check("...and advertises the tools capability the registry needs",
      isinstance(initialized, dict) and "tools" in str(initialized.get("capabilities", {})), str(initialized))
served = reply[1].get("result") if len(reply) > 1 else {}
listed = served.get("tools") if isinstance(served, dict) else None
check("tools/list answers the same tools the CLI advertises",
      isinstance(listed, list) and len(listed) == len(entries), str(served))

reply = session([{"jsonrpc": "2.0", "id": 9, "method": "initialize",
                  "params": {"protocolVersion": "1999-01-01"}}], WORK)
fallback = reply[0].get("result") if reply else {}
check("an unknown protocol version gets ours rather than the client's",
      isinstance(fallback, dict) and fallback.get("protocolVersion") == "2025-06-18", str(reply))

# --------------------------------------------------------------------------- the error paths
reply = session([
    {"jsonrpc": "2.0", "id": 3, "method": "no/such/method"},
    {"jsonrpc": "2.0", "id": 4, "method": "tools/call", "params": {"name": "no_such_tool"}},
    {"jsonrpc": "2.0", "id": 5, "method": "tools/call",
     "params": {"name": "repo_session", "arguments": {"mode": "bogus"}}},
    {"jsonrpc": "2.0", "id": 6, "method": "tools/call",
     "params": {"name": "repo_context", "arguments": {}}},
], WORK)
check("an unsupported method is refused with -32601 instead of silence",
      len(reply) > 0 and reply[0].get("error", {}).get("code") == -32601, json.dumps(reply[:1]))
check("an unknown tool is a result with isError, not a dropped call",
      len(reply) > 1 and reply[1].get("result", {}).get("isError") is True, json.dumps(reply[1:2]))
check("a bad mode names the modes it accepts",
      "must be resume" in json.dumps(reply[2:3]), json.dumps(reply[2:3]))
# An error the caller has to interpret is a turn spent re-deriving what the tool already knew, so
# every error result carries the tool's own recovery line.
check("...and an error result ends with the tool's own `next:` line",
      "next:" in json.dumps(reply[2:3]), json.dumps(reply[2:3]))
check("a missing required argument is refused rather than run empty",
      len(reply) > 3 and reply[3].get("result", {}).get("isError") is True
      and "required" in json.dumps(reply[3:4]), json.dumps(reply[3:4]))

completed = execute(["--root", str(WORK)], stdin="{not json\n")
malformed = [json.loads(line) for line in completed.stdout.splitlines() if line.strip()]
check("a malformed line is answered with -32700 and a null id, so the stream stays in step",
      len(malformed) == 1 and malformed[0].get("error", {}).get("code") == -32700
      and malformed[0].get("id") is None, completed.stdout)

completed = execute(["--call", "repo_context", "[]"])
check("--call refuses arguments that are not an object", completed.returncode == 1, completed.stderr)

# ---------------------------------------------------------------------- the result cap
# A long answer must not spend the window it exists to protect: the head travels, the whole of
# it lands under reports/mcp/, and the pointer says where. A ledger of many lines is the
# cheapest way to produce one without the engine.
capped = WORK / "capped"
(capped / "reports").mkdir(parents=True, exist_ok=True)
ledger = ["# Tools/preflight.ps1 - fixture", "# result<TAB>gate<TAB>first line"]
ledger += [f"PASS\tgate {index:03} " + "x" * 40 + "\t" for index in range(400)]
(capped / "reports" / "last_gate_summary.txt").write_text("\n".join(ledger) + "\n", encoding="utf-8")
completed = execute(["--root", str(capped), "--call", "repo_gate_ledger", '{"limit": 200}'])
check("a capped result says where the whole of it went",
      "... truncated at" in completed.stdout and "reports/mcp/" in completed.stdout, completed.stdout[-300:])
spilled = capped / "reports" / "mcp" / "repo_gate_ledger.log"
check("...and the whole of it is on disk, gitignored with the rest of reports/",
      spilled.is_file() and len(spilled.read_text(encoding="utf-8")) > len(completed.stdout),
      str(spilled))

# The recovery line is what makes an error actionable, and the failures that run past the cap are
# exactly the ones a reader cannot find the fix in. So the `next:` line is reserved out of the
# budget and appended after the truncation pointer: a red sweep that is 8800 characters long must
# still end with what to do about it.
red = WORK / "red-ledger"
(red / "reports").mkdir(parents=True, exist_ok=True)
red_rows = ["# Tools/preflight.ps1 - fixture", "# result<TAB>gate<TAB>first line"]
red_rows += [f"FAIL\tgate {index:03}\tred line {index} of a sweep that failed" for index in range(200)]
(red / "reports" / "last_gate_summary.txt").write_text("\n".join(red_rows) + "\n", encoding="utf-8")
completed = execute(["--root", str(red), "--call", "repo_gate_ledger", '{"limit": 200}'])
check("a failed result long enough to be capped still ends with its `next:` line",
      completed.returncode == 1 and "... truncated at" in completed.stdout
      and completed.stdout.rstrip().splitlines()[-1].startswith(
          "next: run `pwsh -File Tools/preflight.ps1 -Summary`"),
      completed.stdout[-400:])

# One flat ceiling cannot be right for every answer: a search whose whole point is the hit list and a
# pass summary of a green run are different shapes, so the tools measured spending the most carry
# their own ceiling (`RESULT_CAPS`). Three things are pinned: every name in that table is a tool that
# exists (a renamed tool would otherwise keep a cap nothing reads), every cap is below the flat one
# (a "cap" above it could only ever be ignored), and the ceiling actually applied is the tool's - a
# search that would have fitted under 6000 is still cut at its own 2500.
TOOL_CAPS = repo_mcp.RESULT_CAPS
check("every per-tool ceiling names a tool the registry advertises",
      set(TOOL_CAPS) <= {str(name) for name in names},
      str(sorted(set(TOOL_CAPS) - {str(name) for name in names})))
check("...and every one is below the flat ceiling, so a cap can only ever cut output",
      all(0 < cap < repo_mcp.MAX_RESULT_CHARS for cap in TOOL_CAPS.values()), str(TOOL_CAPS))

wide = WORK / "wide-search"
(wide / "Core").mkdir(parents=True, exist_ok=True)
(wide / "Core" / "Wide.gd").write_text(
    "".join(f"# NEEDLE {index:02} " + "y" * 30 + "\n" for index in range(60)), encoding="utf-8"
)
completed = execute(["--root", str(wide), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
check("a search cut at the tool's own ceiling says which ceiling that was",
      f"... truncated at {TOOL_CAPS['repo_search']} chars" in completed.stdout, completed.stdout[-300:])
check("...and what it did send fits that ceiling rather than the flat one",
      0 < len(completed.stdout) <= TOOL_CAPS["repo_search"] + 300, str(len(completed.stdout)))
check("...with the whole answer left on disk for the one read the pointer names",
      (wide / "reports" / "mcp" / "repo_search.log").is_file(),
      str(list((wide / "reports").rglob("*")) if (wide / "reports").is_dir() else "no reports/"))

# --------------------------------------------------------------- a probe of the other lists
# A client validates each capability list against its own shape, so a `resources/list` that also
# carries `prompts` is a reply it did not ask for.
reply = session([
    {"jsonrpc": "2.0", "id": 20, "method": "resources/list"},
    {"jsonrpc": "2.0", "id": 21, "method": "prompts/list"},
    {"jsonrpc": "2.0", "id": 22, "method": "resources/templates/list"},
], WORK)
shapes = [set(item.get("result", {})) for item in reply if isinstance(item.get("result"), dict)]
check("each capability list answers with its own key only",
      shapes == [{"resources"}, {"prompts"}, {"resourceTemplates"}], str(shapes))

# A cancellation is a notification the client sends whenever it stops waiting, and answering it
# would put a reply on the wire that no request is waiting for.
reply = session([
    {"jsonrpc": "2.0", "method": "notifications/cancelled", "params": {"requestId": 1}},
    {"jsonrpc": "2.0", "id": 30, "method": "ping"},
], WORK)
check("a notification other than initialized is not answered either",
      len(reply) == 1 and reply[0].get("id") == 30, json.dumps(reply))

# ---------------------------------------------------------------- the scoped quick check
# `pwsh -File` binds a `string[]` from one comma-separated argument; passing the paths as separate
# arguments leaves all but the first unbound, so the check silently covers one file and says the
# rest are fine. The count in the lint's own first line is the proof it saw them all.
shell = shutil.which("pwsh") or shutil.which("powershell")
completed = execute(["--call", "repo_quick_check", '{"paths": ["Tools/repo_mcp.py", "Tools/session_lessons.py"]}'])
check("every path handed to quick_check is checked, not just the first",
      ("scoped to 2 file(s)" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)

# --------------------------------------------------------- the one-call loop after an edit
# `repo_verify_edits` composes the scoped quick check and the affected-suite lookup, so the turn
# after an edit reads one verdict instead of gathering two answers. A wrapper that dropped
# `-Changed` would still answer, so the case proves it judged the working-tree diff: the changed
# script's `<Stem>Test` convention names the suite that must appear.
verify_root = WORK / "verify"
(verify_root / "Core").mkdir(parents=True, exist_ok=True)
(verify_root / "GDTest").mkdir(parents=True, exist_ok=True)
(verify_root / "Core" / "Card.gd").write_text("class_name Card\n", encoding="utf-8")
(verify_root / "GDTest" / "CardTest.gd").write_text("class_name CardTest\n", encoding="utf-8")
for git_arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(verify_root), *git_arguments], capture_output=True, check=False)
(verify_root / "Core" / "Card.gd").write_text(
    "class_name Card\n\nfunc get_value() -> int:\n\treturn 3\n", encoding="utf-8"
)
completed = execute(["--root", str(verify_root), "--call", "repo_verify_edits", "{}"])
check("repo_verify_edits answers the quick check and the suites in one call",
      ("verify_edits:" in completed.stdout and "## Quick check" in completed.stdout
       and "## Suites this diff reaches" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
check("...naming the suite the changed script's convention reaches, from the diff",
      ("CardTest" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
check("...and leaving the engine-backed test run off unless run_tests asks for it",
      ("not run" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
# The fixer is the one write this server makes, so both directions are pinned: the default applies it
# (a mechanical finding costs no turn) and `autofix: false` is the escape hatch for a turn that must
# leave the tree exactly as it found it. The scratch root has no `Tools/`, so the fixer's own line is
# the observable: "found no shebang to mark executable" - present by default, absent when opted out.
check("...and applying the deterministic fixer first, by default",
      ("-AutoFix" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
completed = execute(["--root", str(verify_root), "--call", "repo_verify_edits", '{"autofix": false}'])
check("...while autofix: false is the opt-out for a turn that must not write to the tree",
      ("-AutoFix" not in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
completed = execute(["--root", str(verify_root), "--call", "repo_verify_edits", '{"run_tests": "yes"}'])
check("...and a non-boolean run_tests does not trigger the engine run",
      ("not run" in completed.stdout) if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
# The verdict is the whole reason to call the tool, so it is pinned in the direction that matters:
# the scratch root has no `Tools/`, so the scoped lint cannot run there and the answer must be a
# red `verify_edits: FAIL` with a non-zero exit. A wrapper that swallowed `quick_check`'s code
# would print `PASS` here - a green tick over an edit nothing checked.
check("...and a red quick check reads as verify_edits: FAIL with a non-zero exit",
      (completed.returncode != 0 and "verify_edits: FAIL" in completed.stdout)
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)

# The opt-in has two sides: `run_tests: true` must not start the engine when the diff reaches no
# suite at all. A prose edit is that diff - `affected_tests.py` names nothing for it, so the tool
# says so rather than launching a sweep that would answer for the wrong question.
no_suite_root = WORK / "verify-nosuite"
no_suite_root.mkdir(parents=True, exist_ok=True)
(no_suite_root / "README.md").write_text("# seed\n", encoding="utf-8")
for git_arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(no_suite_root), *git_arguments], capture_output=True, check=False)
(no_suite_root / "README.md").write_text("# seed\n\nprose edit\n", encoding="utf-8")
completed = execute(["--root", str(no_suite_root), "--call", "repo_verify_edits", '{"run_tests": true}'])
check("...and run_tests over a diff no suite reaches says so instead of starting the engine",
      ("skipped - no suite reaches this diff" in completed.stdout)
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)

# ------------------------------------------------------------------ the failing ledger line
# The verdict list alone would hide the one line that explains a red gate, which is the whole
# reason a session asks for the ledger instead of re-running the sweep.
failing = WORK / "failing"
(failing / "reports").mkdir(parents=True, exist_ok=True)
(failing / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\nFAIL\tUnit tests (gdUnit4)\tCardTest.gd:42 expected 3\n",
    encoding="utf-8",
)
completed = execute(["--root", str(failing), "--call", "repo_gate_ledger", "{}"])
check("the ledger's failing line is printed under the verdicts",
      "CardTest.gd:42 expected 3" in completed.stdout, completed.stdout)
check("...and a FAIL makes the call an error result, so a caller cannot read it as green",
      completed.returncode == 1, str(completed.returncode))

# ---------------------------------------------------- the review bundle (one call, four facts)
# The bundle is the engine-free review: the diff, the suites it reaches, the open boxes and the red
# gates. A wrapper that dropped a flag would still answer, so the case pins that the sections and the
# root actually reach the script rather than that some text came back.
bundle_root = WORK / "bundle"
(bundle_root / "GDTest").mkdir(parents=True, exist_ok=True)
(bundle_root / "GDTest" / "CardTest.gd").write_text("class_name CardTest\n", encoding="utf-8")
for arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(bundle_root), *arguments], capture_output=True, check=False)
completed = execute(["--root", str(bundle_root), "--call", "repo_review_bundle", "{}"])
check("repo_review_bundle answers with the diff and its suites in one block",
      "review_bundle: " in completed.stdout and "## Diff" in completed.stdout
      and "## Suites this change reaches" in completed.stdout, completed.stdout)
check("...reading the tree it was pointed at rather than this checkout",
      completed.returncode == 0 and "the working tree is clean" in completed.stdout, completed.stdout)

# The compaction prompt is the text `/smol` is handed, not the anchor it reads: a client that asks
# for it should get the section skeleton rather than reconstructing one from `for_compaction`.
completed = execute(["--root", str(bundle_root), "--call", "repo_session", '{"mode": "smol_prompt"}'])
check("repo_session hands over the /smol prompt with its section skeleton",
      ("## State" in completed.stdout and "## Dead ends (do not retry)" in completed.stdout)
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)

# The goal the session serves is its own record: one line the keep-list then states, so a summary
# full of correct paths cannot leave out what the work was for.
completed = execute(["--root", str(bundle_root), "--call", "repo_session",
                     '{"mode": "intent", "entry": "ship the suffix rename"}'])
check("repo_session records the session intent beside the note",
      completed.returncode == 0 and "intent: ship the suffix rename" in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(bundle_root), "--call", "repo_session", '{"mode": "intent"}'])
check("...while an intent with no text is refused instead of recorded empty",
      completed.returncode == 1 and "`entry`" in completed.stdout, completed.stdout)

# An entry is prose the caller wrote, and prose can open with a flag. `pwsh -File` re-parses a
# separate argument that starts with `-` as a parameter name, so `-Decision "-Resume is the boot
# card"` was refused as a missing argument for `-Decision` and the bullet was never recorded.
completed = execute(["--root", str(bundle_root), "--call", "repo_session",
                     '{"mode": "decision", "entry": "-Resume is the boot card"}'])
check("an entry that opens with a flag is recorded, not read as another parameter",
      completed.returncode == 0 and "-Resume is the boot card" in completed.stdout, completed.stdout)

# The re-anchor card is the one paste a turn makes *after* `/smol`: it reaches the same script as the
# other read modes, and the goal it states is the one just recorded - a wrapper that dropped the mode
# would fall through to the boot card and lose the read trail the resumed turn is told to skip.
completed = execute(["--root", str(bundle_root), "--call", "repo_session", '{"mode": "reanchor"}'])
check("repo_session reaches the post-/smol re-anchor card, not the boot card",
      completed.returncode == 0 and "anchor: the transcript above is a summary" in completed.stdout
      and "intent: ship the suffix rename" in completed.stdout, completed.stdout)

# A finding is what a read already answered, recorded beside the trail it annotates rather than as a
# bullet in the note: the resumed turn gets the conclusion with the path instead of re-opening the
# file to remember one sentence - which is the half of Factory's artifact trail a path alone loses.
completed = execute(["--root", str(bundle_root), "--call", "repo_session",
                     '{"mode": "finding", "entry": "Tools/repo_mcp.py - the cap spills the answer to reports/mcp/"}'])
check("repo_session records a read finding beside the trail, not in the note",
      completed.returncode == 0 and "finding:" in completed.stdout
      and (bundle_root / "reports" / "session_findings.txt").is_file(), completed.stdout)
completed = execute(["--root", str(bundle_root), "--call", "repo_session", '{"mode": "reanchor"}'])
check("...and the re-anchor card carries it with the path it annotates",
      "the cap spills the answer to reports/mcp/" in completed.stdout, completed.stdout)
completed = execute(["--root", str(bundle_root), "--call", "repo_session", '{"mode": "finding"}'])
check("...while a finding with no text is refused, not recorded empty",
      completed.returncode == 1 and "`entry`" in completed.stdout, completed.stdout)

# ------------------------------------------- the compaction prep (one call, two facts, in order)
# The snapshot and the keep-list are one question - "compress now" - so the turn that asks it should
# not spend two calls and two round trips on the half it does not decide between. The order is the
# safety property, not a convenience: the anchor has to exist before the prompt that replaces the
# transcript is printed, so a compaction arriving mid-turn finds a note describing the tree it
# interrupted. Both halves print, so an ordering bug is invisible in the output - hence a pin on the
# commands themselves as well as on the reply.
prep_commands = repo_mcp.compress_prep_commands("pwsh")
check("compress_prep snapshots before it hands over the keep-list",
      len(prep_commands) == 2 and prep_commands[0][-1] == "-Snapshot" and prep_commands[1][-1] == "-SmolPrompt",
      str(prep_commands))
check("...and the snapshot is not `-Quiet`, because its own line is what says the anchor was written",
      "-Quiet" not in prep_commands[0], str(prep_commands[0]))

session_modes = by_name.get("repo_session", {}).get("inputSchema", {}).get("properties", {}).get("mode", {})
mode_enum = session_modes.get("enum", []) if isinstance(session_modes, dict) else []
check("compress_prep is declared in the schema, so a model can send the one-call mode",
      "compress_prep" in mode_enum, str(mode_enum))
bad_mode = session([{"jsonrpc": "2.0", "id": 40, "method": "tools/call",
                     "params": {"name": "repo_session", "arguments": {"mode": "bogus"}}}], WORK)
check("...and the refusal for a bad mode names it too, so the two lists cannot disagree",
      "compress_prep" in json.dumps(bad_mode), json.dumps(bad_mode))

prep_root = WORK / "compress-prep"
prep_root.mkdir(parents=True, exist_ok=True)
(prep_root / "README.md").write_text("# seed\n", encoding="utf-8")
for arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(prep_root), *arguments], capture_output=True, check=False)
completed = execute(["--root", str(prep_root), "--call", "repo_session", '{"mode": "compress_prep"}'])
check("repo_session compress_prep answers the anchor and the keep-list in one call",
      ("## The anchor" in completed.stdout and "## The keep-list" in completed.stdout)
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
check("...writing the anchor into the note before it prints the prompt to paste",
      (completed.returncode == 0 and (prep_root / "HANDOFF.md").is_file())
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)
check("...and naming the next call, so the summary check is not a remembered step",
      ("next: /smol with that keep-list, then repo_session mode=after_compact" in completed.stdout)
      if shell else ("PowerShell" in completed.stdout),
      completed.stdout)

# The order is a precondition, not a preference: the keep-list is only worth printing over a note
# that already landed, because `/smol` replaces the transcript and the note is all the next turn
# gets. The real script writes happily here, so the shell is stubbed to fail the snapshot - the case
# is about what this handler does with a failure, and the stub records which commands ran at all.
ran_through: list[list[str]] = []


def stub_run(argv: list[str], root: pathlib.Path, stdin_text: str | None = None) -> tuple[str, bool]:
    ran_through.append(list(argv))
    if argv[-1] == "-Snapshot":
        return "snapshot: could not write HANDOFF.md", True
    return "## The keep-list\n(printed over a failed anchor)", False


if shell:
    unstubbed_run = repo_mcp.run
    repo_mcp.run = stub_run
    try:
        text, failed = repo_mcp.compress_prep(prep_root)
    finally:
        repo_mcp.run = unstubbed_run
    check("a snapshot that fails ends compress_prep instead of printing the keep-list",
          failed and "## The keep-list" not in text and "/smol" not in text, text)
    check("...because the keep-list command never runs at all, so no prompt is printed to paste",
          len(ran_through) == 1, str(ran_through))

# The other half of the guard, and the smaller failure: the anchor landed and the keep-list did not.
# The anchor is still reported - it is on disk, and naming it is what makes the retry one call - but
# the prompt header and the `/smol` invitation stay out for the same reason as above: with no
# keep-list to paste, a caller reading this must not compact yet.
prompt_failure: list[list[str]] = []


def stub_prompt_failure(argv: list[str], root: pathlib.Path, stdin_text: str | None = None) -> tuple[str, bool]:
    prompt_failure.append(list(argv))
    if argv[-1] == "-SmolPrompt":
        return "smol_prompt: HANDOFF.md holds no section to hand over", True
    return "snapshot: HANDOFF.md written (derived block)", False


if shell:
    restore_run = repo_mcp.run
    repo_mcp.run = stub_prompt_failure
    try:
        text, failed = repo_mcp.compress_prep(prep_root)
    finally:
        repo_mcp.run = restore_run
    check("a keep-list that fails still reports the anchor that landed, so the retry is one call",
          failed and "## The anchor landed" in text and "HANDOFF.md written" in text, text)
    check("...and withholds the prompt header and the `/smol` invitation, because there is nothing to paste",
          "## The keep-list" not in text and "/smol" not in text, text)
    check("...naming mode=smol_prompt rather than a re-run of both halves",
          "mode=smol_prompt" in text and len(prompt_failure) == 2, f"{text}\n---\n{prompt_failure}")

# A summary that passed is a session that resumes, and the card that resumes it is one call away - so
# the success path names it instead of leaving the turn to re-read the workflow prose. The REDO
# direction is pinned by the check above; this pins the constant that carries the name.
check("a KEPT summary's next step is the re-anchor card, named by the tool",
      repo_mcp.REANCHOR_HINT.startswith("next: repo_session")
      and '"mode":"reanchor"' in repo_mcp.REANCHOR_HINT, repo_mcp.REANCHOR_HINT)

# --------------------------------------------- the summary check (the summary travels on stdin)
# `verify_summary.py` reads a summary from the clipboard or a file for a human; a client already
# holds it as a string, so the wrapper hands it in on stdin. A wrapper that skipped that would still
# answer, so the case proves the text reached the five probes by making one of them fail.
summary = json.dumps({"summary": "## Next step\n- Core/Card.gd: finish the guard"})
(bundle_root / "reports").mkdir(exist_ok=True)
(bundle_root / "reports" / "last_gate_summary.txt").write_text(
    "FAIL\tUnit tests (gdUnit4)\tCardTest.gd:42 expected 3\n", encoding="utf-8"
)
completed = execute(["--root", str(bundle_root), "--call", "repo_verify_summary", summary])
check("repo_verify_summary runs the probes against the text the call carried",
      "FAIL recall" in completed.stdout and "Unit tests (gdUnit4)" in completed.stdout,
      completed.stdout)
check("...and a REDO is an error result, so a caller cannot read a lost summary as kept",
      completed.returncode == 1, str(completed.returncode))
check("...a REDO names the re-check, not the post-/smol card, because there is nothing to resume yet",
      repo_mcp.REANCHOR_HINT not in completed.stdout, completed.stdout)

# The success path is the half that had no end-to-end case: the constant above is pinned, but a
# handler that stopped appending it would keep the suite green while a KEPT summary stopped naming
# the card that resumes the session. A clean scratch repository is the fixture, because the artifact
# probe answers "nothing to keep" there and the other four need no gate failure to pass.
kept_root = WORK / "verify-kept"
(kept_root / "reports").mkdir(parents=True, exist_ok=True)
(kept_root / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\nPASS\tUnit tests (gdUnit4)\t\n", encoding="utf-8"
)
for arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(kept_root), *arguments], capture_output=True, check=False)
kept_summary = json.dumps({"summary": (
    "## Session intent\n- keep the sweep green while the rename lands\n\n"
    "## Next step\n- Tools/preflight.ps1: re-run the full sweep before the commit\n"
)})
completed = execute(["--root", str(kept_root), "--call", "repo_verify_summary", kept_summary])
check("a KEPT summary is a success result and ends with the post-/smol card as the next call",
      completed.returncode == 0 and "KEPT" in completed.stdout
      and repo_mcp.REANCHOR_HINT in completed.stdout, completed.stdout)

# The single-session path: `/smol` writes its answer into the conversation and nowhere else, so the
# wrapper reads it back out of the client's own task history instead of asking for a clipboard copy.
# Without a `summary` the call must reach the transcript, not answer "summary is required" - and a
# root with no history at all must say so, because that is a different fact from a lost summary.
transcript_root = WORK / "verify-transcript"
(transcript_root / "reports").mkdir(parents=True, exist_ok=True)
(transcript_root / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\n", encoding="utf-8"
)
for arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(transcript_root), *arguments], capture_output=True, check=False)
task_dir = WORK / "client-task"
task_dir.mkdir(parents=True, exist_ok=True)
(task_dir / "api_conversation_history.json").write_text(
    json.dumps([
        {"role": "user", "content": "Summarise this session as a note the next turn resumes from.\n\n"
                                    "## Session intent\n- <the goal>\n\n## State\n- <facts>\n\n"
                                    "## Next step\n- <file>: <the one edit>\n"},
        {"role": "assistant", "content": (
            "## Session intent\n- judge /smol's answer without a clipboard copy\n\n"
            "## State\n- Gates: 1 PASS, 0 FAIL, 0 SKIP\n\n"
            "## Next step\n- Tools/preflight.ps1: re-run the full sweep before the commit\n"
        )},
    ]),
    encoding="utf-8",
)
completed = execute(
    ["--root", str(transcript_root), "--call", "repo_verify_summary", json.dumps({"task_dir": str(task_dir)})]
)
check("a call with no summary judges the transcript's answer, with no clipboard copy",
      completed.returncode == 0 and "KEPT" in completed.stdout
      and "transcript:" in completed.stdout, completed.stdout + completed.stderr)
check("...naming the task directory as the source it judged",
      task_dir.as_posix() in completed.stdout.replace("\\", "/"), completed.stdout)
check("...and a transcript source still ends with the post-/smol card, like the handed-in one",
      repo_mcp.REANCHOR_HINT in completed.stdout, completed.stdout)

completed = execute(["--root", str(transcript_root), "--call", "repo_verify_summary", "{}"])
# The phrase is the check's own, not one absence's wording: this assertion has to hold on a machine
# whose client keeps a session index (the index holds no session for a scratch tree) and on CI, where
# that client is not installed at all and the store simply is not there.
check("no summary and no transcript is an honest failure, not a silent pass",
      completed.returncode == 1 and "no summary to read" in completed.stdout,
      completed.stdout + completed.stderr)

# A SKIP is a tool this machine lacks, not a red gate: it is reported under its own heading, so
# a reader who sees `failing lines:` learns to trust it.
skipping = WORK / "skipping"
(skipping / "reports").mkdir(parents=True, exist_ok=True)
(skipping / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\nSKIP\tMigration parity\tmissing tool (CI runs it)\n",
    encoding="utf-8",
)
completed = execute(["--root", str(skipping), "--call", "repo_gate_ledger", "{}"])
check("a SKIP is not filed under failing lines",
      "failing lines:" not in completed.stdout and "SKIP" in completed.stdout
      and "Migration parity" in completed.stdout,
      completed.stdout)
check("...and a sweep with only a skip stays a green result", completed.returncode == 0, completed.stdout)

# A missing ledger is an honest answer, not a crash and not a green one.
completed = execute(["--root", str(WORK), "--call", "repo_gate_ledger", "{}"])
check("no sweep yet is reported as such", "no gate sweep recorded" in completed.stdout, completed.stdout)

# --------------------------------------------------------------- one symbol, sliced not dumped
# The whole point of the tool is that a long file is not read for one function: the range comes
# from Docs/symbols.tsv, so the case proves the slice (and its line numbers) rather than that some
# text came back.
symbols_root = WORK / "symbols"
(symbols_root / "Docs").mkdir(parents=True, exist_ok=True)
(symbols_root / "Core").mkdir(parents=True, exist_ok=True)
(symbols_root / "Other").mkdir(parents=True, exist_ok=True)
(symbols_root / "Core" / "Card.gd").write_text(
    "\n".join([
        "class_name Card",
        "",
        "## The card's value.",
        "func get_effective_value() -> int:",
        "\treturn 3",
        "",
        "func _process(_delta: float) -> void:",
        "\tpass",
    ]) + "\n",
    encoding="utf-8",
)
(symbols_root / "Other" / "Unit.gd").write_text(
    "func _process(_delta: float) -> void:\n\tpass\n", encoding="utf-8"
)
(symbols_root / "Other" / "BattleCard.gd").write_text(
    "func _process(_delta: float) -> void:\n\tpass\n", encoding="utf-8"
)
(symbols_root / "Docs" / "symbols.tsv").write_text(
    "#name\tkind\tlocation\tdetail\n"
    "get_effective_value\tfunc\tCore/Card.gd:4-5\t() -> int\n"
    "_process\tfunc\tCore/Card.gd:7-8\t(_delta: float) -> void\n"
    "_process\tfunc\tOther/Unit.gd:1-2\t(_delta: float) -> void\n"
    "_process\tfunc\tOther/BattleCard.gd:1-1\t(_delta: float) -> void\n",
    encoding="utf-8",
)
completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol", '{"name": "get_effective_value"}'])
check("repo_read_symbol slices the exact declaration range, with line numbers",
      "Core/Card.gd:4-5" in completed.stdout and "return 3" in completed.stdout
      and "7|" not in completed.stdout, completed.stdout)
check("...and a single declaration is a green result", completed.returncode == 0, completed.stdout)

# The other half of the artifact trail: what the session *read*. A compaction keeps the files the
# tree changed and drops the ones the turn opened, so the server keeps the list the keep-list needs.
trail = symbols_root / "reports" / "session_reads.txt"
check("a read records itself in the session trail, with the range it opened",
      trail.is_file() and "get_effective_value (Core/Card.gd:4-5)" in trail.read_text(encoding="utf-8"),
      trail.read_text(encoding="utf-8") if trail.is_file() else "no trail written")
execute(["--root", str(symbols_root), "--call", "repo_read_symbol", '{"name": "get_effective_value"}'])
trail_lines = [line for line in trail.read_text(encoding="utf-8").splitlines() if line.strip()]
check("...and opening the same declaration twice is one line, not two",
      len([line for line in trail_lines if "get_effective_value" in line]) == 1, str(trail_lines))

completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol", '{"name": "_process"}'])
check("an ambiguous name lists the declarations instead of guessing the first",
      "declarations of `_process`" in completed.stdout and "Core/Card.gd:7-8" in completed.stdout
      and "Other/Unit.gd:1-2" in completed.stdout, completed.stdout)

completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol",
                     '{"name": "_process", "path": "Other/Unit.gd"}'])
check("...and `path` narrows a duplicate name to the one asked for",
      completed.returncode == 0 and "Other/Unit.gd:1-2" in completed.stdout
      and "Core/Card.gd" not in completed.stdout, completed.stdout)

completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol",
                     '{"name": "_process", "path": "res://Other/Unit.gd"}'])
check("a `res://` path is accepted the way Godot spells one",
      completed.returncode == 0 and "Other/Unit.gd:1-2" in completed.stdout, completed.stdout)

completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol",
                     '{"name": "_process", "path": "Card.gd"}'])
check("a bare filename matches on a path boundary, not a partial one",
      completed.returncode == 0 and "Core/Card.gd:7-8" in completed.stdout
      and "BattleCard.gd" not in completed.stdout
      and "declarations of" not in completed.stdout, completed.stdout)

# A `Docs/symbols.tsv` that names a file outside the checkout must not be followed: the tool is
# read-only but auto-approved, so it cannot become a way to read the rest of the disk.
escape_root = WORK / "escape"
(escape_root / "Docs").mkdir(parents=True, exist_ok=True)
(escape_root / "Docs" / "symbols.tsv").write_text(
    "#name\tkind\tlocation\tdetail\nforeign\tfunc\t../outside.gd:1-1\t() -> void\n",
    encoding="utf-8",
)
(escape_root.parent / "outside.gd").write_text("func foreign() -> void:\n\tpass\n", encoding="utf-8")
completed = execute(["--root", str(escape_root), "--call", "repo_read_symbol", '{"name": "foreign"}'])
check("a location pointing outside the checkout is refused, not read",
      completed.returncode == 1 and "outside this checkout" in completed.stdout, completed.stdout)

completed = execute(["--root", str(symbols_root), "--call", "repo_read_symbol", '{"name": "does_not_exist"}'])
check("an unknown symbol is an error result, not a silent empty read",
      completed.returncode == 1 and "no symbol" in completed.stdout, completed.stdout)
check("...and a refused read adds nothing to the session trail",
      "does_not_exist" not in trail.read_text(encoding="utf-8"), trail.read_text(encoding="utf-8"))

completed = execute(["--root", str(WORK), "--call", "repo_read_symbol", '{"name": "get_effective_value"}'])
check("...and a checkout with no index says so instead of guessing",
      completed.returncode == 1 and "no symbol index" in completed.stdout, completed.stdout)

# ------------------------------------------------------ the bounded search (the grep that is capped)
# A bare recursive grep answers in proportion to the tree, so its output is the most expensive thing a
# session runs. The wrapper must therefore keep the cap, the "how many were hidden" count and the
# distinction between "no matches" (an answer) and "the pattern was refused" (a failure).
search_root = WORK / "search"
(search_root / "Core").mkdir(parents=True, exist_ok=True)
(search_root / "Core" / "Card.gd").write_text(
    "class_name Card\n\nfunc play() -> void:\n\tpass\n\nfunc play_twice() -> void:\n\tpass\n",
    encoding="utf-8",
)
(search_root / "Core" / "Deck.gd").write_text("class_name Deck\n\nfunc draw() -> void:\n\tpass\n", encoding="utf-8")
(search_root / "Docs").mkdir(parents=True, exist_ok=True)
(search_root / "Docs" / "CODEBASE_MAP.md").write_text("func play in the generated index\n", encoding="utf-8")
completed = execute(["--root", str(search_root), "--call", "repo_search", '{"pattern": "func play"}'])
check("a bounded search answers path:line, not a whole-file dump",
      completed.returncode == 0 and "Core/Card.gd:3: func play() -> void:" in completed.stdout,
      completed.stdout)
check("...skipping generated trees so the count describes code a caller can edit",
      "Docs/" not in completed.stdout and "2 match(es) in 1 file(s)" in completed.stdout,
      completed.stdout)
check("...and a hit-count question the symbol index cannot answer is a successful call",
      completed.returncode == 0, str(completed.returncode))

completed = execute(["--root", str(search_root), "--call", "repo_search",
                     '{"pattern": "func play", "paths": ["Core/Deck.gd"]}'])
check("a named path narrows the search instead of being ignored",
      completed.returncode == 0 and "no matches" in completed.stdout, completed.stdout)

completed = execute(["--root", str(search_root), "--call", "repo_search", '{"pattern": "a.b("}'])
check("an unparsable pattern is a failed call with its own next: line",
      completed.returncode == 1 and "next:" in completed.stdout and "not a usable" in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(search_root), "--call", "repo_search",
                     '{"pattern": "a.b(", "fixed": true}'])
check("...and `fixed` searches for that same text literally instead of refusing it",
      completed.returncode == 0 and "no matches" in completed.stdout, completed.stdout)

# Text that reads like an option is still text: a session looking for `--strict` in the workflow files
# must get the hit, not a usage message.
(search_root / "Tools").mkdir(parents=True, exist_ok=True)
(search_root / "Tools" / "notes.txt").write_text("run it with --strict\n", encoding="utf-8")
completed = execute(["--root", str(search_root), "--call", "repo_search",
                     '{"pattern": "--strict", "fixed": true}'])
check("a pattern that starts with a dash is searched instead of read as an option",
      completed.returncode == 0 and "Tools/notes.txt:1" in completed.stdout, completed.stdout)

# The root is the whole question: a path that climbs out of it would answer about this checkout with
# whatever the parent tree holds, which is the uncapped-grep failure in the directory dimension.
completed = execute(["--root", str(search_root), "--call", "repo_search",
                     '{"pattern": "func", "paths": ["../"]}'])
check("a path outside the checkout is a refused call, not a wider search",
      completed.returncode == 1 and "outside" in completed.stdout and "Deck.gd" not in completed.stdout,
      completed.stdout)

# A search whose cap hid hits must say so - a truncated list that does not count itself is
# indistinguishable from a complete one - and the cut is what keeps a tree-sized answer out.
many = WORK / "search-wide"
(many / "Core").mkdir(parents=True, exist_ok=True)
for index in range(6):
    (many / "Core" / f"File{index}.gd").write_text("NEEDLE\n", encoding="utf-8")
completed = execute(["--root", str(many), "--call", "repo_search", '{"pattern": "NEEDLE", "limit": 2}'])
check("a capped search reports how many matches it hid", "6 match(es) in 6 file(s)" in completed.stdout
      and "showing the first 2" in completed.stdout, completed.stdout)

# ------------------------------------------------ the data question without the data file
# `Data/json/skills.json` is one object per skill and an edit touches one of them, so the call has to
# answer with that entry rather than the file. A refusal must name what exists: an empty answer over
# a misspelled id would read as "no such entry, data is fine".
data_root = WORK / "data-lookup"
(data_root / "Data" / "json").mkdir(parents=True, exist_ok=True)
(data_root / "Data" / "json" / "skills.json").write_text(
    '{"alpha": {"display_name": "Alpha", "effects": [{"action": "deal_damage"}]},'
    ' "beta": {"display_name": "Beta", "effects": [{"action": "apply_status"}]}}\n',
    encoding="utf-8",
)
completed = execute(["--root", str(data_root), "--call", "repo_data_lookup", '{"file": "skills.json", "entry": "alpha"}'])
check("a data lookup answers with one entry, not the file",
      completed.returncode == 0 and '"display_name": "Alpha"' in completed.stdout
      and "Beta" not in completed.stdout, completed.stdout)
completed = execute(["--root", str(data_root), "--call", "repo_data_lookup",
                     '{"file": "skills.json", "where": "effects.action=apply_status"}'])
check("...and a dotted field question selects the ids that match",
      completed.returncode == 0 and "beta" in completed.stdout and "alpha" not in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(data_root), "--call", "repo_data_lookup", '{"file": "skills.json", "entry": "nope"}'])
check("an unknown id is an error result that names the ids that exist",
      completed.returncode == 1 and "alpha" in completed.stdout and "next:" in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(data_root), "--call", "repo_data_lookup",
                     '{"file": "skills.json", "entry": "alpha", "where": "effects.action=apply_status"}'])
check("an entry id and a field question together are an error result, not one silently winning",
      completed.returncode == 1 and "not both" in completed.stdout, completed.stdout)

# ------------------------------------------------ the session's own context pressure
# The window cannot be seen from inside, but the size of every answer can. The boot card says so once
# the session has taken in enough output to make an early /compress cheaper than a late summary.
pressure_root = WORK / "pressure"
pressure_root.mkdir(parents=True, exist_ok=True)
# A scratch tree that is its own repository: `%TEMP%` sits inside the developer's home directory,
# which can itself be a git checkout, and the boot card shells out to `git status` - so the fixture
# starts a one-commit repo rather than inheriting a parent with hundreds of thousands of paths.
(pressure_root / "README.md").write_text("# seed\n", encoding="utf-8")
for git_arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(pressure_root), *git_arguments], capture_output=True, check=False)
completed = execute(["--root", str(pressure_root), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
log = pressure_root / "reports" / "context_pressure.jsonl"
check("every tool call records how many characters it returned",
      log.is_file() and '"repo_search"' in log.read_text(encoding="utf-8"), str(log))
completed = execute(["--root", str(pressure_root), "--call", "repo_session", '{"mode": "resume"}'])
check("...but a light session's boot card stays silent about it",
      completed.returncode == 0 and "context:" not in completed.stdout, completed.stdout)

# A session that has already read a lot is the case the line exists for, so the fixture is a log, not
# a slower test: 30 rows of 5k characters, all within one session's window.
now = int(datetime.datetime.now().timestamp())
rows = [json.dumps({"at": now - index * 60, "tool": "repo_log_tail", "chars": 5000}) for index in range(30)]
log.write_text("\n".join(reversed(rows)) + "\n", encoding="utf-8")
completed = execute(["--root", str(pressure_root), "--call", "repo_session", '{"mode": "resume"}'])
check("a session that has taken in a lot of output is told to compress before the window fills",
      "context: 30 tool result(s), about 150k characters" in completed.stdout, completed.stdout)
check("...in words that name the command, not a vague warning",
      "/compress" in completed.stdout, completed.stdout)
check("...and name what spent the window, which is the only part a reader can act on",
      "biggest: repo_log_tail 150k" in completed.stdout, completed.stdout)

# `/smol` replaces the transcript, so the reading before it describes a window nobody can look at any
# more. `--mark-compaction` writes the boundary that `Tools/session_context.ps1 -SmolPrompt` hands out,
# and the card restarts from zero instead of repeating a warning the reader cannot act on.
heavy = [json.dumps({"at": now - index * 60, "tool": "repo_read_symbol", "chars": 4000}) for index in range(30)]
log.write_text("\n".join(reversed(heavy)) + "\n", encoding="utf-8")
completed = execute(["--root", str(pressure_root), "--mark-compaction"])
check("marking a compaction writes the boundary row the card restarts from",
      completed.returncode == 0 and "compaction boundary recorded" in completed.stdout, completed.stdout)
completed = execute(["--root", str(pressure_root), "--call", "repo_session", '{"mode": "resume"}'])
check("...so the card stops warning about the transcript that was just replaced",
      "context:" not in completed.stdout, completed.stdout)

# A gap in the log is a previous session, not this one: yesterday's reading must not inflate today's
# number, or the card would always be red and the reader would learn to skip it.
stale = [json.dumps({"at": now - 7 * 24 * 60 * 60, "tool": "repo_log_tail", "chars": 90_000})] * 40
(log).write_text("\n".join(stale) + "\n", encoding="utf-8")
completed = execute(["--root", str(pressure_root), "--call", "repo_session", '{"mode": "resume"}'])
check("...and a previous session's reading does not count toward this one",
      "context:" not in completed.stdout, completed.stdout)

# The crossing is announced where it happens, because the card that carries the number is one a long
# turn may never ask for - and only on the crossing: a footer repeated on every answer is the noise a
# reader learns to skip, which is why the second call must stay clean. The fixture crosses on the
# *call count* (24 rows, then one call), which is deterministic where a character total would depend
# on how long this call's answer happened to be.
nudge_root = WORK / "pressure-nudge"
(nudge_root / "reports").mkdir(parents=True, exist_ok=True)
near = int(datetime.datetime.now().timestamp())
spent = [json.dumps({"at": near - index, "tool": "repo_log_tail", "chars": 1}) for index in range(24)]
(nudge_root / "reports" / "context_pressure.jsonl").write_text("\n".join(reversed(spent)) + "\n", encoding="utf-8")
crossing = execute(["--root", str(nudge_root), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
again = execute(["--root", str(nudge_root), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
check("the call that crosses the budget ends with the line that says to compress now",
      crossing.returncode == 0 and "run /compress now" in crossing.stdout, crossing.stdout)
check("...and the next call does not repeat it, so the footer stays a signal",
      again.returncode == 0 and "run /compress now" not in again.stdout, again.stdout)

# The crossing also restates the goal and the next action, because those are the two facts a long
# context loses first and the footer is the one moment the turn is told its window is filling. Both
# come off disk rather than out of the answer - `reports/session_intent.txt` holds what `-Intent`
# recorded and the note holds its `## Next step` - so the recital cannot disagree with the cards
# that read the same two files. A fixture of its own, because only the call that *crosses* recites.
goal_root = WORK / "pressure-nudge-goal"
(goal_root / "reports").mkdir(parents=True, exist_ok=True)
(goal_root / "reports" / "context_pressure.jsonl").write_text(
    "\n".join(reversed(spent)) + "\n", encoding="utf-8"
)
(goal_root / "reports" / "session_intent.txt").write_text("pin the per-tool caps\n", encoding="utf-8")
(goal_root / "HANDOFF.md").write_text(
    "# Handoff\n\n## Next step\n- Tools/repo_mcp.py: pin the ceiling the search is cut at\n",
    encoding="utf-8",
)
recited = execute(["--root", str(goal_root), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
check("the crossing carries the session's goal beside the pressure line",
      recited.returncode == 0 and "goal: pin the per-tool caps" in recited.stdout, recited.stdout[-600:])
check("...and its next action, so a long turn is pointed back at the sub-problem it was solving",
      "next: Tools/repo_mcp.py: pin the ceiling" in recited.stdout, recited.stdout[-600:])

bare_root = WORK / "pressure-nudge-bare"
(bare_root / "reports").mkdir(parents=True, exist_ok=True)
(bare_root / "reports" / "context_pressure.jsonl").write_text(
    "\n".join(reversed(spent)) + "\n", encoding="utf-8"
)
bare = execute(["--root", str(bare_root), "--call", "repo_search", '{"pattern": "NEEDLE"}'])
check("...while a session that recorded neither gets the pressure line alone",
      bare.returncode == 0 and "run /compress now" in bare.stdout
      and "goal:" not in bare.stdout and "next:" not in bare.stdout, bare.stdout[-600:])

# ------------------------------------------------------- the pre-edit packet, in one call
# Stripe's minions hydrate a task before the first edit; the five lookups this replaces are five
# turns of exploration, so the case pins that the wrapper reaches the script with the flags it was
# handed rather than answering from nothing.
hydrate_root = WORK / "hydrate"
(hydrate_root / ".agents").mkdir(parents=True, exist_ok=True)
(hydrate_root / "Core").mkdir(parents=True, exist_ok=True)
(hydrate_root / ".agents" / "feature-map.md").write_text(
    "| Area | Player does | Targets | Scripts | Proof |\n"
    "| --- | --- | --- | --- | --- |\n"
    "| options window | opens the settings panel | settings | `Core/Card.gd` | GDTest/OptionsTest.gd |\n",
    encoding="utf-8",
)
(hydrate_root / "Core" / "Card.gd").write_text(
    "class_name Card\n\nfunc play() -> void:\n\tpass\n", encoding="utf-8"
)
completed = execute(["--root", str(hydrate_root), "--call", "repo_hydrate", '{"feature": "options window"}'])
check("repo_hydrate answers the feature-map row the wording names",
      completed.returncode == 0 and "options window" in completed.stdout, completed.stdout)
check("...recording itself in the read trail the keep-list carries",
      "repo_hydrate: options window" in (hydrate_root / "reports" / "session_reads.txt").read_text(encoding="utf-8"),
      completed.stdout)
completed = execute(["--root", str(hydrate_root), "--call", "repo_hydrate", "{}"])
check("...and a packet with no target is refused instead of assembled from nothing",
      completed.returncode == 1 and "needs a target" in completed.stdout, completed.stdout)
completed = execute(["--root", str(hydrate_root), "--call", "repo_hydrate", '{"feature": "   "}'])
check("...while an empty feature is a refused argument, not an empty packet",
      completed.returncode == 1 and "`feature`" in completed.stdout, completed.stdout)

# --------------------------------------------------- the exploration setting (concise, not deaf)
# A turn deciding whether to touch a file needs the declaration and the suites it reaches, not every
# line that mentions it: `concise` is that setting, and it has to actually cut output rather than
# rename the budget - while still saying how much it hid, or the cut reads as the whole answer.
concise_root = WORK / "concise"
(concise_root / "Docs").mkdir(parents=True, exist_ok=True)
(concise_root / "Core").mkdir(parents=True, exist_ok=True)
(concise_root / "Docs" / "symbols.tsv").write_text(
    "#name\tkind\tlocation\tdetail\nplay\tfunc\tCore/Card.gd:3-4\t() -> void\n", encoding="utf-8"
)
(concise_root / "Core" / "Card.gd").write_text(
    "class_name Card\n\nfunc play() -> void:\n\tpass\n", encoding="utf-8"
)
for index in range(6):
    (concise_root / "Core" / f"User{index}.gd").write_text(
        f"class_name User{index}\n\nfunc go() -> void:\n\tplay()\n", encoding="utf-8"
    )
full = execute(["--root", str(concise_root), "--call", "repo_context", '{"argument": "play"}'])
concise = execute(["--root", str(concise_root), "--call", "repo_context", '{"argument": "play", "concise": true}'])
check("concise answers the same declaration with a shorter caller list",
      concise.returncode == 0 and "play" in concise.stdout and len(concise.stdout) < len(full.stdout),
      f"{len(concise.stdout)} chars vs {len(full.stdout)}")
check("...and it names how many callers it hid, so the cut is not silent",
      "more (raise --limit" in concise.stdout, concise.stdout)
explicit = execute(["--root", str(concise_root), "--call", "repo_context",
                    '{"argument": "play", "concise": true, "limit": 2}'])
check("...while an explicit limit still wins over the setting",
      explicit.returncode == 0 and len(explicit.stdout) <= len(concise.stdout)
      and "more (raise --limit" in explicit.stdout, explicit.stdout)

# Every handler shells out to a tool that wants `Docs/` or a git tree; a scratch root has
# neither, and the answer still has to be a readable sentence rather than a traceback.
completed = execute(["--root", str(WORK), "--call", "repo_context", '{"argument": "Core/Missing.gd"}'])
check("a handler with nothing to read answers in words",
      completed.returncode == 1 and "neither a symbol nor a path" in completed.stdout
      and "Traceback" not in completed.stderr,
      completed.stdout + completed.stderr)

# An empty suite list is a real answer, and a caller must not read it as a tool that printed
# nothing: a `.md` edit maps to no suite, and saying so is the answer.
completed = execute(["--root", str(WORK), "--call", "repo_affected_tests", '{"paths": ["README.md"]}'])
check("a diff no suite reaches says so instead of returning an empty result",
      completed.returncode == 0 and "no suite reaches this diff" in completed.stdout, completed.stdout)

# ---------------------------------------------------- the verification-gated task list
# A task reaches done only when its check exits 0, so the wrapper must carry a `run` straight to the
# tool: a passing check flips the count, a failing one is an error result a caller cannot read green.
PASS_CHECK = f'"{sys.executable}" -c "raise SystemExit(0)"'
FAIL_CHECK = f'"{sys.executable}" -c "raise SystemExit(2)"'
task_root = WORK / "tasks"
task_root.mkdir(parents=True, exist_ok=True)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress",
                     json.dumps({"mode": "add", "description": "pin the check", "check": PASS_CHECK})])
check("repo_task_progress adds a task", completed.returncode == 0 and "added task 1" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "open"}'])
check("...and open reports it as not yet done", "tasks: 0/1 met" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "run", "id": 1}'])
check("...a run whose check passes marks it done", completed.returncode == 0 and "tasks: 1/1 met" in completed.stdout, completed.stdout)
execute(["--root", str(task_root), "--call", "repo_task_progress",
         json.dumps({"mode": "add", "description": "flaky", "check": FAIL_CHECK})])
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "run", "id": 2}'])
check("...and a failing check is an error result, not a green one", completed.returncode == 1, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "bogus"}'])
check("...a bad mode names the modes it accepts", "must be open" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "list"}'])
check("...list shows the met and open tasks", "[x] 1" in completed.stdout and "[ ] 2" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "json"}'])
check("...json carries the whole state", '"items"' in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "run"}'])
check("...a run with no id is refused, not silently skipped", completed.returncode == 1 and "`id`" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "run", "id": 0}'])
check("...and id 0 is refused as not a positive integer", completed.returncode == 1 and "positive integer" in completed.stdout, completed.stdout)
completed = execute(["--root", str(task_root), "--call", "repo_task_progress", '{"mode": "remove", "id": 2}'])
check("...remove drops the task and says which", completed.returncode == 0 and "removed task 2" in completed.stdout, completed.stdout)

# ------------------------------------------------- a diff in one screen, not four hundred lines
# The declaration label is the point: a body-only change to a long function has to read as the
# function, or the next turn reads the whole file to find it.
diff_root = WORK / "diffsum"
(diff_root / "Core").mkdir(parents=True, exist_ok=True)
(diff_root / "Docs").mkdir(parents=True, exist_ok=True)
(diff_root / "Docs" / "symbols.tsv").write_text(
    "#name\tkind\tlocation\tdetail\n"
    "get_effective_value\tfunc\tCore/Card.gd:2-3\t() -> int\n",
    encoding="utf-8",
)
(diff_root / "Core" / "Card.gd").write_text(
    "class_name Card\nfunc get_effective_value() -> int:\n\treturn 3\n", encoding="utf-8"
)
for git_arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(diff_root), *git_arguments], capture_output=True, check=False)
(diff_root / "Core" / "Card.gd").write_text(
    "class_name Card\nfunc get_effective_value() -> int:\n\treturn 4\n", encoding="utf-8"
)
completed = execute(["--root", str(diff_root), "--call", "repo_diff_summary", "{}"])
check("repo_diff_summary names the changed file and the declaration it touched",
      "diff_summary: 1 changed file(s)" in completed.stdout and "Core/Card.gd" in completed.stdout
      and "func get_effective_value" in completed.stdout, completed.stdout)
check("...and a readable one-file change is a green result", completed.returncode == 0, completed.stdout)
completed = execute(["--root", str(diff_root), "--call", "repo_diff_summary", '{"staged": true}'])
check("...while `staged` answers for the index, which holds nothing yet",
      "working tree is clean" in completed.stdout, completed.stdout)
completed = execute(["--root", str(diff_root), "--call", "repo_diff_summary", '{"json": true}'])
parsed_diff = json.loads(completed.stdout) if completed.stdout.lstrip().startswith("{") else {}
parsed_files = parsed_diff.get("files") if isinstance(parsed_diff, dict) else None
first_file = parsed_files[0] if isinstance(parsed_files, list) and parsed_files else {}
check("...and json mode carries the same entry, so a client reads it instead of scraping",
      isinstance(first_file, dict) and first_file.get("path") == "Core/Card.gd"
      and first_file.get("added") == 1 and "get_effective_value" in str(first_file.get("symbols")),
      completed.stdout)

# --------------------------------------------------- what recurs in the handoff's lessons
# The store outlives the note, so the report has to rank a repeated approach rather than list it
# twice - and a seeded placeholder must not count as something the session learned.
lessons_root = WORK / "lessons"
lessons_root.mkdir(parents=True, exist_ok=True)
(lessons_root / "HANDOFF.md").write_text(
    "# Handoff\n\n## Dead ends (do not retry)\n"
    "- trusting the editor's CRLF - the fixture wrote LF\n"
    "- trusting the editor's CRLF - the second run saw CRLF again\n"
    "- <approach tried> - <why it failed>\n\n"
    "## Decisions\n- a tool, not a hook - hooks are CLI-only\n",
    encoding="utf-8",
)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics", '{"mode": "lessons"}'])
check("repo_diagnostics lessons ranks a repeat dead end with its count",
      "2x" in completed.stdout and "trusting the editor's CRLF" in completed.stdout
      and "<approach tried>" not in completed.stdout, completed.stdout)
check("...and the ranked report is a green result", completed.returncode == 0, completed.stdout)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics", '{"mode": "lessons", "json": true}'])
check("...the json switch carries the same grouping for a client to read",
      '"dead_ends"' in completed.stdout and '"decisions"' in completed.stdout, completed.stdout)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics", '{"mode": "bogus"}'])
check("...and a bad mode names the modes it accepts",
      completed.returncode == 1 and "must be one of lessons" in completed.stdout, completed.stdout)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics", '{"mode": "archive"}'])
check("...while `archive` is refused, so the store cannot grow without the session meaning it",
      completed.returncode == 1 and "deliberate CLI step" in completed.stdout, completed.stdout)
# One tool's schema declares all four keys, so a client validating it can send any of them with any
# `mode`. A call that forwarded them all would answer `{"mode": "lessons", "commits": 3}` with the
# *default* depth - an argument the caller reads as honoured - so the key a mode does not read is
# refused by name instead. Two directions, because a single global allowlist would pass both.
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics",
                     '{"mode": "lessons", "commits": 3}'])
check("a key the chosen mode does not read is refused by name, not silently ignored",
      completed.returncode == 1 and "`mode` lessons does not read `commits`" in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics",
                     '{"mode": "retro", "json": true}'])
check("...for the mode that has no such switch either, so the refusal follows the mode",
      completed.returncode == 1 and "`mode` retro does not read `json`" in completed.stdout,
      completed.stdout)
completed = execute(["--root", str(lessons_root), "--call", "repo_diagnostics",
                     '{"mode": "lessons", "limit": 3, "json": true}'])
check("...while the keys the mode does read are still forwarded",
      completed.returncode == 0 and '"dead_ends"' in completed.stdout, completed.stdout)

# ------------------------------------------------------- the two numbers a retro acts on
# One call, two readings: which gate fails and which compaction probe keeps losing evidence.
retro_root = WORK / "retro"
(retro_root / "reports").mkdir(parents=True, exist_ok=True)
completed = execute(["--root", str(retro_root), "--call", "repo_diagnostics", '{"mode": "retro"}'])
check("repo_diagnostics retro answers both headings even with no history yet",
      "## Gates" in completed.stdout and "## Compaction probes" in completed.stdout, completed.stdout)
check("...and one missing history is not an error result, because the other still answered",
      completed.returncode == 0, completed.stdout)
(retro_root / "reports" / "gate_history.jsonl").write_text(
    json.dumps({"when": "2026-01-01T00:00:00", "mode": "fixture", "head": "abc",
                "gates": [{"name": "Unit tests (gdUnit4)", "status": "FAIL", "ms": 900}]}) + "\n"
    + json.dumps({"when": "2026-01-01T00:05:00", "mode": "fixture", "head": "abc",
                  "gates": [{"name": "Unit tests (gdUnit4)", "status": "PASS", "ms": 800}]}) + "\n",
    encoding="utf-8",
)
completed = execute(["--root", str(retro_root), "--call", "repo_diagnostics", '{"mode": "retro", "limit": 3}'])
check("...and a real history reaches the gate ranking through the call",
      "Unit tests (gdUnit4)" in completed.stdout and "sweep(s)" in completed.stdout, completed.stdout)

# ------------------------------------------------- the workflow scored, not just its numbers
# `repo_diagnostics` in `workflow` mode is the one call that judges the harness itself, and its argument is the
# replay depth. Reading the wrong key for it answers the *default* instead of failing, which is the
# silent shape a caller cannot notice - so the depth is pinned by its effect on the reported count,
# and a non-numeric depth is pinned as an error rather than a quiet fallback.
eval_schema = by_name.get("repo_diagnostics", {}).get("inputSchema", {})
eval_props = eval_schema.get("properties", {}) if isinstance(eval_schema, dict) else {}
eval_required = eval_schema.get("required", []) if isinstance(eval_schema, dict) else []
check("repo_diagnostics declares the mode, the depth and the json switch, and requires only mode",
      isinstance(eval_props, dict) and {"mode", "commits", "json", "limit"} <= set(eval_props)
      and eval_required == ["mode"],
      json.dumps(eval_props)[:300])

eval_root = WORK / "eval-workflow"
(eval_root / "GDTest").mkdir(parents=True, exist_ok=True)
(eval_root / "AGENTS.md").write_text("# agents\n", encoding="utf-8")
(eval_root / ".clinerules").write_text("# rules\n", encoding="utf-8")
# A suite has to exist, or `scoping` skips before it ever reads the history - and the depth is
# only observable in the commit count it reports.
(eval_root / "GDTest" / "NoteTest.gd").write_text("extends GdUnitTestSuite\n", encoding="utf-8")
# Three commits that touch no game code, so the depth the tool replayed is the only thing the
# detail can be reporting: reading the wrong key would answer 15 for both depths.
subprocess.run(["git", "-C", str(eval_root), "init", "-q"], capture_output=True, check=False)
for depth in range(3):
    (eval_root / f"note{depth}.md").write_text(f"note {depth}\n", encoding="utf-8")
    for git_arguments in (
        ["add", "."],
        ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", f"note {depth}", "-q"],
    ):
        subprocess.run(["git", "-C", str(eval_root), *git_arguments], capture_output=True, check=False)
completed = execute(["--root", str(eval_root), "--call", "repo_diagnostics", '{"mode": "workflow", "commits": 3}'])
check("a depth of 3 replays 3 commits, so the argument is read rather than defaulted",
      "last 3 commit(s)" in completed.stdout, completed.stdout)
completed = execute(["--root", str(eval_root), "--call", "repo_diagnostics", '{"mode": "workflow", "commits": 1}'])
check("...and a depth of 1 replays one, so the clamp is not swallowing the value",
      "last 1 commit(s)" in completed.stdout, completed.stdout)
completed = execute(["--root", str(eval_root), "--call", "repo_diagnostics", '{"mode": "workflow", "commits": "deep"}'])
check("a non-numeric depth is an error result, not a quiet fallback to the default",
      completed.returncode == 1 and "`commits` must be a number" in completed.stdout,
      completed.stdout[:300])

# --------------------------------------------------- a failure log read back, not dumped whole
# Every verbose step writes its whole log under reports/, so the evidence already exists on disk;
# pulling it back into the conversation as a file is the rot the cap exists to stop. The tool has to
# return the verdict-shaped lines and name no more, refuse a path outside the checkout the way
# read_symbol does, and answer a bare filename against the three log dirs.
log_root = WORK / "logtail"
(log_root / "reports" / "test-logs").mkdir(parents=True, exist_ok=True)
(log_root / "reports" / "test-logs" / "GDTest-changed-CardTest.log").write_text(
    "\n".join([
        "Godot Engine v4.7.stable",
        "running CardTest suite",
        "chatter " * 60,
        "FAILED: CardTest.gd:42 expected 3 but was 4",
        "at: _handle (res://GDTest/CardTest.gd:42)",
        "1 suite, 1 failed",
    ]) + "\n",
    encoding="utf-8",
)
listing = execute(["--root", str(log_root), "--call", "repo_log_tail", "{}"])
check("repo_log_tail with no log lists what reports/ holds",
      listing.returncode == 0 and "capture log(s)" in listing.stdout
      and "reports/test-logs/GDTest-changed-CardTest.log" in listing.stdout, listing.stdout)
read = execute(["--root", str(log_root), "--call", "repo_log_tail",
                '{"log": "GDTest-changed-CardTest.log"}'])
check("...and reading one returns the failure-shaped lines, not the whole file",
      "FAILED: CardTest.gd:42 expected 3 but was 4" in read.stdout
      and "at: _handle (res://GDTest/CardTest.gd:42)" in read.stdout
      and "Godot Engine v4.7.stable" not in read.stdout
      and "chatter" not in read.stdout, read.stdout)
check("...as a green result, because reading a log is not a red gate",
      read.returncode == 0, read.stdout)
(log_root / "reports" / "cmd-logs").mkdir(parents=True, exist_ok=True)
(log_root / "reports" / "cmd-logs" / "cmd-20880101-000000-000.log").write_text(
    "starting\nnothing wrong here\n", encoding="utf-8")
quiet = execute(["--root", str(log_root), "--call", "repo_log_tail",
                 '{"log": "cmd-20880101-000000-000.log"}'])
check("...a log with no verdict line still shows its tail rather than an empty pass",
      quiet.returncode == 0 and "no line matches the keep pattern" in quiet.stdout
      and "nothing wrong here" in quiet.stdout, quiet.stdout)
(WORK / "elsewhere.log").write_text("FATAL\n", encoding="utf-8")
escaped = execute(["--root", str(log_root), "--call", "repo_log_tail",
                   json.dumps({"log": str(WORK / "elsewhere.log")})])
check("...a log outside the checkout is refused, not read",
      escaped.returncode == 1 and "outside this checkout" in escaped.stdout, escaped.stdout)
missing = execute(["--root", str(log_root), "--call", "repo_log_tail", '{"log": "no-such.log"}'])
check("...and an unknown log is an error result that says to list them",
      missing.returncode == 1 and "no log matches" in missing.stdout, missing.stdout)

# A relative `..` traversal must not walk out either: the absolute case above proves one spelling,
# not the one a caller is likeliest to type.
traversal = execute(["--root", str(log_root), "--call", "repo_log_tail",
                     '{"log": "../elsewhere.log"}'])
check("...a relative `..` path that steps out is refused, not read",
      traversal.returncode == 1 and "outside this checkout" in traversal.stdout, traversal.stdout)

# The tool is auto-approved, so it may read only a capture log under reports/ - a file elsewhere in
# the checkout (an untracked secret, HANDOFF.md) is a different tool's target, not this one's.
(log_root / "notes.txt").write_text("SENSITIVE\n", encoding="utf-8")
inside = execute(["--root", str(log_root), "--call", "repo_log_tail", '{"log": "notes.txt"}'])
check("...a file inside the checkout but outside reports/ is refused, not read",
      inside.returncode == 1 and "not a capture log under reports/" in inside.stdout
      and "SENSITIVE" not in inside.stdout, inside.stdout)

# A caller can narrow the verdict set (a stack frame, one suite name) and a bad regex is named.
kept = execute(["--root", str(log_root), "--call", "repo_log_tail",
                json.dumps({"log": "GDTest-changed-CardTest.log", "keep": "expected 3"})])
check("...a custom `keep` regex selects the lines it names",
      kept.returncode == 0 and "FAILED: CardTest.gd:42 expected 3 but was 4" in kept.stdout
      and "1 suite, 1 failed" not in kept.stdout, kept.stdout)
bad_keep = execute(["--root", str(log_root), "--call", "repo_log_tail",
                    json.dumps({"log": "GDTest-changed-CardTest.log", "keep": "("})])
check("...and an invalid `keep` regex is an error result, not a crash",
      bad_keep.returncode == 1 and "not a valid regex" in bad_keep.stdout, bad_keep.stdout)

# A bare filename that lives in more than one log dir answers for the wrong file, so it must ask.
(log_root / "reports" / "test-logs" / "shared.log").write_text("FAILED: in test-logs\n", encoding="utf-8")
(log_root / "reports" / "cmd-logs" / "shared.log").write_text("FAILED: in cmd-logs\n", encoding="utf-8")
ambiguous = execute(["--root", str(log_root), "--call", "repo_log_tail", '{"log": "shared.log"}'])
check("...a bare filename in two log dirs is refused as ambiguous",
      ambiguous.returncode == 1 and "logs match" in ambiguous.stdout, ambiguous.stdout)

# An empty log is neither a failure nor a silent green: it is named as empty.
(log_root / "reports" / "cmd-logs" / "empty.log").write_text("", encoding="utf-8")
empty = execute(["--root", str(log_root), "--call", "repo_log_tail", '{"log": "empty.log"}'])
check("...an empty log reads as empty, not as a pass with nothing to show",
      empty.returncode == 0 and "is empty" in empty.stdout, empty.stdout)

# ---------------------------------------------------- the real-renderer capture, one call, no shell
# Every headless gate runs the dummy renderer, which rasterises nothing, so the pixels a player
# sees are only provable by the real one. The tool must refuse a checkout that has no runner of its
# own instead of launching something else, keep a capture inside reports/ (a `label` is one path
# segment, not a route out), and answer red when no manifest landed - a green result over a
# capture that never happened is the blindness the tool exists to end.
def capture_stub(root: pathlib.Path, shots: list[str], problems: list[str]) -> None:
    """A stand-in for the engine: writes the manifest a capture writes, into `--output-dir`.

    It copies `shot.png` from the working directory, the way the real runner writes its PNG, and
    it exits 0 even when the manifest records a problem - the real runner exits 1 there, and a
    verdict that leaned on the exit code would miss a manifest a wrapper or a resume made quiet.
    """
    (root / "Tools").mkdir(parents=True, exist_ok=True)
    manifest = json.dumps({
        "seed": 424242,
        "window": {"width": 2, "height": 2},
        "shots": [{"file": name, "bytes": 68} for name in shots],
        "failures": problems,
    }, indent=2)
    (root / "Tools" / "run_godot.ps1").write_text("\n".join([
        "$target = 'reports/ui-snapshots'",
        "for ($i = 0; $i -lt ($args.Count - 1); $i++) {",
        "    if ($args[$i] -eq '--output-dir') { $target = $args[$i + 1] }",
        "}",
        "$target = $target -replace '^res://', ''",
        "New-Item -ItemType Directory -Force -Path $target | Out-Null",
        "Copy-Item -Path 'shot.png' -Destination (Join-Path $target '01_consent_modal.png') -Force",
        "$manifest = @'",
        manifest,
        "'@",
        "Set-Content -Path (Join-Path $target 'manifest.json') -Value $manifest -Encoding utf8",
        "exit 0",
        "",
    ]), encoding="utf-8")


capture_root = WORK / "ui-capture"
capture_root.mkdir(parents=True, exist_ok=True)
refused = execute(["--root", str(capture_root), "--call", "repo_ui_snapshot", "{}"])
check("repo_ui_snapshot refuses a checkout without its own runner instead of launching one",
      refused.returncode == 1 and "run_godot.ps1" in refused.stdout, refused.stdout)

guard_root = WORK / "ui-guard"
(guard_root / "Tools").mkdir(parents=True, exist_ok=True)
(guard_root / "Tools" / "run_godot.ps1").write_text("exit 2\n", encoding="utf-8")
escaping = execute(["--root", str(guard_root), "--call", "repo_ui_snapshot", '{"label": "../elsewhere"}'])
check("...a label that steps out of reports/ is refused before anything is captured",
      escaping.returncode == 1 and "one path segment" in escaping.stdout, escaping.stdout)
unpaired = execute(["--root", str(guard_root), "--call", "repo_ui_snapshot", '{"compare_to": "before"}'])
check("...and a diff with no capture of its own is refused, not run against one directory",
      unpaired.returncode == 1 and "needs a `label`" in unpaired.stdout, unpaired.stdout)
# Diffing a directory against itself is a guaranteed 0 changed pixels, which reads as proof that
# nothing moved - the one answer this tool must never give for free.
same_side = execute(["--root", str(guard_root), "--call", "repo_ui_snapshot",
                     '{"label": "before", "compare_to": "before"}'])
check("...and a capture diffed against itself is refused, not answered with 0 changed pixels",
      same_side.returncode == 1 and "itself" in same_side.stdout, same_side.stdout)
silent = execute(["--root", str(guard_root), "--call", "repo_ui_snapshot", "{}"])
check("...a capture that wrote no manifest reads as a red result, not a green one",
      silent.returncode == 1 and "did not finish" in silent.stdout, silent.stdout)
check("...and every red result still carries the tool's own `next:` line",
      "next:" in silent.stdout, silent.stdout)

# The listing is the half that matters after a successful run: the caller opens a shot instead of
# inferring the layout, so the manifest's own names have to travel back.
manifest_root = WORK / "ui-manifest"
compare_snapshots.write_png(manifest_root / "shot.png", 2, 2, bytes([12, 34, 56, 255] * 4))
capture_stub(manifest_root, ["01_consent_modal.png", "02_battle_turn_start.png"], [])
listed = execute(["--root", str(manifest_root), "--call", "repo_ui_snapshot", "{}"])
check("...a finished capture names every shot it wrote, so the caller can open one",
      (listed.returncode == 0 and "reports/ui-snapshots/02_battle_turn_start.png" in listed.stdout
       and "read_files" in listed.stdout) if shell else ("PowerShell" in listed.stdout),
      listed.stdout)
check("...as a green result, because a written manifest is a finished capture",
      (listed.returncode == 0 and "FAILED:" not in listed.stdout)
      if shell else ("PowerShell" in listed.stdout),
      listed.stdout)
truncated = execute(["--root", str(manifest_root), "--call", "repo_ui_snapshot", '{"limit": 1}'])
check("...and `limit` shortens the listing without hiding the shots it left out",
      ("... 1 more shot(s)" in truncated.stdout) if shell else ("PowerShell" in truncated.stdout),
      truncated.stdout)

# A capture that rendered but failed a sanity check wrote a manifest with `failures` in it: the
# shots are still named (the frame is the evidence) and the call is red, so the failure cannot be
# mistaken for a pass with a short listing.
capture_stub(manifest_root, ["01_consent_modal.png"],
             ["03_ultimate_callout.png: only 3 distinct sampled colours - the frame is blank"])
blank = execute(["--root", str(manifest_root), "--call", "repo_ui_snapshot", "{}"])
check("...and a blank frame is a red result that says which shot failed",
      (blank.returncode == 1 and "the frame is blank" in blank.stdout)
      if shell else ("PowerShell" in blank.stdout),
      blank.stdout)

# A manifest left by an earlier run is the subtle failure: the capture dies before its first shot,
# the old file is still readable, and the tool would report another run's shots as this one's.
# Clearing it first is what makes a readable manifest mean "this run finished".
stale_root = WORK / "ui-stale"
(stale_root / "Tools").mkdir(parents=True, exist_ok=True)
(stale_root / "Tools" / "run_godot.ps1").write_text("exit 0\n", encoding="utf-8")
(stale_root / "reports" / "ui-snapshots").mkdir(parents=True, exist_ok=True)
(stale_root / "reports" / "ui-snapshots" / "manifest.json").write_text(json.dumps({
    "seed": 424242,
    "window": {"width": 1280, "height": 720},
    "shots": [{"file": "99_stale.png", "bytes": 1}],
    "failures": [],
}), encoding="utf-8")
stale = execute(["--root", str(stale_root), "--call", "repo_ui_snapshot", "{}"])
check("...a manifest from an earlier run is not passed off as this capture's shots",
      stale.returncode == 1 and "did not finish" in stale.stdout and "99_stale.png" not in stale.stdout,
      stale.stdout)

# `compare_to` is the refactor proof, so both halves are pinned: the diff runs over the two labelled
# captures, and a diff cannot launder a shot the manifest refused into a green result.
compare_root = WORK / "ui-compare"
compare_snapshots.write_png(compare_root / "shot.png", 2, 2, bytes([12, 34, 56, 255] * 4))
capture_stub(compare_root, ["01_consent_modal.png"], [])
execute(["--root", str(compare_root), "--call", "repo_ui_snapshot", '{"label": "before"}'])
unchanged = execute(["--root", str(compare_root), "--call", "repo_ui_snapshot",
                     '{"label": "after", "compare_to": "before"}'])
check("...`compare_to` runs the pixel diff over both labelled captures",
      (unchanged.returncode == 0 and "1 shot(s) compared, 0 over tolerance" in unchanged.stdout
       and "reports/ui-snapshots/after/01_consent_modal.png" in unchanged.stdout)
      if shell else ("PowerShell" in unchanged.stdout),
      unchanged.stdout)

capture_stub(compare_root, ["01_consent_modal.png"], ["01_consent_modal.png: the frame is blank"])
flawed = execute(["--root", str(compare_root), "--call", "repo_ui_snapshot",
                  '{"label": "flawed", "compare_to": "before"}'])
check("...and a diff cannot launder a failed shot into a green result",
      (flawed.returncode == 1 and "the frame is blank" in flawed.stdout)
      if shell else ("PowerShell" in flawed.stdout),
      flawed.stdout)

# ------------------------------------------------------------- the background job runner
# The turn that stopped here polled a 277 s sweep through a launcher whose "still running" answer is a
# non-zero exit code: eight "failed" polls in a row, and the harness cut the turn. So the two halves
# pinned are the two that fix it - a job still running is a green result, a finished FAIL is still red.
bg_root = WORK / "bg"
(bg_root / "Tools").mkdir(parents=True, exist_ok=True)
(bg_root / "Tools" / "stub.ps1").write_text("Write-Output 'bg-stub-ran'\nexit 0\n", encoding="utf-8")
(bg_root / "Tools" / "slow.ps1").write_text("Start-Sleep 6\nWrite-Output 'slow-finished'\nexit 0\n",
                                            encoding="utf-8")
(bg_root / "Tools" / "bad.ps1").write_text("Write-Output 'FAILED: stub gate'\nexit 1\n", encoding="utf-8")


def launched_job(output: str) -> str:
    """The job id a `mode=run` answer printed, or `""` so the check below says why."""
    found = re.search(r"bg_run: started (\S+)", output)
    return found.group(1) if found else ""


def bg_call(arguments: dict[str, object]) -> subprocess.CompletedProcess[str]:
    return execute(["--root", str(bg_root), "--call", "repo_bg_run", json.dumps(arguments)])


sys.path.insert(0, str(SCRIPT.parent))


def wait_budget(transport: str, arguments: dict[str, object]) -> int:
    """The seconds the server would let one `mode=wait` hold the call open."""
    # Imported inside the function, not at the top: every other case drives the real process, and a
    # module-level import here would be an `E402` in a file whose imports come first.
    import repo_mcp

    return repo_mcp.bg_wait_budget(transport, arguments)


check("a wait defaults to one call inside a 60 s client budget", wait_budget("mcp", {}) == 45)
check("...one wait can cover a whole sweep once the client timeout allows it",
      wait_budget("mcp", {"wait": 200}) == 200)
check("...and no argument can hold a call past the ceiling", wait_budget("mcp", {"wait": 9999}) == 240)
check("a --call runs inside the shell's 30 s, so its wait is capped at the launcher's 20 s",
      wait_budget("cli", {"wait": 240}) == 20)
check("...and a bare --call wait is that cap, not the MCP default", wait_budget("cli", {}) == 20)


def poll_suffix(transport: str, seconds: int) -> str:
    """The note a poll appends when its transport's cap, not the job, ended it."""
    import repo_mcp

    return repo_mcp.bg_poll_suffix(transport, seconds)


# The suffix is a *reason*, so it is only true when the cap is what shortened the wait: a poll that
# came back after the two seconds it asked for named the 20 s ceiling anyway, which reads as the tool
# having failed to wait rather than as the job still running.
check("a --call wait shorter than the cap is reported without claiming a cap",
      poll_suffix("cli", 2) == "")
check("...one that reached the cap says so, because that is why it came back early",
      "capped at 20s" in poll_suffix("cli", 20))
check("...and an MCP wait names no shell cap it does not live under", poll_suffix("mcp", 200) == "")


def child_path_keys() -> list[str]:
    """The `PATH` spellings one child shell would be handed, as `child_environment()` builds them."""
    import repo_mcp

    return [key for key in repo_mcp.child_environment() if key.lower() == "path"]


# One key, spelled `PATH`. Windows treats an environment block as case-insensitive but sorts it
# byte-wise, so an inherited `Path` beside a computed `PATH` are two entries and the one sorting last
# wins inside the child - which is how a toolchain present on the machine reads as absent to a gate,
# the same way a server started before Git existed reported `git not found on PATH`.
path_keys = child_path_keys()
check("the child environment carries exactly one PATH key, whatever spelling the host used",
      len(path_keys) == 1 and path_keys[0] == "PATH", str(path_keys))


def next_hint(transport: str, arguments: dict[str, object]) -> str:
    """The poll a running answer tells the caller to make next."""
    import repo_mcp

    return repo_mcp.bg_next_hint(transport, arguments)


# The recovery is a *command*, not a sentiment: it carries the job, the budget the caller just proved it
# can hold and a counter, so following it cannot reproduce the call that printed it. A hint that repeated
# the call was the second shape of the stall: five identical waits in a row is what the guard reads.
hint = next_hint("mcp", {"job": "bg-x"})
check("a running answer names the next poll as a call the caller can make",
      '"mode":"wait"' in hint and '"job":"bg-x"' in hint and '"wait":45' in hint, hint)
check("...carrying a counter, so the next call is spelled differently from this one",
      '"poll":2' in hint, hint)
check("...counted from the poll the caller admitted to", '"poll":6' in next_hint("mcp", {"job": "bg-x", "poll": 5}),
      next_hint("mcp", {"job": "bg-x", "poll": 5}))
check("...inside the transport's own cap, so the hint is a call that survives its carrier",
      '"wait":20' in next_hint("cli", {"wait": 240}), next_hint("cli", {"wait": 240}))
# SYNC: the ceiling Tools/bg_run.ps1 prints (RT-08); past it the hint names mode=tail.
ceiling_hint = next_hint("mcp", {"job": "bg-x", "poll": 6})
check("...and past five polls the answer is a verdict, not a sixth poll",
      ceiling_hint.startswith("verdict:") and '"mode":"tail"' in ceiling_hint and "bg-x" in ceiling_hint,
      ceiling_hint)
check("...counting the polls the caller admitted to", "polled 6 time" in ceiling_hint, ceiling_hint)


started = bg_call({"mode": "run", "command": "Tools/stub.ps1"})
first_job = launched_job(started.stdout)
check("repo_bg_run launches the command that outlives the shell budget",
      started.returncode == 0 and bool(first_job), started.stdout)
# WHY: an MCP caller cannot type a shell poll, so the launch answer must not name one.
check("...naming the numbered wait that reads its job, not a shell poll line it cannot type",
      '"mode":"wait"' in started.stdout and f'"job":"{first_job}"' in started.stdout
      and '"poll":1' in started.stdout and "pwsh -File Tools/bg_run.ps1" not in started.stdout
      and "-PollSeq" not in started.stdout, started.stdout)
finished = bg_call({"mode": "wait", "job": first_job, "wait": 30})
check("...and mode=wait reads the finished job as a green result",
      finished.returncode == 0 and "PASS exit=0" in finished.stdout, finished.stdout)

slow = bg_call({"mode": "run", "command": "Tools/slow.ps1"})
slow_job = launched_job(slow.stdout)
check("a job longer than one poll still hands back its id immediately", bool(slow_job), slow.stdout)
running = bg_call({"mode": "wait", "job": slow_job, "wait": 2})
check("...a job still running is a successful read, not an error result",
      running.returncode == 0 and "RUNNING" in running.stdout, running.stdout)
check("...saying it is still running, and naming the numbered call that reads it again",
      "still running" in running.stdout and '"poll":2' in running.stdout, running.stdout)
# WHY: a shell poll line inside an MCP answer names something the caller cannot type.
check("...and carrying no shell poll line the MCP caller cannot type",
      "-PollSeq" not in running.stdout and "with -Poll" not in running.stdout, running.stdout)
check("...and a wait that came back after the 2 s it asked for claims no cap it never hit",
      "polled about 2s" in running.stdout and "capped at" not in running.stdout, running.stdout)
check("...with a slice the launcher accepts without clamping, so no poll pays a warning",
      "leaves no room in a 30 s caller budget" not in running.stdout, running.stdout)
landed = bg_call({"mode": "wait", "job": slow_job, "wait": 30})
check("...and the same wait reads PASS once the job finishes", landed.returncode == 0
      and "PASS exit=0" in landed.stdout, landed.stdout)

failed = bg_call({"mode": "run", "command": "Tools/bad.ps1"})
failed_job = launched_job(failed.stdout)
bad = bg_call({"mode": "wait", "job": failed_job, "wait": 30})
check("...while a finished FAIL stays a red result that carries its recovery line",
      bad.returncode == 1 and "FAIL exit=1" in bad.stdout and "next:" in bad.stdout, bad.stdout)
refused = bg_call({"mode": "bogus"})
check("...and an unknown mode names the five it accepts",
      refused.returncode == 1 and "must be run" in refused.stdout, refused.stdout)
# WHY: the refusal is the only instruction a model has left, so it carries the JSON to send.
missing_command = bg_call({"mode": "run"})
check("...and mode=run without `command` hands back the shape to send, not a field name",
      missing_command.returncode == 1
      and '"command":"Tools/preflight.ps1 -Summary"' in missing_command.stdout,
      missing_command.stdout)

# ------------------------------------------------- the transcript a /smol replaced
# `/smol` keeps the narrative and drops the evidence; the transcript is where the evidence still is.
# Reaching it through a shell call costs a 30 s-timeout invocation and a quoting rule at exactly the
# turn with no attention left, so it is a tool, and the two rituals that follow a compaction - judge
# the summary, then paste the card that resumes - are one call rather than two a tired turn forgets.
# The history lives *outside* the fixture checkout, the way a client's task store does: an untracked
# file inside it would be a changed path, and the artifact probe would then demand the summary name
# the fixture's own transcript - a REDO about evidence the summary was never shown.
search_entry = by_name.get("repo_transcript_search", {})
search_schema = search_entry.get("inputSchema", {})
search_props = search_schema.get("properties", {}) if isinstance(search_schema, dict) else {}
search_notes = search_entry.get("annotations", {})
check("repo_transcript_search is advertised as read-only, so a client may auto-approve it",
      isinstance(search_props, dict) and "pattern" in search_props
      and isinstance(search_notes, dict) and search_notes.get("readOnlyHint") is True,
      json.dumps(search_entry)[:300])
check("...and it requires no key, so listing the task dirs is a callable mode too",
      isinstance(search_schema, dict) and not search_schema.get("required", []),
      json.dumps(search_schema)[:300])
check("...while after_compact is in the mode enum and in the refusal's own list",
      "after_compact" in mode_enum and "after_compact" in json.dumps(bad_mode),
      json.dumps(bad_mode)[:300])
probe_command, card_command = repo_mcp.after_compact_commands("pwsh", pathlib.Path("."))
check("after_compact probes the summary before it prints the card that resumes",
      "verify_summary.py" in probe_command[1] and probe_command[-1] == "--patch"
      and card_command[-1] == "-Reanchor", str([probe_command, card_command]))

search_root = WORK / "search-bundle"
(search_root / "reports").mkdir(parents=True, exist_ok=True)
(search_root / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\n", encoding="utf-8"
)
for arguments in (
    ["init", "-q"],
    ["add", "-A"],
    ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
):
    subprocess.run(["git", "-C", str(search_root), *arguments], capture_output=True, check=False)
history_dir = WORK / "search-history"
task = history_dir / "task-1"
task.mkdir(parents=True, exist_ok=True)
(task / "api_conversation_history.json").write_text(
    json.dumps([
        {"role": "user", "content": f"work in {search_root.as_posix()}"},
        {"role": "assistant", "content": "the insert failed: duplicate key violates unique constraint"},
        {"role": "user", "content": "Summarise this session.\n\n## Session intent\n- <the goal>\n\n"
                                    "## Next step\n- <file>: <the one edit>\n"},
        {"role": "assistant", "content": (
            "## Session intent\n- recover what /smol dropped\n\n"
            "## State\n- Gates: 1 PASS\n\n"
            "## Next step\n- Tools/repo_mcp.py: name the new mode\n"
        )},
    ]),
    encoding="utf-8",
)
# Both escape hatches are pinned to the fixture: the client's real history would otherwise answer for
# whatever checkout this machine last worked in, which is the leak the checkout test exists to stop.
saved_task_dir = os.environ.get("CLINE_TASK_DIR")
saved_session_db = os.environ.get("CLINE_SESSION_DB")
os.environ["CLINE_TASK_DIR"] = str(history_dir)
os.environ["CLINE_SESSION_DB"] = str(WORK / "absent-session-index.db")
try:
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search",
                         json.dumps({"pattern": "unique constraint"})])
    check("repo_transcript_search finds a line the summary dropped, in one call",
          completed.returncode == 0 and "unique constraint" in completed.stdout, completed.stdout)
    check("...and counts what it found instead of returning the whole transcript",
          "match(es) in" in completed.stdout, completed.stdout)
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search",
                         json.dumps({"list": True})])
    check("...and listing names the task dirs, so an empty search is not the only answer",
          completed.returncode == 0 and "task-1" in completed.stdout, completed.stdout)
    completed = execute(["--root", str(search_root), "--call", "repo_session",
                         '{"mode": "after_compact"}'])
    if shell:
        check("after_compact judges the summary and hands over the card in the same call",
              completed.returncode == 0 and "## The five probes" in completed.stdout
              and "## The card" in completed.stdout and "anchor:" in completed.stdout,
              completed.stdout + completed.stderr)
        check("...reading the verdict out of the client's own transcript, no clipboard in the loop",
              "KEPT" in completed.stdout and "transcript:" in completed.stdout,
              completed.stdout + completed.stderr)
    else:
        check("after_compact says it needs PowerShell instead of answering half a call",
              "PowerShell" in completed.stdout, completed.stdout + completed.stderr)
    # The edges a hurried turn meets first, and each has a different repair: a pattern that is not a
    # regex, one that is literal text, one that only matches in another case, and a call with no
    # pattern at all. A tool that answered all four with "no matches" would send the turn away from
    # the transcript with a green flag on it.
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search",
                         json.dumps({"pattern": "["})])
    check("a pattern that is not a regex is a refused call naming the `fixed` escape hatch",
          completed.returncode == 1 and "`fixed`" in completed.stdout, completed.stdout)
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search",
                         json.dumps({"pattern": "duplicate key", "ignore_case": True})])
    check("...ignore_case finds a line the transcript spells in another case",
          completed.returncode == 0 and "duplicate key" in completed.stdout, completed.stdout)
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search",
                         json.dumps({"pattern": "unique constraint", "fixed": True})])
    check("...and `fixed` searches the text literally instead of compiling it",
          completed.returncode == 0 and "unique constraint" in completed.stdout, completed.stdout)
    completed = execute(["--root", str(search_root), "--call", "repo_transcript_search", "{}"])
    check("...while a call with neither a pattern nor `list` is refused, not answered empty",
          completed.returncode == 1 and "`pattern`" in completed.stdout, completed.stdout)

    # A summary that lost a path is the case `after_compact` exists to catch, and the repair has to
    # arrive in the same answer: `/smol` writes only into the conversation, so a REDO answered with
    # "re-run /smol" asks for a second summary over a transcript that is already gone.
    redo_root = WORK / "search-redo"
    (redo_root / "reports").mkdir(parents=True, exist_ok=True)
    (redo_root / "reports" / "last_gate_summary.txt").write_text(
        "# fixture\nPASS\tCompile all scripts\t\n", encoding="utf-8"
    )
    (redo_root / "reports" / "smol_keep.txt").write_text(
        "path\tTools/transcript_search.py\n", encoding="utf-8"
    )
    for git_arguments in (
        ["init", "-q"],
        ["add", "-A"],
        ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
    ):
        subprocess.run(["git", "-C", str(redo_root), *git_arguments], capture_output=True, check=False)
    redo_task = history_dir / "task-2"
    redo_task.mkdir(parents=True, exist_ok=True)
    (redo_task / "api_conversation_history.json").write_text(
        json.dumps([
            {"role": "user", "content": f"continue in {redo_root.as_posix()}"},
            {"role": "assistant", "content": (
                "## Session intent\n- judge a summary right after /smol\n\n"
                "## State\n- Gates: 1 PASS\n\n"
                "## Next step\n- Tools/repo_mcp.py: name the repair\n"
            )},
        ]),
        encoding="utf-8",
    )
    completed = execute(["--root", str(redo_root), "--call", "repo_session", '{"mode": "after_compact"}'])
    check("a summary that lost a path is a red after_compact result, not a green card",
          completed.returncode == 1 and "REDO" in completed.stdout, completed.stdout)
    check("...whose answer still carries both the addendum that repairs it and the card that resumes",
          "## Missing evidence addendum" in completed.stdout and "## The card" in completed.stdout,
          completed.stdout)
    check("...and one recovery line naming the paste, not the generic resume advice",
          "next: paste the `## Missing evidence addendum`" in completed.stdout
          and "start with mode=resume" not in completed.stdout, completed.stdout)
finally:
    for name, saved in (("CLINE_TASK_DIR", saved_task_dir), ("CLINE_SESSION_DB", saved_session_db)):
        if saved is None:
            os.environ.pop(name, None)
        else:
            os.environ[name] = saved

# --------------------------------------------- the task total across a compaction (RT-19)
# The window reading restarts at a compaction, which is right for a transcript that was replaced.
# The task keeps spending, so the same two ceilings are held against every row since the session
# began; without that, a marker turned 90k already spent into a green card reading 200 characters.
pressure_root = WORK / "task-pressure"
(pressure_root / "reports").mkdir(parents=True, exist_ok=True)
now = int(datetime.datetime.now().timestamp())
pressure_rows: list[dict[str, object]] = []
for index in range(30):
    pressure_rows.append({"at": now - 900 + index, "tool": "read_files", "chars": 3_000})
pressure_rows.append({"at": now - 120, "tool": repo_mcp.COMPACT_MARKER, "chars": 0})
pressure_rows.append({"at": now - 60, "tool": "read_files", "chars": 100})
pressure_rows.append({"at": now - 30, "tool": "repo_search", "chars": 100})
(pressure_root / "reports" / "context_pressure.jsonl").write_text(
    "".join(json.dumps(row) + "\n" for row in pressure_rows), encoding="utf-8"
)
window = repo_mcp.pressure_totals(pressure_root)
task = repo_mcp.task_pressure_totals(pressure_root)
task_line = repo_mcp.pressure_line(pressure_root)
check("the window reading restarts at a compaction, as it must for a replaced transcript",
      window == (2, 200, 100), str(window))
check("...while the task total keeps the 90k already spent, marker rows excluded",
      task == (32, 90_200), str(task))
check("...so the card names the spend the reset would otherwise have hidden",
      "task:" in task_line and "about 90k characters" in task_line, task_line)
# With no compaction the window *is* the task, so the card warns once in the window's own voice -
# a second line saying the same amount is one a reader learns to skip.
plain_root = WORK / "task-pressure-plain"
(plain_root / "reports").mkdir(parents=True, exist_ok=True)
(plain_root / "reports" / "context_pressure.jsonl").write_text(
    "".join(
        json.dumps({"at": now - 300 + index, "tool": "read_files", "chars": 3_000}) + "\n"
        for index in range(30)
    ),
    encoding="utf-8",
)
plain = repo_mcp.pressure_line(plain_root)
check("a session with no compaction warns once, and not in a duplicate task voice",
      plain.startswith("context:") and "task:" not in plain, plain)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
