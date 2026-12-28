#!/usr/bin/env python3
"""Regression suite for Tools/session_health.py - the loop a compaction starts and never names.

    python Tools/session_health_test.py

Why this exists: this tool's output is *silence* on a healthy session, so the failure modes nobody
notices are the loud ones - a line printed for a session that read each file once (the card stops
being read), a loop reported with no path in it (the reader cannot act), and a poisoned compaction
summary ("`read_files` returns nothing") counted as evidence instead of as the claim that started the
re-read. Each is pinned here, along with the three absences the card has to tell apart, the sawtooth a
store that overwrites its summary file hides, and the provider cache miss that looks like it.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import shutil
import tempfile
import time
from pathlib import Path

MODULE = Path(__file__).with_name("session_health.py")
WORK = Path(tempfile.mkdtemp(prefix="session-health-test-"))

spec = importlib.util.spec_from_file_location("session_health", MODULE)
session_health = importlib.util.module_from_spec(spec)
spec.loader.exec_module(session_health)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def session_dir(name: str, messages: list, summary: str = "") -> Path:
    """One `<session id>` directory inside its own store root, rebuilt fresh per case.

    Each case gets a root of its own so its answer cannot depend on which fixture was written last:
    the store is read newest-first, and a shared root would make one case's silence a side effect of
    another case's mtime. The session returns; its parent is the root to hand `store()`.
    """
    root = WORK / f"{name}-store" / name
    if root.parent.exists():
        shutil.rmtree(root.parent)
    root.mkdir(parents=True)
    payload = json.dumps({"version": 1, "messages": messages})
    (root / f"{name}.messages.json").write_text(payload, encoding="utf-8")
    if summary:
        # The shape the client writes: the replacement text is a `user` message whose first line is the
        # marker. A fixture without the role would pass a check the real file fails.
        claimed = json.dumps({"messages": [{"role": "user", "content": summary}]})
        (root / f"{name}.compaction.json").write_text(claimed, encoding="utf-8")
    return root


def run_cli(*arguments: str) -> tuple[int, str, str]:
    """The tool's real `main`, with its streams captured instead of printed."""
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = session_health.main(list(arguments))
    return code, out.getvalue(), err.getvalue()


def read_call(*paths: str) -> dict:
    """One `read_files` call asking for `paths`, in the shape the client stores a tool call in."""
    entries = [{"path": path} for path in paths]
    return {
        "role": "assistant",
        "content": [{"type": "tool_use", "name": "read_files", "input": {"files": entries}}],
    }


def result(size: int) -> dict:
    """One tool result of `size` characters, which is what fills the window."""
    return {"role": "user", "content": [{"type": "tool_result", "content": "x" * size}]}


def edit_call(path: str) -> dict:
    """One `editor` call changing one line of `path`, in the shape the client stores a call in."""
    return {"role": "assistant", "content": [{"type": "tool_use", "name": "editor",
            "input": {"path": path, "old_text": "a", "new_text": "b"}}]}


def edit_batch(*paths: str) -> dict:
    """One assistant turn carrying several `editor` calls, the way a parallel edit arrives."""
    return {"role": "assistant", "content": [{"type": "tool_use", "name": "editor",
            "input": {"path": path, "old_text": "a", "new_text": "b"}} for path in paths]}


def compaction() -> dict:
    """One message that is the summary an automatic compaction inserted into the conversation."""
    return {"role": "user", "content": [{"type": "text", "text": "Context summary:\n\n## Goal\nship"}]}


def text_message(text: str) -> dict:
    """One assistant message carrying `text`, the shape a prose turn is stored in."""
    return {"role": "assistant", "content": [{"type": "text", "text": text}]}


CHECKOUT = WORK / "checkout"
CHECKOUT.mkdir(parents=True, exist_ok=True)
opened = str(CHECKOUT / "Core/Card.gd")
other = str(CHECKOUT / "Core/Deck.gd")
ENV_SESSIONS = session_health.transcript_search.ENV_SESSIONS_DIR
ENV_TASKS = session_health.transcript_search.ENV_TASK_DIR
previous = {key: os.environ.get(key) for key in (ENV_SESSIONS, ENV_TASKS)}


def store(root: Path) -> None:
    """Point the tool at one fixture store, so no real session on this machine is judged."""
    os.environ[ENV_SESSIONS] = str(root)
    os.environ[ENV_TASKS] = str(WORK / "no-tasks")


def restore() -> None:
    """Put the machine's own environment back, so one case cannot leak into the next."""
    for key, value in previous.items():
        if value is None:
            os.environ.pop(key, None)
        else:
            os.environ[key] = value


