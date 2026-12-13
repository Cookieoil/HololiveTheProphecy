#!/usr/bin/env python3
"""Regression suite for Tools/session_health.py - the loop a compaction starts and never names.

    python Tools/session_health_test.py

Why this exists: this tool's output is *silence* on a healthy session, so the failure modes nobody
notices are the loud ones - a line printed for a session that read each file once (the card stops
being read), a loop reported with no path in it (the reader cannot act), and a poisoned compaction
summary ("`read_files` returns nothing") counted as evidence instead of as the claim that started the
re-read. Each is pinned here, along with the three absences the card has to tell apart.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import shutil
import tempfile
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


def compaction() -> dict:
    """One message that is the summary an automatic compaction inserted into the conversation."""
    return {"role": "user", "content": [{"type": "text", "text": "Context summary:\n\n## Goal\nship"}]}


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
          "3 compaction summaries in" in out, out)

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

failed = [name for name, passed, _detail in results if not passed]
for name, passed, detail in results:
    print(f"{'ok  ' if passed else 'FAIL'} {name}")
    if not passed and detail:
        print(f"     {detail}")
print(f"\n{len(results) - len(failed)}/{len(results)} passed")
raise SystemExit(1 if failed else 0)
