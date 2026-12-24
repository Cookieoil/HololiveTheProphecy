#!/usr/bin/env python3
"""What the steering documents cost a context window, and which one is spending it.

    python Tools/context_budget.py
    python Tools/context_budget.py --strict
    python Tools/context_budget.py --audit
    python Tools/context_budget.py --tools
    python Tools/context_budget.py --root <checkout>

Why this exists: the context window is a budget every turn pays into, and the documents loaded on
*every* turn are the only ones charged again on each request. Anthropic's *Effective Context
Engineering* names the failure - recall degrades as the window fills, so the fix is the smallest
set of high-signal tokens, not more prose - and it is invisible without a measurement: nobody
notices a steering file that grew 2 KB, because that is one paragraph.

So the tool answers three questions in one screen: what the always-loaded docs cost (with the byte
caps `Tools/line_godot_slop.py` enforces, read from that module so the two cannot disagree), what
the on-demand library costs when it is *not* loaded (free until its branch fires), and how long the
session note has grown - a `HANDOFF.md` that became a transcript is a second conversation the next
session reads before it can work.

`--tools` answers the fourth: the MCP registry is charged on every request whether or not a tool is
called, so a tool nobody reaches is a permanent tax nothing else measures. The count comes from
`reports/context_pressure.jsonl`, which `Tools/repo_mcp.py` writes once per call - so retirement is
a decision backed by what real sessions did, not by what a reader remembers using.

Approximate tokens are bytes / 4, which is close enough for English prose and deliberately not a
tokenizer: the number exists to compare files against each other and against the cap, not to
predict a bill.

Exit codes: 0 every document is inside its budget, 1 a cap is exceeded (always-loaded docs always,
the advisory caps only under `--strict`), 2 the root is not a directory.
"""

from __future__ import annotations

import argparse
import fnmatch
import importlib.util
import json
import os
import pathlib
import re
import sys

# The always-loaded docs: charged on every turn, and hard-capped by the anti-slop lint.
ALWAYS = (".clinerules", "AGENTS.md")
# Read on demand, so free until their branch fires - listed because a reader deciding where to put
# a paragraph needs to see how much room the on-demand side already has.
ON_DEMAND = (
    ".agents/feature-map.md",
    "GLOSSARY.md",
    "Docs/CODEBASE_MAP.md",
)
BRANCH_RULES = pathlib.Path(".cline") / "rules"
WORKFLOWS_DIR = pathlib.Path(".cline") / "workflows"
SKILLS_DIR = pathlib.Path(".agents") / "skills"
SESSION_STATE = ("HANDOFF.md", "PLAN.md")
# The MCP server whose `tools/list` reply is charged on every request, not only when a tool is
# called: a client advertises every schema up front, so the registry is a second always-loaded
# document - one that no byte cap in the anti-slop lint has ever measured.
MCP_SERVER = pathlib.Path("Tools") / "repo_mcp.py"
# Advisory ceiling, in the same spirit as the caps below. Anthropic's *Writing effective tools for
# agents* and Cursor's *Dynamic context discovery* are the reason it exists: a tool that nobody
# calls still costs its schema on every turn, so growth here is a tax no reviewer of the tool's own
# diff would notice. Set just above this checkout's measured registry rather than at a round number,
# because a ceiling nobody can approach is a rubber stamp: the tool descriptions were trimmed to
# one line each to buy it, and the next paragraph has to earn its bytes against this number.
MCP_CAP = 16_000
# The server's own measurement of what it has spent this session: one row per call with the size of
# the answer. `Tools/repo_mcp.py` writes it, and reading it back is what turns "which of these tools
# tools earns its schema" from an opinion into a count.
PRESSURE_LOG = pathlib.Path("reports") / "context_pressure.jsonl"
# The row `repo_mcp.py --mark-compaction` writes: a session boundary, not a tool call.
COMPACT_MARKER = "compact"
# Names printed in the never-called list before the rest becomes a count, so the audit stays a screen
# however large the registry grows.
UNUSED_SHOWN = 14
# Advisory ceilings. A branch rule is only loaded when its branch fires, so the cap is a nudge; a
# note that outgrew one screen is the failure this file exists to make visible.
ON_DEMAND_CAP = 12_000
SESSION_CAP = 6_000
BYTES_PER_TOKEN = 4
LABEL_WIDTH = 22
HEADROOM_WARN_RATIO = 0.95
FRONTMATTER_PATH = re.compile(r'^\s*-\s*["\']?([^"\']+)["\']?\s*\Z')
DUP_MIN_CHARS = 70


def steering_caps() -> dict[str, int]:
    """The always-loaded caps, read from the anti-slop lint so the two can never disagree."""
    tools = pathlib.Path(__file__).resolve().parent
    if str(tools) not in sys.path:
        sys.path.insert(0, str(tools))
    from line_godot_slop import STEERING_DOC_CAPS  # imported here because sys.path goes first

    return dict(STEERING_DOC_CAPS)