# The loop this tool exists to catch: one file opened twelve times, a result that alone refills the
# window, three compaction summaries, and a summary claiming the file tool answers nothing.
loop = session_dir(
    "loop",
    [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        *[read_call(opened, other) for _ in range(12)],
        result(50_000),
        result(120),
        compaction(),
        compaction(),
        compaction(),
    ],
    summary="Context summary:\n\n## Blocked\n- `read_files` and `run_commands` return completely empty output. Do not call them.",
)

store(loop.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a looping session is reported instead of printing nothing", code == 0 and out.strip() != "", out)
    check("...naming the file that was re-opened, with its count", "Card.gd 12x" in out, out)
    check("...naming the batch that refilled the window",
          "1 result(s) past 40k characters" in out and "heaviest 50k" in out, out)
    check("...and naming the summary's own claim as the cause, before the symptoms",
          out.startswith("loop-guard: the compaction summary claims `read_files` answers nothing")
          and out.index("claims `read_files`") < out.index("Card.gd 12x"), out)
    check("...counting the summaries a build inserts as messages",
          "3 compaction(s) in" in out, out)

    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    document = json.loads(out) if out.strip() else {}
    check("--json answers with the numbers the lines were read from",
          document.get("read_calls") == 12 and document.get("heavy_results") == 1
          and document.get("summary_claim") == "read_files", out)
    check("...including the paths it counted, so a caller can re-check them",
          document.get("opened", {}).get(session_health.normalized(opened, CHECKOUT)) == 12, out)

    code, out, _err = run_cli("--root", str(CHECKOUT), "--limit", "1")
    named = [line for line in out.splitlines() if "in this session" in line]
    check("--limit caps the paths one line names",
          code == 0 and "Deck.gd" not in out and len(named) == 1, out)
finally:
    restore()

# A healthy session is silent: the card that prints this is otherwise six lines, and a line that fires
# on ordinary reading trains the reader to skip the one that matters.
quiet = session_dir(
    "quiet",
    [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        read_call(opened),
        result(900),
    ],
)
store(quiet.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a session that read each file once prints nothing", code == 0 and out == "", out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--explain")
    check("...and --explain names the healthy verdict the card suppresses",
          code == 0 and "healthy:" in out and "1 read call(s)" in out, out)
finally:
    restore()
check("...and a summary that claims nothing has no claim to read",
      session_health.summary_claim(quiet / "quiet.messages.json") == "", "")

# The absence a card must not print: no conversation names this checkout, so there is nothing to judge.
empty = WORK / "empty-store"
empty.mkdir(parents=True, exist_ok=True)
store(empty)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a client that kept no conversation prints nothing", code == 0 and out == "", out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--explain")
    check("...and --explain says nothing was deleted, so no recovery is owed",
          code == 0 and "no history:" in out and "nothing was deleted" in out and "next:" in out, out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    document = json.loads(out) if out.strip() else {}
    check("...while --json still promises a document a caller can parse",
          code == 0 and document.get("loop_guard") == [] and document.get("history") is None, out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--strict")
    check("...and --strict treats an absence as an answer, not as a verdict",
          code == 0 and out == "", out)
finally:
    restore()

code, out, err = run_cli("--root", str(WORK / "not-a-directory"))
check("a root that is not a directory is a refused call, not an empty answer",
      code == 2 and out == "" and "is not a directory" in err, err)

# The block shapes a client writes: the `Path` spelling of the key, an entry that is not a dict, and a
# message whose content is a plain string rather than blocks.
check("a `files` entry spelled with a capital P is counted",
      session_health.read_paths({"input": {"files": [{"Path": "C:/X/a.gd"}]}}) == ["C:/X/a.gd"], "")
check("...and a malformed entry is skipped instead of crashing the count",
      session_health.read_paths({"input": {"files": ["nope", {"path": "C:/X/b.gd"}]}}) == ["C:/X/b.gd"], "")
check("a plain-string message counts as a compaction when it carries the marker",
      session_health.is_compaction({"role": "user", "content": "Context summary: hi"}), "")
check("...while a message with no content is not one",
      not session_health.is_compaction({"role": "user"}), "")

# The false positive that motivated this: the compaction file keeps the turns that followed the summary,
# and one of them quoted the previous session's claim. Reading the whole file as text reported that
# quotation as this session's live problem - a card line about a tool that answers fine.
quoted = session_dir(
    "quoted",
    [{"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]}],
)
(quoted / "quoted.compaction.json").write_text(
    json.dumps({"messages": [
        {"role": "user", "content": [{"type": "text", "text": "Context summary:\n\n## State\n- green"}]},
        {"role": "assistant", "content": [{"type": "text", "text":
            "the old note claimed `read_files` returns nothing; one call refuted it"}]},
    ]}),
    encoding="utf-8",
)
check("a claim a later turn quotes back is not this summary's claim",
      session_health.summary_claim(quoted / "quoted.messages.json") == "",
      session_health.summary_claim(quoted / "quoted.messages.json"))

asserted = session_dir(
    "asserted",
    [{"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]}],
)
(asserted / "asserted.compaction.json").write_text(
    json.dumps({"messages": [{"role": "user", "content": [
        {"type": "text", "text": "Context summary:\n\n## Blocked\n- `read_files` returns nothing"},
    ]}]}),
    encoding="utf-8",
)
check("...while a claim the summary states itself is still reported",
      session_health.summary_claim(asserted / "asserted.messages.json") == "read_files",
      session_health.summary_claim(asserted / "asserted.messages.json"))

broken = session_dir("broken", [])
(broken / "broken.compaction.json").write_text("{not json", encoding="utf-8")
check("a summary file caught mid-write is an absence rather than a crash on the boot card",
      session_health.summary_claim(broken / "broken.messages.json") == "", "")

# The claim itself: an assertion counts, a quotation does not, and a plural subject counts too.
check("the observed poisoned line is read as a claim",
      session_health.outage_claim(
          "- `read_files` and `run_commands` return completely empty output. Do not call them.")
      == "read_files", "")
check("...a plural subject that `return nothing` counts as well",
      session_health.outage_claim("`read_files` and `run_commands` return nothing") == "read_files", "")
check("...and a summary reporting that claim is quoting it, not making it",
      session_health.outage_claim(
          'saying *"`read_files` and `run_commands` return completely empty output"*') == "",
      session_health.outage_claim(
          'saying *"`read_files` and `run_commands` return completely empty output"*'))

# The paraphrase the phrase list never saw: a summarizer writes the claim in its own words, and the
# shape it keeps is a subject that names the reader plus a verb that denies it.
check("...and a paraphrase is read by its verb rather than by its wording",
      session_health.outage_claim("File inspection tools are unresponsive; avoid calling them.")
      == "file inspection tools",
      session_health.outage_claim("File inspection tools are unresponsive; avoid calling them."))
check("...including a claim split across two sentences",
      session_health.outage_claim("read_files failed.\nIt returns nothing.") == "read_files",
      session_health.outage_claim("read_files failed.\nIt returns nothing."))
# The quotation window was wide enough to reach across a semicolon, so a verb reporting something else
# silenced a live claim - the mirror image of the false positive it was added to fix.
check("...while a reporting verb in another clause no longer silences a live claim",
      session_health.outage_claim("the user reported a bug yesterday; read_files returns nothing now.")
      == "read_files", "")
check("...and a verb that holds the claim still reads as a quotation",
      session_health.outage_claim("the summary said `read_files` returns nothing") == "", "")
check("...as does a subject named in one clause and a failure in another",
      session_health.outage_claim("read_files works, so the run failed elsewhere") == "", "")

# The marker has to open the message: the store holds tool results that print this tool's own source,
# and every one of them mentions the marker without being a compaction.
check("a tool result that quotes the marker is not a compaction",
      not session_health.is_compaction(
          {"role": "user", "content": [{"type": "tool_result", "content": "Context summary: in a log"}]}), "")
check("...nor is a turn that mentions it mid-sentence",
      not session_health.is_compaction(
          {"role": "assistant", "content": [{"type": "text", "text": "the Context summary: said so"}]}), "")

# Two spellings, one file: a counter keyed on the raw string reports each as a single open, which is the
# undercount that hides a loop.
mixed = session_health.measure([read_call(opened), read_call(opened.replace("\\", "/"))])
check("the same file spelled with either separator is one entry, not two halves of a loop",
      len(mixed.opened) == 1 and list(mixed.opened.values()) == [2], str(dict(mixed.opened)))
check("...and the report names it the way the repository spells it, not folded",
      mixed.spellings[session_health.normalized(opened)] == opened, str(mixed.spellings))
if os.name == "nt":
    folded = session_health.measure([read_call(opened), read_call(opened.upper())])
    check("...and on Windows the casing folds, so `C:` and `c:` are one file",
          len(folded.opened) == 1, str(dict(folded.opened)))
else:
    print("skipped: this platform is case-sensitive, so folding the casing is a Windows-only rule")


def reads(count: int) -> list:
    """`count` calls that each open the same one file, which is all the repeat count needs.

    Each names a different line range, the way a real re-read does: the signature the client compares
    includes the arguments, so eight byte-identical calls are the identical-call line's subject
    (`IDENTICAL_CALL_LIMIT`), not the repeat count's.
    """
    return [
        {"role": "assistant", "content": [{"type": "tool_use", "name": "read_files", "input": {
            "files": [{"path": opened, "start_line": index * 40 + 1, "end_line": index * 40 + 40}]
        }}]}
        for index in range(count)
    ]


eight = session_health.measure(reads(session_health.REPEAT_LIMIT))
nine = session_health.measure(reads(session_health.REPEAT_LIMIT + 1))
check("a file opened REPEAT_LIMIT times is ordinary editing and stays silent",
      session_health.verdicts(eight) == [], str(session_health.verdicts(eight)))
check("...one past it is the loop the line exists for",
      any("in this session" in line for line in session_health.verdicts(nine)),
      str(session_health.verdicts(nine)))

# Every door to one file: a spelling the counter must fold, and a read that never called `read_files`.
# A rule that watches one door reports a loop as a session that read nothing.
spelled = session_health.measure(
    [read_call("Core/Card.gd"), read_call("./Core/Card.gd"), read_call("Core//Card.gd"),
     read_call("Core/../Core/Card.gd")]
)
check("four spellings of one path are one file opened four times",
      len(spelled.opened) == 1 and list(spelled.opened.values()) == [4], str(dict(spelled.opened)))
rooted = session_health.measure([read_call(opened), read_call("Core/Card.gd")], CHECKOUT)
check("...and an absolute path inside the checkout is the same key as the short one",
      len(rooted.opened) == 1, str(dict(rooted.opened)))
shell = session_health.measure([
    {"role": "assistant", "content": [{"type": "tool_use", "name": "run_commands",
                                       "input": {"commands": ["Get-Content Core/Card.gd -Raw"]}}]},
])
check("a shell read is counted as the file it names",
      shell.read_calls == 1 and sum(shell.opened.values()) == 1,
      str((shell.read_calls, dict(shell.opened))))
check("...while a shell write is not a read",
      session_health.shell_read_paths(
          {"input": {"commands": ["Set-Content Core/Card.gd -Value x"]}}) == [], "")
check("...nor is a search that names a directory rather than a file",
      session_health.shell_read_paths({"input": {"commands": ["rg -n 'pattern' Core/"]}}) == [], "")

# The summaries beside the conversation: this client writes them as files, and a count that only reads
# the message array reports a window replaced six times as `compactions: 0`.
counted = session_dir("counted", [])
for index in range(4):
    (counted / f"counted-{index}.compaction.json").write_text(
        json.dumps({"messages": []}), encoding="utf-8"
    )
check("the compaction files beside a conversation are counted",
      session_health.sidecar_compactions(counted / "counted.messages.json") == 4,
      str(session_health.sidecar_compactions(counted / "counted.messages.json")))

# Past the reader's cap the answer used to be `no history`, which a card reads as "nothing to see" -
# and it arrives exactly when the store is largest, because the loop is what filled it.
big = session_dir("big", [read_call(opened) for _ in range(2)])
cap = session_health.transcript_search.MAX_TRANSCRIPT_BYTES
session_health.transcript_search.MAX_TRANSCRIPT_BYTES = 10
store(big.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("an oversized store is a verdict instead of silence",
          code == 0 and "reader cap" in out and "unavailable rather than zero" in out, out)
    code, _out, _err = run_cli("--root", str(CHECKOUT), "--strict")
    check("...and --strict turns a verdict into a non-zero exit", code == 1, str(code))
    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    check("...naming the store and the cap in the document", '"oversized"' in out, out[:300])
finally:
    session_health.transcript_search.MAX_TRANSCRIPT_BYTES = cap
    restore()

# WHY: identity is the tool plus its arguments, and the client stops the turn at five of them.
def identical_call(arguments: dict) -> dict:
    """One `run_commands` call with the arguments given, in the shape the client stores it in."""
    return {"role": "assistant",
            "content": [{"type": "tool_use", "name": "run_commands", "input": arguments}]}


same = [identical_call({"commands": ["Start-Sleep -Seconds 25; gh pr checks 198"]})
        for _ in range(session_health.IDENTICAL_CALL_LIMIT)]
counted_calls = session_health.measure([message for call in same for message in (call, result(40))])
check("identical calls are counted as the run they are",
      counted_calls.identical_streak == session_health.IDENTICAL_CALL_LIMIT
      and counted_calls.identical_tool == "run_commands",
      str((counted_calls.identical_streak, counted_calls.identical_tool)))
check("...and one short of the limit is ordinary work, not a loop", not session_health.verdicts(
    session_health.measure([message for call in same[: session_health.IDENTICAL_CALL_LIMIT - 1]
                            for message in (call, result(40))])), "")
check("...while the limit itself fires, naming the tool it repeated",
      any("identical `run_commands` calls" in line
          for line in session_health.verdicts(counted_calls)),
      str(session_health.verdicts(counted_calls)))
varied = session_health.measure([
    identical_call({"commands": [f"pwsh -File Tools/bg_run.ps1 -Job bg-{index} -Status"]})
    for index in range(6)
])
check("...and six polls of six different jobs are six distinct calls, not one loop",
      varied.identical_streak == 1, str(varied.identical_streak))

# WHY: a slow success is neither an error nor a repeat, and that is the shape it hides in.
HANG_TEXT = (
    "The command was still starting or running after 300 seconds, so Cline automatically proceeded "
    "while leaving it running in the terminal."
)
hung = session_health.measure([
    {"role": "assistant", "content": [{"type": "tool_use", "id": "call-hang", "name": "run_commands",
                                       "input": {"commands": ["git log -n 15 --oneline"]}}]},
    {"role": "user", "content": [{"type": "tool_result", "tool_use_id": "call-hang",
                                  "content": HANG_TEXT}]},
])
check("a call that outlived the harness timeout is counted",
      hung.hangs == 1, str(hung.hangs))
check("...and the line names the runner and the pager",
      any("outlived the harness" in line and "core.pager" in line
          for line in session_health.verdicts(hung)),
      str(session_health.verdicts(hung)))
# WHY: the editor echoes what it wrote, so a quoted note cannot read as the timeout it describes.
quoted = session_health.measure([
    {"role": "assistant", "content": [{"type": "tool_use", "id": "call-edit", "name": "editor",
                                       "input": {"path": "DOC.md", "new_text": HANG_TEXT}}]},
    {"role": "user", "content": [{"type": "tool_result", "tool_use_id": "call-edit",
                                  "content": f"Edited DOC.md\n{HANG_TEXT}"}]},
])
check("...while an editor result quoting that note is not a timeout", quoted.hangs == 0, str(quoted.hangs))
# WHY: the harness prefixes its note, so a command that merely printed the sentence stays uncounted.
printed = session_health.measure([
    {"role": "assistant", "content": [{"type": "tool_use", "id": "call-print", "name": "run_commands",
                                       "input": {"commands": ["python audit.py"]}}]},
    {"role": "user", "content": [{"type": "tool_result", "tool_use_id": "call-print",
                                  "content": "[{'query': 'x', 'result': '" + ("x" * 300) + HANG_TEXT + "'}]"}]},
])
check("...nor is a shell result that prints it past the head", printed.hangs == 0, str(printed.hangs))
# WHY: stock Cline names the shell `execute_command`; a rule that knew only run_commands read 0.
stock = session_health.measure([
    {"role": "assistant", "content": [{"type": "tool_use", "id": "call-stock", "name": "execute_command",
                                       "input": {"command": "git log -n 15 --oneline"}}]},
    {"role": "user", "content": [{"type": "tool_result", "tool_use_id": "call-stock", "content": HANG_TEXT}]},
])
check("...and a stock Cline `execute_command` timeout is counted too", stock.hangs == 1, str(stock.hangs))

# WHY: the store overwrites its summary file: the files counted are a lower bound on replacements.
def metered(tokens: int, cached: int = 0, model: str = "preset", cost: float = 0.01) -> dict:
    """One assistant turn as the client meters it: what the window held and what came from cache."""
    return {
        "role": "assistant",
        "modelInfo": {"id": model},
        "metrics": {"inputTokens": tokens, "outputTokens": 10, "cacheReadTokens": cached,
                    "cacheWriteTokens": 0, "cost": cost},
    }


# EVIDENCE: each pair below is a recorded turn sequence, so thresholds are pinned by the corpus.
collapsed = session_health.measure([metered(90_194), result(10_000), metered(33_035)])
check("a replacement that left the input at 37% of the turn before is counted",
      collapsed.inferred_compactions == 1 and collapsed.provider_cache_misses == 0,
      str((collapsed.inferred_compactions, collapsed.provider_cache_misses)))
partial = session_health.measure([metered(327_651), metered(25_759, 12_742)])
check("...as is one whose summary still answers part of the new prefix from cache",
      partial.inferred_compactions == 1 and partial.provider_cache_misses == 0,
      str((partial.inferred_compactions, partial.provider_cache_misses)))
trimmed = session_health.measure([metered(63_709, 37_889), metered(47_733, 38_304)])
check("a drop that keeps 80% of the window cached is a trim, not a replacement",
      trimmed.inferred_compactions == 0 and trimmed.provider_cache_misses == 0,
      str((trimmed.inferred_compactions, trimmed.provider_cache_misses)))
refilled = session_health.measure([metered(48_630), result(170_798), metered(68_564)])
check("a window refilling after a replacement is growth, never a second replacement",
      refilled.inferred_compactions == 0 and refilled.provider_cache_misses == 0,
      str((refilled.inferred_compactions, refilled.provider_cache_misses)))
imaged = session_health.measure([
    metered(50_000),
    {"role": "user", "content": [{"type": "tool_result", "content": [
        {"type": "image", "source": {"type": "base64", "data": "A" * 400_000}}]}]},
    metered(66_000),
])
check("a screenshot's base64 payload never reads as a window that was replaced",
      imaged.inferred_compactions == 0 and imaged.provider_cache_misses == 0,
      str((imaged.inferred_compactions, imaged.provider_cache_misses)))
missed = session_health.measure([metered(90_435, 80_000), result(200), metered(95_963)])
check("a provider cache miss while the input grows is not a compaction",
      missed.inferred_compactions == 0 and missed.provider_cache_misses == 1,
      str((missed.inferred_compactions, missed.provider_cache_misses)))
switched = session_health.measure([metered(90_000), metered(50_000, model="flash")])
check("a model switch that keeps most of the window is neither",
      switched.inferred_compactions == 0 and switched.provider_cache_misses == 0,
      str((switched.inferred_compactions, switched.provider_cache_misses)))
reused = session_health.measure([metered(379_265, model="flash"), metered(26_721)])
check("a switch to a model never seen this session proves no compaction on its own",
      reused.inferred_compactions == 0, str((reused.inferred_compactions, reused.provider_cache_misses)))
compacted_switch = session_health.measure([
    metered(190_000, model="flash"), metered(28_000, model="preset"), metered(53_000, model="flash"),
])
check("a switch back to a model at half its last window is the compaction the transcript proves",
      compacted_switch.inferred_compactions == 1,
      str((compacted_switch.inferred_compactions, compacted_switch.provider_cache_misses)))
recovered_switch = session_health.measure([
    metered(355_000, model="flash"), metered(30_000, model="preset"), metered(423_000, model="flash"),
])
check("a Plan excursion that returns to the full window is not a compaction",
      recovered_switch.inferred_compactions == 0,
      str((recovered_switch.inferred_compactions, recovered_switch.provider_cache_misses)))
# EVIDENCE: eda4e - Act 271k, Plan 27k, Act 71k with the plan window seen once before is ONE throw.
double_counted = session_health.measure([
    metered(65_000, model="preset"), metered(271_000, model="flash"),
    metered(27_000, model="preset"), metered(71_000, model="flash"),
])
check("one compaction seen from Plan and Act is counted once, not once per model",
      double_counted.inferred_compactions == 1,
      str((double_counted.inferred_compactions, double_counted.provider_cache_misses)))
# EVIDENCE: pncs9 - plan 82k drops to 30k while Act recovers to 423k: no throw.
excursion = session_health.measure([
    metered(82_000, model="preset"), metered(355_000, model="flash"),
    metered(30_000, model="preset"), metered(50_000, model="preset"), metered(423_000, model="flash"),
])
check("a plan window that drops on a fresh excursion while Act outgrows its old high is not a throw",
      excursion.inferred_compactions == 0,
      str((excursion.inferred_compactions, excursion.provider_cache_misses)))
spent = session_health.measure([
    metered(1_000, 500, cost=0.02),
    metered(2_000, 1_000, cost=0.06),
    metered(300, 0, model="flash", cost=0.001),
])
check("the spend and the cache-hit share are read per model, most expensive first",
      abs(spent.total_cost - 0.081) < 1e-9 and spent.models[0].model == "preset"
      and spent.models[0].turns == 2 and spent.models[0].cache_hit_pct == 50.0,
      str((spent.total_cost, [tuple(row) for row in spent.models])))

sawtooth = session_dir(
    "sawtooth",
    [
        {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
        *[
            message
            for high, low in ((86_000, 30_000), (88_000, 31_000), (90_000, 32_000), (87_000, 30_000))
            for message in (metered(high), result(160_000), metered(low))
        ],
    ],
)
store(sawtooth.parent)
try:
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("a store that overwrote its summaries still reports the replacements it proves",
          code == 0 and "compaction(s) in" in out, out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--json")
    document = json.loads(out) if out.strip() else {}
    check("...and --json names the inferred count the verdict was read from",
          document.get("inferred_compactions") == 4 and document.get("compactions") == 4
          and abs(float(document.get("total_cost", 0)) - 0.08) < 1e-9, out)
    code, out, _err = run_cli("--root", str(CHECKOUT), "--explain")
    check("...and --explain still names the spend, so a looping session sees what it cost",
          code == 0 and "spend:" in out and "spent" in out and "cache miss" in out, out)
finally:
    restore()

# WHY: normcase spells `\` on Windows, so splitting only on `/` made a whole path look like an area.
check("a Windows spelling still resolves to its top-level area",
      session_health.area_of(session_health.normalized(opened, CHECKOUT)).lower() == "core",
      session_health.area_of(session_health.normalized(opened, CHECKOUT)))
check("...and two files in one folder are one area, not two",
      tuple(area.lower() for area in session_health.measure(
          [read_call(opened), read_call(other)], CHECKOUT).areas) == ("core",),
      str(session_health.measure([read_call(opened), read_call(other)], CHECKOUT).areas))

# WHY: parallel hunks in one turn are one edit pass; the card names the file that repeated.
parallel = session_health.measure([edit_batch(opened, opened, opened)])
check("three parallel hunks in one turn are one edit pass, not a revert loop",
      parallel.edit_repeat == 1 and not any("edited" in line
                                            for line in session_health.verdicts(parallel)),
      str((parallel.edit_repeat, session_health.verdicts(parallel))))
separate = session_health.measure([edit_call(opened) for _ in range(3)])
check("...while three turns editing one file with no read between is the loop",
      separate.edit_repeat == 3 and any("Card.gd edited 3 times" in line
                                        for line in session_health.verdicts(separate)),
      str((separate.edit_repeat, session_health.verdicts(separate))))
mixed_edits = session_health.measure([edit_call(opened)] * 3 + [edit_call(other)])
check("...and the card names the file that repeated, not the one edited last",
      Path(mixed_edits.edit_path).name == "Card.gd", mixed_edits.edit_path)

loud = session_health.measure([
    metered(90_000), metered(30_000), metered(90_000), metered(30_000), metered(90_000),
    metered(30_000), result(80_000),
])
check("a looping session names its compactions before any line a dispatcher truncates",
      loud.inferred_compactions == 3
      and session_health.verdicts(loud._replace(compactions=3))[0].startswith(
          "loop-guard: 3 compaction(s)"),
      str((loud.inferred_compactions, session_health.verdicts(loud._replace(compactions=3)))))

# WHY: the resume card may print advisory ceilings; an edit loop that does becomes wallpaper.
chatty = session_health.measure([result(30_000) for _ in range(6)])
check("--live stays silent on a session whose only fault is total context",
      session_health.verdicts(chatty, live=True) == [] and session_health.verdicts(chatty) != [],
      str(session_health.verdicts(chatty)))
check("...while the compaction loop is still its first live line",
      session_health.verdicts(loud._replace(compactions=3), live=True)[0].startswith(
          "loop-guard: 3 compaction(s)"),
      str(session_health.verdicts(loud._replace(compactions=3), live=True)))
pricey = session_health.measure([metered(1_000, cost=1.25), metered(2_000, cost=1.25)])
check("...and a session that has spent $2 is named with its model",
      any("$2.50 spent" in line for line in session_health.verdicts(pricey, live=True)),
      str(session_health.verdicts(pricey, live=True)))
flaky = session_health.measure([m for _ in range(5) for m in (metered(50_000, 40_000), metered(51_000))])
check("...and five provider cache misses reach the live card",
      any("5 provider cache miss" in line for line in session_health.verdicts(flaky, live=True))
      and flaky.provider_cache_misses == 5,
      str((flaky.provider_cache_misses, session_health.verdicts(flaky, live=True))))
blanked = session_health.measure([metered(90_000), metered(0), metered(30_000)])
check("a zero-token turn does not blind the next drop",
      blanked.inferred_compactions == 1, str(blanked.inferred_compactions))
check("a partial cache cliff (most of the cache gone) re-bills as a miss",
      session_health.measure([metered(50_000, 40_000), metered(51_000, 5_000)]).provider_cache_misses == 1,
      str(session_health.measure([metered(50_000, 40_000), metered(51_000, 5_000)]).provider_cache_misses))
anthropic = session_health.measure([metered(5_000, 45_000), metered(5_100, 46_000)])
check("a raw Anthropic row (cache read above the reported input) sums to the real window, near 90%",
      anthropic.models[0].cache_hit_pct == 90.0 and anthropic.inferred_compactions == 0,
      str((anthropic.models[0].cache_hit_pct, anthropic.inferred_compactions)))
growth = session_health.measure([metered(5_000, 45_000), metered(1_000, 49_000)])
check("raw Anthropic cached growth (5k+45k -> 1k+49k) is neither a compaction nor a cache miss",
      growth.inferred_compactions == 0 and growth.provider_cache_misses == 0,
      str((growth.inferred_compactions, growth.provider_cache_misses)))
expiry = session_health.measure([metered(5_000, 45_000), metered(50_000, 0)])
check("raw Anthropic cache expiry (5k+45k -> 50k+0) is a cache miss, not a compaction",
      expiry.provider_cache_misses == 1 and expiry.inferred_compactions == 0,
      str((expiry.provider_cache_misses, expiry.inferred_compactions)))
cheap_run = session_health.measure(
    [metered(1_000, model="flash", cost=0.006) for _ in range(400)]
)
check("a cheap model with a long spend is told to compress, not to switch models",
      any("turn count" in line for line in session_health.verdicts(cheap_run, live=True)),
      str(session_health.verdicts(cheap_run, live=True)))
premium_run = session_health.measure(
    [metered(200_000, model="preset", cost=0.08) for _ in range(30)]
)
check("a per-turn rate above the premium split moves the audit advice, it does not recommend compress",
      any("belongs on the cheap one" in line for line in session_health.verdicts(premium_run, live=True)),
      str(session_health.verdicts(premium_run, live=True)))
switch_to_cheap = session_health.measure(
    [metered(200_000, model="preset", cost=0.60) for _ in range(3)]
    + [metered(1_000, model="flash", cost=0.004) for _ in range(100)]
)
check("a session that already moved to the cheap model is told its spend is turn count, not to switch",
      switch_to_cheap.active_model == "flash"
      and any("turn count" in line for line in session_health.verdicts(switch_to_cheap, live=True))
      and not any("belongs on the cheap one" in line
                  for line in session_health.verdicts(switch_to_cheap, live=True)),
      str((switch_to_cheap.active_model, switch_to_cheap.total_cost,
           session_health.verdicts(switch_to_cheap, live=True))))
quiet_doc: dict[str, object] = {
    "summary_claim": "", "compactions": 3, "total_cost": 2.10, "provider_cache_misses": 0,
    "identical_streak": 0, "error_streak": 0, "opened": {}, "models": [],
}
noisy_doc: dict[str, object] = {
    "summary_claim": "", "compactions": 3, "total_cost": 2.18, "provider_cache_misses": 2,
    "identical_streak": 2, "error_streak": 1, "opened": {"Core/Card.gd": 15}, "models": [],
}
check("sub-threshold churn leaves the live signature unchanged, so the card cannot reprint",
      session_health.live_signature(quiet_doc) == session_health.live_signature(noisy_doc),
      str((session_health.live_signature(quiet_doc), session_health.live_signature(noisy_doc))))
check("...but a compaction past the limit changes it, so the card reprints",
      session_health.live_signature({**quiet_doc, "compactions": 4})
      != session_health.live_signature(quiet_doc), "")
premium_doc: dict[str, object] = {
    **quiet_doc, "models": [{"model": "preset", "turns": 30, "cost": 2.40, "cache_hit_pct": 60.0}],
}
check("...and the advice branch is part of the key, so a premium session reprints when it flips",
      session_health.live_signature(premium_doc) != session_health.live_signature(quiet_doc), "")
mixed_doc: dict[str, object] = {
    **quiet_doc, "active_model": "flash",
    "models": [{"model": "preset", "turns": 3, "cost": 1.80, "cache_hit_pct": 40.0},
               {"model": "flash", "turns": 100, "cost": 0.40, "cache_hit_pct": 0.0}],
}
check("...the key follows the active (last) model, so spend on a premium model it left is not premium",
      session_health._premium_top(mixed_doc) is False
      and session_health.live_signature(mixed_doc) == session_health.live_signature(quiet_doc), "")
stale = session_dir("stale", [
    {"role": "user", "content": [{"type": "text", "text": f"work in {CHECKOUT.as_posix()}"}]},
    metered(90_000), metered(30_000), metered(90_000), metered(30_000), metered(90_000), metered(30_000),
])
store(stale.parent)
try:
    old = time.time() - session_health.LIVE_STALE_SECONDS - 60
    os.utime(stale / "stale.messages.json", (old, old))
    code, out, _err = run_cli("--root", str(CHECKOUT), "--live")
    check("a finished session's alarm is not inherited by a fresh turn", code == 0 and out.strip() == "", out)
    code, out, _err = run_cli("--root", str(CHECKOUT))
    check("...while the resume card still reads it", code == 0 and "compaction(s)" in out, out)
finally:
    restore()

# A degenerated provider poisons the window, so every turn after it re-reads the garbage.
leaked = session_health.measure([text_message("a stream that leaked \u2581 and then stopped")])
check("a message that leaks a tokenizer marker is named as a degenerated provider",
      leaked.degenerate == 1 and any("degenerated" in line
                                     for line in session_health.verdicts(leaked)),
      str((leaked.degenerate, session_health.verdicts(leaked))))
looped = session_health.measure([text_message("\u8bf7\u56de\u590d\u3002\n" * 30)])
check("...and so is one that repeats a short line past the collapse limit",
      looped.degenerate == 1, str(looped.degenerate))
spaced = session_health.measure([text_message("\u8bf7\u56de\u590d\u3002\n\n" * 25)])
check("...even when the loop spaces its repeats with a blank line",
      spaced.degenerate == 1, str(spaced.degenerate))
interleaved = session_health.measure([text_message("\n".join(["done", "next"] * 20))])
check("...while a short line repeated between others is not a loop",
      interleaved.degenerate == 0, str(interleaved.degenerate))
braces = session_health.measure([text_message("\n".join("    }" for _ in range(25)))])
check("...and neither is a code block of closing braces",
      braces.degenerate == 0, str(braces.degenerate))
quoted_token = session_health.measure([
    text_message("the model leaked a `<|\uff5cbegin\uff5c>` token mid-turn")
])
check("...while a session that quotes one in prose is not accused",
      quoted_token.degenerate == 0, str(quoted_token.degenerate))
ordinary = session_health.measure([text_message("The deal wipes one narrow stripe across the face.")])
check("...and an ordinary answer is not",
      ordinary.degenerate == 0, str(ordinary.degenerate))

failed = [name for name, passed, _detail in results if not passed]


for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)