def measure(path: pathlib.Path) -> int | None:
    """The bytes a document costs, or None when it is not there."""
    if not path.is_file():
        return None
    return len(path.read_bytes())


def load_mcp_server(root: pathlib.Path) -> object | None:
    """The MCP server imported by path, never started: importing it only builds the registry."""
    server = root / MCP_SERVER
    if not server.is_file():
        return None
    spec = importlib.util.spec_from_file_location("context_budget_repo_mcp", server)
    if spec is None or spec.loader is None:
        return None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def tool_schema_bytes(root: pathlib.Path) -> int | None:
    """The bytes the MCP server's `tools/list` reply costs, or None when this tree has no server.

    Read from the server's own registry rather than from a copy of the number, because that is what
    the client receives: `json.dumps(...)` of the same payload, compactly, since the indentation of
    the `--list-tools` debug mode is whitespace no client is sent. The module is imported by path and
    never executed as a server - importing it only builds the registry.
    """
    module = load_mcp_server(root)
    if module is None:
        return None
    payload = json.dumps({"tools": module.tool_list()}, ensure_ascii=False, separators=(",", ":"))
    return len(payload.encode("utf-8"))


def tool_names(root: pathlib.Path) -> list[str]:
    """Every tool the server advertises, or `[]` when this tree has no server."""
    module = load_mcp_server(root)
    if module is None:
        return []
    registry = module.tool_list()
    return [str(entry.get("name")) for entry in registry if isinstance(entry, dict)]


def tool_usage(root: pathlib.Path) -> dict[str, tuple[int, int]] | None:
    """`tool -> (calls, characters)` from the server's own pressure log, or None when it is absent.

    None and an empty dict are different answers: no log means nothing was ever measured, while a log
    with no call rows means a session that only compacted. A `compact` row is a session boundary, not
    a call, so counting it would invent a tool nobody called.
    """
    log = root / PRESSURE_LOG
    if not log.is_file():
        return None
    usage: dict[str, tuple[int, int]] = {}
    try:
        lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    except OSError:
        return None
    for line in lines:
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(row, dict):
            continue
        tool = row.get("tool")
        chars = row.get("chars")
        if not isinstance(tool, str) or tool == COMPACT_MARKER:
            continue
        calls, total = usage.get(tool, (0, 0))
        usage[tool] = (calls + 1, total + (int(chars) if isinstance(chars, (int, float)) else 0))
    return usage


def print_tool_audit(root: pathlib.Path) -> None:
    """Which advertised tools this checkout actually calls, and which only cost their schema.

    Addy Osmani's *Audit your Agent files* is the rule: installing a tool and keeping it forever are
    separate decisions, and the registry is charged on every request whether or not a tool is called.
    The count comes from the server's own pressure log, so a tool retired here is one a whole day of
    real sessions never reached - not one a reader happened not to remember using.
    """
    names = tool_names(root)
    usage = tool_usage(root)
    print("")
    print("MCP tool audit (--tools):")
    if not names:
        print("  no MCP server in this tree, so there is no registry to audit")
        return
    if usage is None:
        print(f"  {PRESSURE_LOG.as_posix()} is absent - no tool call has been measured here yet")
        print("  (run a session through the server, then read this back)")
        return
    if not usage:
        print(f"  {PRESSURE_LOG.as_posix()} holds no call rows yet")
    else:
        ranked = sorted(usage.items(), key=lambda item: (-item[1][1], item[0]))
        advertises = [name for name in names if name in usage]
        print(f"  called {len(advertises)} of {len(names)} advertised tool(s):")
        for tool, (calls, chars) in ranked:
            print(f"    {tool:<22} {calls:>4} call(s)  {tokens(chars):>7} tok  ({chars:,} chars)")
    unused = [name for name in names if name not in usage]
    if unused:
        shown = ", ".join(unused[:UNUSED_SHOWN])
        more = f" ... +{len(unused) - UNUSED_SHOWN} more" if len(unused) > UNUSED_SHOWN else ""
        print(f"  never called in this log: {shown}{more}")
        print("  each still costs its schema on every request: retire one from the registry and its")
        print("  runbook row only when a real task never reaches it, not because one week did not")
    else:
        print("  every advertised tool has been called, so the registry is earning its bytes")


def tokens(size: int) -> str:
    """The rough token count, rounded, as a column string."""
    return f"{round(size / BYTES_PER_TOKEN):,}"


def row(label: str, path: pathlib.Path, cap: int | None, group: str) -> dict[str, object]:
    return {"label": label, "path": path, "bytes": measure(path), "cap": cap, "group": group}


def collect(root: pathlib.Path) -> list[dict[str, object]]:
    """Every document the report measures, in the order a reader scans them."""
    caps = steering_caps()
    rows = [row(name, root / name, caps.get(name), "always") for name in ALWAYS]
    rows += [row(name, root / name, ON_DEMAND_CAP, "demand") for name in ON_DEMAND]
    rules = root / BRANCH_RULES
    if rules.is_dir():
        rows += [
            row((BRANCH_RULES / rule.name).as_posix(), rule, ON_DEMAND_CAP, "demand")
            for rule in sorted(rules.glob("*.md"))
        ]
    rows += [row(name, root / name, SESSION_CAP, "session") for name in SESSION_STATE]
    # Last, because it is the one budget a reader has never seen counted: the MCP registry is
    # charged on every request even when no tool is called.
    rows.append({
        "label": MCP_SERVER.as_posix(),
        "path": root / MCP_SERVER,
        "bytes": tool_schema_bytes(root),
        "cap": MCP_CAP,
        "group": "mcp",
    })
    return rows


def status(entry: dict[str, object]) -> str:
    """`ok`, `over`, `absent`, or `advisory` - the verdict printed in the last column."""
    size = entry["bytes"]
    if size is None:
        return "absent"
    cap = entry["cap"]
    if cap is None:
        return "advisory"
    return "ok" if int(size) <= int(cap) else "over"


def overruns(rows: list[dict[str, object]], strict: bool) -> list[dict[str, object]]:
    """The rows that fail: an always-loaded doc past its cap, and (under `--strict`) the rest."""
    failed: list[dict[str, object]] = []
    for entry in rows:
        verdict = status(entry)
        if verdict == "over" and (entry["group"] == "always" or strict):
            failed.append(entry)
        elif verdict == "absent" and strict and entry["group"] == "always":
            failed.append(entry)
    return failed


def print_group(title: str, entries: list[dict[str, object]]) -> None:
    """One titled block; an absent document prints as `absent` rather than as a zero."""
    if not entries:
        return
    print("")
    print(title)
    for entry in entries:
        size = entry["bytes"]
        cap = entry["cap"]
        label = str(entry["label"])
        if size is None:
            print(f"  {label:<{LABEL_WIDTH}}  absent")
            continue
        cap_text = f"cap {int(cap):>7,}" if cap is not None else " " * 11
        print(
            f"  {label:<{LABEL_WIDTH}}  {int(size):>7,} B  ~{tokens(int(size)):>6} tok  "
            f"{cap_text}  {status(entry)}"
        )


def _parse_rule_paths(rule_file: pathlib.Path) -> list[str]:
    """Return `paths:` globs from a `.cline/rules/*.md` frontmatter block."""
    lines = rule_file.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return []
    globs: list[str] = []
    in_paths = False
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if line.strip().startswith("paths:"):
            in_paths = True
            continue
        if in_paths:
            match = FRONTMATTER_PATH.match(line)
            if match:
                globs.append(match.group(1).strip())
            elif line.strip() and not line.startswith((" ", "\t")):
                in_paths = False
    return globs


SKIPPED_WALK_DIRS = frozenset(
    {".git", ".godot", ".venv", "node_modules", "addons", "Trash", "reports", "Playground"}
)


def _glob_hits_repo(root: pathlib.Path, pattern: str) -> bool:
    """True when a branch-rule glob matches at least one real path in `root`."""
    pat = pattern.replace("\\", "/")
    if pat.endswith("/**"):
        prefix = pat[:-3].rstrip("/")
        return (root / prefix).is_dir()
    for current, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIPPED_WALK_DIRS]
        base = pathlib.Path(current)
        for name in filenames:
            rel = (base / name).relative_to(root).as_posix()
            if fnmatch.fnmatch(rel, pat):
                return True
    return False


def _normalised_sentences(path: pathlib.Path) -> set[str]:
    """Long prose lines (>= DUP_MIN_CHARS) normalised for verbatim-duplication checks."""
    if not path.is_file():
        return set()
    found: set[str] = set()
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = " ".join(line.strip().lstrip("-*0123456789. ").split())
        if len(stripped) >= DUP_MIN_CHARS and not stripped.startswith(("#", "|", "```")):
            found.add(stripped.lower())
    return found


def audit_steering(root: pathlib.Path, rows: list[dict[str, object]]) -> list[str]:
    """Prompt/steering hygiene findings: tight headroom, dead rule globs, orphans, duplication."""
    findings: list[str] = []

    for entry in rows:
        if entry["group"] != "always" or entry["bytes"] is None or entry["cap"] is None:
            continue
        size, cap = int(entry["bytes"]), int(entry["cap"])
        ratio = size / cap if cap > 0 else 0.0
        if ratio >= HEADROOM_WARN_RATIO and size <= cap:
            findings.append(
                f"headroom: `{entry['label']}` is at {ratio * 100:.1f}% of its cap ({size:,}/{cap:,} B) "
                "- trim duplicated prose into `.agents/`"
            )

    rules_dir = root / BRANCH_RULES
    if rules_dir.is_dir():
        for rule in sorted(rules_dir.glob("*.md")):
            globs = _parse_rule_paths(rule)
            rel = rule.relative_to(root).as_posix()
            if not globs:
                findings.append(f"rule frontmatter: `{rel}` declares no `paths:` globs")
                continue
            for pat in globs:
                if not _glob_hits_repo(root, pat):
                    findings.append(f"stale rule glob: `{rel}` pattern `{pat}` matches nothing in repo")

    steering_blob = ""
    for candidate in (".clinerules", "AGENTS.md", ".agents/README.md", ".agents/skills/README.md"):
        doc = root / candidate
        if doc.is_file():
            steering_blob += "\n" + doc.read_text(encoding="utf-8", errors="replace")

    wf_dir = root / WORKFLOWS_DIR
    if wf_dir.is_dir():
        for wf in sorted(wf_dir.glob("*.md")):
            cmd = f"/{wf.stem}"
            if cmd not in steering_blob and wf.name not in steering_blob:
                findings.append(
                    f"orphan workflow: `{wf.relative_to(root).as_posix()}` is not referenced in steering docs"
                )

    skills_dir = root / SKILLS_DIR
    if skills_dir.is_dir():
        for skill in sorted(skills_dir.glob("*.md")):
            if skill.name.lower() == "readme.md":
                continue
            if skill.stem not in steering_blob and skill.name not in steering_blob:
                findings.append(
                    f"orphan skill: `{skill.relative_to(root).as_posix()}` is not referenced in steering docs"
                )

    clinerules = _normalised_sentences(root / ".clinerules")
    agents = _normalised_sentences(root / "AGENTS.md")
    for dup in sorted(clinerules & agents):
        findings.append(f"duplicated steering line (`.clinerules` & `AGENTS.md`): {dup[:90]}...")

    return findings



def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Also fail when an on-demand or session document is over its advisory cap.",
    )
    parser.add_argument(
        "--audit",
        action="store_true",
        help="Run prompt-hygiene checks (headroom, rule globs, orphan skills/workflows, duplication).",
    )
    parser.add_argument(
        "--tools",
        action="store_true",
        help="Audit the MCP registry against real use: which tools this checkout calls, and which only cost their schema.",
    )
    arguments = parser.parse_args()

    if not arguments.root.is_dir():
        print(f"context_budget.py: {arguments.root} is not a directory.")
        return 2

    rows = collect(arguments.root)
    print(f"context_budget.py - {arguments.root.resolve().as_posix()}")
    print(f"approximate tokens = bytes / {BYTES_PER_TOKEN} - a comparison, not a tokenizer")

    always = [entry for entry in rows if entry["group"] == "always"]
    demand = [entry for entry in rows if entry["group"] == "demand"]
    session = [entry for entry in rows if entry["group"] == "session"]
    mcp = [entry for entry in rows if entry["group"] == "mcp"]
    print_group("always loaded - every turn pays this, capped by the anti-slop lint:", always)
    total = sum(int(entry["bytes"]) for entry in always if entry["bytes"] is not None)
    if total:
        print(f"  {'total':<{LABEL_WIDTH}}  {total:>7,} B  ~{tokens(total):>6} tok")
    print_group("read on demand - free until its branch fires:", demand)
    print_group("session state - one screen is the target:", session)
    print_group("MCP registry - charged on every request, called or not:", mcp)

    audit_findings: list[str] = []
    if arguments.audit:
        audit_findings = audit_steering(arguments.root, rows)
        print("")
        print("steering audit (--audit):")
        if not audit_findings:
            print("  clean - headroom, rule globs, skill/workflow refs and duplication all ok")
        for item in audit_findings:
            print(f"  WARN {item}")

    # `--tools` is informational and never moves the exit code: it reads what the server already
    # measured and says which tools earned their schema, which is a cadence a reader runs - not a
    # gate a sweep can fail on a checkout where nobody called a tool yet.
    if arguments.tools:
        print_tool_audit(arguments.root)

    failed = overruns(rows, arguments.strict)
    scope = "including the advisory caps" if arguments.strict else "on the always-loaded docs"
    print("")
    if failed:
        names = ", ".join(str(entry["label"]) for entry in failed)
        print(f"OVER: {len(failed)} document(s) past a cap ({scope}): {names}")
        print("  Move the detail into `.agents/` (read on demand) and leave a one-line pointer.")
        return 1
    if arguments.audit and audit_findings:
        print(f"AUDIT: {len(audit_findings)} steering hygiene finding(s) reported.")
        return 1
    print(f"OK: no document is past a cap ({scope}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
