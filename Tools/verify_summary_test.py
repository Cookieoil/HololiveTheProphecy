#!/usr/bin/env python3
"""Regression suite for Tools/verify_summary.py - the compaction summary's own check.

    python Tools/verify_summary_test.py

Why this exists: the tool judges a summary *after* the transcript it described is gone, so a
wrong verdict is unrecoverable in both directions. A probe that is too eager tells the agent to
re-run `/smol` over a summary that was fine, and the cheap habit is to stop running the tool; one
that is too lax prints KEPT over a summary that dropped half the change, which is a green tick
over lost work. So each probe is pinned with the case it must catch and the case it must not:

  * recall - a FAIL gate the summary never names, and a SKIP that is a note rather than a miss;
  * artifact - the `.gd` half named and the `.py` half silently gone, plus the ambiguous file
    name that must not count as evidence;
  * continuation - a Next step that names a file, one that honestly says nothing is queued, and
    the paragraph of intent that reads like a plan but cannot be resumed from;
  * preservation - the decision and the dead end the summary paraphrased away, the compressed
    wording that still counts as kept, and the unfilled template line that is a question rather
    than evidence.

The `--patch` block is pinned end to end at the size where it is easy to get wrong: pasting it must
make the re-check KEPT, because a block that stops at the display cap re-reports the same miss
forever and the reader stops trusting the check.

The probes are called directly with the facts a repository would supply, because the comparison
is the part that can be wrong; `parse_status` and `read_gates` are pinned on the exact shapes the
sweep and git write, and the CLI's three exit codes are pinned end to end.
"""

from __future__ import annotations

import base64
import contextlib
import importlib.util
import io
import json
import os
import shutil
import sqlite3
import subprocess
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("verify_summary.py")
WORK = Path(tempfile.mkdtemp(prefix="verify-summary-test-"))

spec = importlib.util.spec_from_file_location("verify_summary", MODULE)
verify_summary = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verify_summary)

# The machine's own conversation must never reach a case. Every absence this suite asserts is about the
# store a reader consults, and a real session on this box is a task dir that names another checkout -
# which answers "a task dir holds somebody else's conversation" where the case expects "this checkout is
# not indexed". Both history stores are pinned to one empty directory.
NO_HISTORY = WORK / "no-history"
NO_HISTORY.mkdir(parents=True, exist_ok=True)
os.environ[verify_summary.transcript_search.ENV_TASK_DIR] = str(NO_HISTORY)
os.environ[verify_summary.transcript_search.ENV_SESSIONS_DIR] = str(NO_HISTORY)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch repository with the given files, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path, *arguments: str) -> tuple[int, str, str]:
    """`main()` as a caller reaches it, with both streams captured and the root at the scratch tree."""
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        code = verify_summary.main([*arguments, "--root", str(root)])
    return code, stdout.getvalue(), stderr.getvalue()


def gates(*rows: tuple[str, str]) -> list[dict[str, str]]:
    """A gate ledger as `read_gates` returns one, so a probe is judged on facts, not a format."""
    return [{"status": status, "gate": name, "detail": ""} for status, name in rows]


# --------------------------------------------------------------------- probe: recall
passed, detail, missing = verify_summary.probe_recall(
    gates(("PASS", "Compile all scripts"), ("FAIL", "Anti-slop lint")),
    "the sweep is green apart from nothing",
)
check("a FAIL gate the summary never names fails the probe", passed is False, detail)
check("...and is named, so the redo has something to paste", "Anti-slop lint" in " ".join(missing), detail)

passed, detail, _ = verify_summary.probe_recall(
    gates(("FAIL", "Anti-slop lint")),
    "Anti-slop lint failed on Tools/x.py:4",
)
check("a FAIL gate the summary names passes", passed is True, detail)

passed, detail, _ = verify_summary.probe_recall(gates(("SKIP", "Migration parity")), "all green")
check("a SKIP is a note, never a miss: the summary is not asked to record it", passed is True, detail)
check("...and the count is reported so the reader knows what was not required",
      "1 SKIP" in detail, detail)

passed, detail, _ = verify_summary.probe_recall([], "nothing ran")
check("a sweep that recorded no gate at all still passes recall without inventing a failure",
      passed is True, detail)

# Restorable compression: the log itself may leave the window, but not without a pointer back to it.
LOGS = ["reports/gates/anti-slop.log"]
passed, detail, missing = verify_summary.probe_recall(
    [{"status": "FAIL", "gate": "Anti-slop lint", "detail": "Tools/x.py:4 line too long"}],
    "Anti-slop lint failed and the log is at reports/gates/anti-slop.log",
    logs=LOGS,
)
check("naming the saved log keeps a failed gate recoverable", passed is True, detail)

passed, detail, missing = verify_summary.probe_recall(
    [{"status": "FAIL", "gate": "Anti-slop lint", "detail": "Tools/x.py:4 line too long"}],
    "Anti-slop lint failed, details dropped",
    logs=LOGS,
)
check("dropping both the error line and the log path fails the probe", passed is False, detail)
check("...and the addendum names the log to paste back",
      "reports/gates/anti-slop.log" in " ".join(missing), detail)

passed, detail, _ = verify_summary.probe_recall(
    [{"status": "FAIL", "gate": "Anti-slop lint", "detail": "Tools/x.py:4 line too long"}],
    "Anti-slop lint failed on Tools/x.py:4 line too long",
    logs=LOGS,
)
check("keeping the failing line instead is enough: the traceback is still recoverable",
      passed is True, detail)

passed, detail, _ = verify_summary.probe_recall(
    gates(("FAIL", "Anti-slop lint")),
    "Anti-slop lint failed",
    logs=[],
)
check("with no log on disk the probe asks for nothing it cannot have", passed is True, detail)

# --------------------------------------------------------------------- probe: artifact
CHANGED = ["Tools/context_pack.py", "Scenes/Cards/CardUI.gd"]

passed, detail, missing = verify_summary.probe_artifact(CHANGED, "added Tools/context_pack.py")
check("a summary that kept only one half of the change fails the artifact probe", passed is False, detail)
check("...and names the half that went missing, not just a count",
      missing == ["changed path not named: Scenes/Cards/CardUI.gd"], str(missing))

passed, detail, _ = verify_summary.probe_artifact(CHANGED, "edited Tools/context_pack.py and CardUI.gd")
check("a unique bare file name counts as named - the reader can find it", passed is True, detail)

passed, detail, _ = verify_summary.probe_artifact(
    ["Core/Card.gd", "GDTest/Card.gd"], "touched Card.gd"
)
check("an ambiguous bare name is not evidence, so both stays missing", passed is False, detail)

passed, detail, _ = verify_summary.probe_artifact([], "no files changed")
check("a clean tree asks the summary for no artifacts at all", passed is True, detail)

passed, detail, _ = verify_summary.probe_artifact(["Tools/x.py"], "edited Tools\\x.py")
check("a Windows-separated path in the summary still matches", passed is True, detail)

passed, detail, _ = verify_summary.probe_artifact(["Core/Card.gd"], "edited MyCard.gd")
check("a longer name is not evidence of a shorter one, so MyCard.gd never names Card.gd",
      passed is False, detail)

passed, detail, _ = verify_summary.probe_artifact(["Tools/context_pack.py"], "ran Tools/context_pack_test.py")
check("...and a suffixed sibling does not count either", passed is False, detail)

passed, detail, _ = verify_summary.probe_artifact(["Core/Card.gd"], "edited res://Core/Card.gd")
check("a path under a scheme prefix still matches, because the slash is a boundary",
      passed is True, detail)

passed, detail, _ = verify_summary.probe_artifact(["Tools/preflight.ps1"], "edited the file preflight.ps1.")
check("a bare name at the end of a sentence matches, because punctuation is a boundary",
      passed is True, detail)

# ----------------------------------------------------------------- probe: continuation
summary_ok = "# Summary\n\n## Next step\n\n- edit `Tools/verify_summary.py`: drop the unused probe.\n"
passed, detail, _ = verify_summary.probe_continuation(summary_ok)
check("a Next step naming a file passes continuation", passed is True, detail)

summary_none = "## Next step\n\n- nothing queued; the branch is merged.\n"
passed, detail, _ = verify_summary.probe_continuation(summary_none)
check("an honest \"nothing queued\" passes rather than demanding an invented file", passed is True, detail)

summary_vague = "## Next step\n\n- continue the work on the parser.\n"
passed, detail, missing = verify_summary.probe_continuation(summary_vague)
check("a paragraph of intent fails: it cannot be resumed from", passed is False, detail)
check("...and the fix is stated as file plus edit", "name the file and the edit" in " ".join(missing), detail)

passed, detail, _ = verify_summary.probe_continuation("# Summary\n\nall finished.\n")
check("a summary with no Next step section fails instead of passing by omission", passed is False, detail)

# `/smol` and Cline's own auto-summary both title the section `Next`, so the probe has to read
# the heading the summary actually writes rather than the one the runbook prefers.
for heading in ("## Next", "## Next steps", "## Next action"):
    spelled = f"# Summary\n\n{heading}\n\n- edit `Tools/verify_summary.py`: widen the heading.\n"
    passed, detail, _ = verify_summary.probe_continuation(spelled)
    check(f"`{heading}` is a Next section too", passed is True, detail)

capped = "## Next step\n\n- edit Tools/a.py\n\n## Dead ends\n\n- Card.gd guessed\n"
check("the Next step body stops at the next heading, so a Dead ends path is not borrowed",
      "a.py" in (verify_summary.next_step_body(capped) or "")
      and "Card.gd" not in (verify_summary.next_step_body(capped) or ""),
      str(verify_summary.next_step_body(capped)))

# ---------------------------------------------------------------------- probe: intent
# The section Factory ranks first: a summary that keeps every path but forgets what the session was
# for resumes the next turn in the wrong direction. The goal is not on disk, so this probe judges
# only that the section survived and was answered - never that the answer is "right".
stated = "# Summary\n\n## Session intent\n\n- make the compaction summary keep its intent - KEPT\n\n## Next step\n\n- edit Tools/x.py\n"
passed, detail, _ = verify_summary.probe_intent(stated)
check("a summary that states the session intent passes", passed is True, detail)

passed, detail, missing = verify_summary.probe_intent("# Summary\n\n## Next step\n\n- edit Tools/x.py\n")
check("a summary with no Session intent section fails, so a dropped goal is visible", passed is False, detail)
check("...and reports no pasteable line, because a lost heading is not a bullet", missing == [], str(missing))

blank = "## Session intent\n\n- <the goal this session serves> - <what done looks like>\n\n## Next step\n\n- edit Tools/x.py\n"
passed, detail, _ = verify_summary.probe_intent(blank)
check("the labelled blank is not an answer, so an unfilled section still fails",
      passed is False and "labelled blank" in detail, detail)

passed, detail, _ = verify_summary.probe_intent("## Session Intent\n\n- ship it - gates green\n")
check("the heading is matched case-insensitively and stops at the next heading",
      passed is True, detail)

# A `<` is ordinary content, so the probe must not read a real answer as the blank. Each of these is
# a bullet an actual session writes, and each used to fail on the character alone.
for comparison in (
    "- keep -SmolPrompt under <32 lines - every gate green",
    "- fix Array<int> coercion - compile clean",
    "- hold the frame budget below p95 < 16ms - playtest passed",
):
    passed, detail, _ = verify_summary.probe_intent(f"## Session intent\n\n{comparison}\n")
    check(f"`{comparison}` is an answer, not a blank", passed is True, detail)

prose = "## Session intent\n\nShip the intent probe so the next turn knows the goal.\n"
passed, detail, _ = verify_summary.probe_intent(prose)
check("a filled prose line is an answer too, not only a bullet", passed is True, detail)

# The mirror of the blank failure: a section that survives but holds nothing must not pass.
for hollow in ("", "-", "-   "):
    passed, detail, _ = verify_summary.probe_intent(f"## Session intent\n\n{hollow}\n\n## Next step\n\n- edit Tools/x.py\n")
    check(f"`## Session intent` holding only {hollow!r} fails instead of reading as filled",
          passed is False, detail)

passed, detail, _ = verify_summary.probe_intent("## Session intent\n\n## Next step\n\n- edit Tools/x.py\n")
check("an empty Session intent section fails", passed is False and "empty" in detail, detail)

# RT-20: with a goal on record the probe stops being structural. A perfectly filled section that
# states a *different* goal is the drift a heading alone cannot show, and the next turn resumes it.
drifted = "## Session intent\n\n- rewrite the audio router\n"
passed, detail, _ = verify_summary.probe_intent(drifted, "", "fix the HUD label")
check("a filled intent that contradicts the recorded goal fails",
      passed is False and "on record" in detail, detail)

# The same leniency the preservation probe gives a compressed bullet: wording may change, the
# choice may not - and the client's own `## Goal` label is the same section under another name.
for reworded, reworded_shape in (
    ("## Session intent\n\n- fix the HUD label, then re-run the sweep\n", ""),
    ("## Goal\n\n- fix the HUD label - gates green\n", "compact"),
):
    passed, detail, _ = verify_summary.probe_intent(reworded, reworded_shape, "fix the HUD label")
    check(f"`{reworded.splitlines()[0]}` carrying the recorded goal passes", passed is True, detail)

passed, detail, _ = verify_summary.probe_intent(drifted, "", "")
check("no recorded goal leaves the probe structural, never a guess", passed is True, detail)

# The reader the probe is fed from: `-Intent` writes one line, and an absent file is no goal rather
# than an error - which is what keeps the comparative half off for a session that never set one.
intent_root = repo("intent", {"reports/session_intent.txt": "\n\nship the suffix rename\n"})
check("the recorded goal is read from its first non-empty line",
      verify_summary.read_session_intent(intent_root) == "ship the suffix rename",
      verify_summary.read_session_intent(intent_root))
intent_absent = repo("no-intent", {"README.md": "no goal here\n"})
check("...and a checkout with no recorded goal reads as none, not as an error",
      verify_summary.read_session_intent(intent_absent) == "",
      verify_summary.read_session_intent(intent_absent))

# ------------------------------------------------------------------ the ledger reading
ledger = repo("ledger", {
    "reports/last_gate_summary.txt": (
        "# Tools/preflight.ps1 - 2026-12-08 - mode: full - HEAD a46d1e8\n"
        "# result<TAB>gate<TAB>first line of failure output\n"
        "PASS\tCompile all scripts\n"
        "FAIL\tAnti-slop lint\tTools/x.py:4: banner\n"
        "SKIP\tMigration parity\tmissing tool (CI runs it)\n"
    ),
})
read = verify_summary.read_gates(ledger)
check("the ledger's comment header is not read as a gate", len(read) == 3, str(read))
check("...and the failing line's detail survives for the reader", read[1]["detail"] == "Tools/x.py:4: banner", str(read))
check("a missing ledger is an empty ledger, not a crash", verify_summary.read_gates(WORK) == [], "raised")

# --------------------------------------------------------------------- status parsing
renamed = verify_summary.parse_status("R  Core/Old.gd -> Core/New.gd\n?? Tools/new.py\n")
check("a rename resolves to the file that exists now", renamed == ["Core/New.gd", "Tools/new.py"], str(renamed))
spaced = verify_summary.parse_status('?? "Data/my file.json"\n')
check("a quoted path is unquoted before it is searched for", spaced == ["Data/my file.json"], str(spaced))

# ---------------------------------------------------------------------------- the CLI
def git_repo(name: str, files: dict[str, str]) -> Path:
    """A scratch tree git can list, committed clean so only the later files count as work."""
    root = repo(name, files)
    # `git add` has no `-q`, so each step carries only the quiet it actually accepts.
    for arguments in (
        ["init", "-q"],
        ["add", "-A"],
        ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"],
    ):
        subprocess.run(["git", "-C", str(root), *arguments], capture_output=True, check=False)
    return root


tree = git_repo("cli", {
    ".gitignore": "reports/\n",
    "Tools/fresh.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
# The one real artifact: a file added after the seed commit, so the probe has exactly one path
# to keep and the expectation is a single line rather than a directory listing.
(tree / "Tools" / "late.py").write_text("print('late')\n", encoding="utf-8")

(WORK / "good.md").write_text(
    "# Summary\n\nAdded Tools/late.py.\n\n## Session intent\n\n- ship the deferred-add fix - every gate green\n\n"
    "## Next step\n\n- edit Tools/late.py line 1\n",
    encoding="utf-8",
)
code, out, err = run_cli(tree, "--summary", str(WORK / "good.md"))
check("a summary that names the artifact and the file to edit exits 0", code == 0, out + err)
check("...and says the summary may replace the transcript", "KEPT" in out, out)
check("...saying nothing on stderr, because a passing check is not a warning", err == "", err)

(WORK / "bad.md").write_text("# Summary\n\nstuff happened.\n", encoding="utf-8")
code, out, err = run_cli(tree, "--summary", str(WORK / "bad.md"))
check("a summary that names nothing exits 1", code == 1, out)
check("...and says what to do instead of only that it failed", "REDO" in out, out)
check("...naming the file it dropped", "Tools/late.py" in out, out)

code, out, _err = run_cli(tree, "--summary", str(WORK / "good.md"), "--json")
check("--json carries the verdict for a caller", '"passed": true' in out, out)

(WORK / "empty.md").write_text("   \n", encoding="utf-8")
code, _out, err = run_cli(tree, "--summary", str(WORK / "empty.md"))
check("an empty summary is exit 2, not a pass over nothing", code == 2, str(code))
check("...and says which source it could not read, on stderr", "no summary text" in err, err)

# `--json` is a contract, not a hint: a path that returns before a verdict still owes the caller
# one document, because an empty stdout with exit 2 is indistinguishable from a tool that printed
# nothing - the one shape a scripting caller cannot recover from.
code, out, err = run_cli(tree, "--summary", str(WORK / "empty.md"), "--json")
document = json.loads(out) if out.strip() else {}
check("--json on a refused run still prints one JSON document", code == 2 and bool(document), out or err)
check("...carrying the error and the repair instead of an empty result",
      document.get("passed") is False and "error" in document and "next" in document, out)
check("...and leaving stderr to the human path, so the refusal is not said twice", err == "", err)
check("...naming the source the caller passed rather than the prose's backticked spelling",
      document.get("summary") == str(WORK / "empty.md"), out)

# A root that is only *inside* some repository must not inherit that repository's changes: git
# answers for the whole tree, so the tool has to refuse rather than report the parent's work.
plain = repo("not-a-repo", {"notes.md": "x\n"})
(WORK / "s.md").write_text("# Summary\n\n## Next step\n\n- edit Tools/a.py\n", encoding="utf-8")
code, out, err = run_cli(plain, "--summary", str(WORK / "s.md"))
check("a root git does not own is exit 2 rather than a silent clean working tree", code == 2, str(code))
check("...and says so on stderr, not as a passing summary", "could not list" in err and "KEPT" not in out, err)

code, out, _err = run_cli(plain, "--summary", str(WORK / "s.md"), "--json")
document = json.loads(out) if out.strip() else {}
check("a refused git answer is a JSON document too, not an empty stdout",
      code == 2 and document.get("passed") is False and document.get("error", "").endswith("working tree."), out)


# -------------------------------------------------------------- probe: preservation
NOTE = (
    "# Handoff\n"
    "\n"
    "## Decisions (made in this session)\n"
    "- a tool, not a hook - the extension runs no hooks\n"
    "- one read mode per call - two would print both\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- guessing the ledger format - it is tab separated\n"
)

noted = repo("preserve", {"HANDOFF.md": NOTE})
recorded = verify_summary.read_handoff_sections(noted)
check("the note's decisions and dead ends are read as bullets to carry", len(recorded) == 3, str(recorded))

passed, detail, missing = verify_summary.probe_preservation(
    noted,
    "Decided a tool, not a hook. Kept one read mode per call. Do not retry guessing the ledger format.",
)
check("a summary that keeps the recorded choices passes preservation", passed is True, detail)

passed, detail, missing = verify_summary.probe_preservation(
    noted, "Decided a tool, not a hook. Kept one read mode per call."
)
check("a summary that drops a dead end fails, because the next turn would retry it", passed is False, detail)
check("...and names the approach that went missing, not just a count",
      any("dead end dropped: guessing the ledger format" == line for line in missing), str(missing))

passed, detail, _ = verify_summary.probe_preservation(
    noted, "a tool, not a hook; one read mode per call; guessing the ledger format failed."
)
check("...while a compressed paraphrase of the same choice still counts as kept", passed is True, detail)

template = repo("preserve-template", {
    "HANDOFF.md": (
        "# Handoff\n\n## Decisions (made in this session)\n- <choice you made> - <why, in one line>\n"
        "\n## Dead ends (do not retry)\n- <approach tried> - <why it failed>\n"
    ),
})
passed, detail, _ = verify_summary.probe_preservation(template, "nothing to carry yet")
check("an unfilled template line is a question, never evidence a summary must keep", passed is True, detail)

passed, detail, _ = verify_summary.probe_preservation(repo("preserve-empty", {"notes.md": "x\n"}), "whatever")
check("a tree with no note has nothing to preserve, and says so rather than inventing a miss",
      passed is True and "no decisions or dead ends" in detail, detail)

check("an addendum for nothing missing is empty, so a KEPT summary gets no noise",
      verify_summary.build_addendum([]) == [], str(verify_summary.build_addendum([])))

# ------------------------- the keep record: probing what the prompt handed the summarizer
# `-SmolPrompt` writes the paths and bullets it printed, and these two probes read that record first.
# The case that matters is the one that used to be unpassable: a change wider than one summary can
# hold, and a note that outgrew a screen. There the old probes demanded evidence no summarizer was
# ever shown, so re-running `/smol` could not converge - the 100% failure `--stats` reported.
KEEP_ROWS = (
    "path\tTools/context_pack.py\n"
    "path\tScenes/Cards/CardUI.gd\n"
    "bullet\tDecisions\t- a tool, not a hook - Cline hooks are SDK/CLI-only\n"
    "bullet\tDead ends\t- guessing the ledger format - it is tab separated\n"
)
handed_root = repo("keep-record", {"reports/smol_keep.txt": KEEP_ROWS})
kept_paths, kept_bullets = verify_summary.read_keep_file(handed_root) or ([], [])
check("the keep record reads back as the paths and bullets the prompt printed",
      kept_paths == ["Tools/context_pack.py", "Scenes/Cards/CardUI.gd"] and len(kept_bullets) == 2,
      str((kept_paths, kept_bullets)))
check("...as the sections the preservation probe compares against",
      [entry["section"] for entry in kept_bullets] == ["Decisions", "Dead ends"], str(kept_bullets))

wide = [f"Tools/generated_{index}.py" for index in range(60)] + kept_paths
passed, detail, _ = verify_summary.probe_artifact(
    wide, "edited Tools/context_pack.py and CardUI.gd", kept_paths
)
check("a summary is judged against the paths the prompt handed over, not everything git saw",
      passed is True, detail)
passed, detail, _ = verify_summary.probe_artifact(wide, "edited Tools/context_pack.py", kept_paths)
check("...and still fails when a handed-over path went missing", passed is False, detail)

passed, detail, _ = verify_summary.probe_preservation(
    handed_root, "Decided a tool, not a hook. Do not retry guessing the ledger format.", kept_bullets
)
check("a summary is judged against the bullets it was handed, not every bullet still in the note",
      passed is True, detail)
passed, detail, _ = verify_summary.probe_preservation(handed_root, "Decided a tool, not a hook.", kept_bullets)
check("...and still fails when a handed-over dead end is dropped", passed is False, detail)

check("an absent record leaves both probes on their fallback, so a summary from an older flow checks",
      verify_summary.read_keep_file(repo("keep-absent", {"notes.md": "x\n"})) is None)

# The third state, and the one the fallback used to get wrong: a record with a header and no rows is a
# prompt that handed over nothing - a clean tree with no decisions yet. Reading that as absent sends
# the probes back to `git status`, which counts the files `-SmolPrompt` deliberately leaves out
# (`HANDOFF.md`, `Docs/`, `*.uid`), so the summary is failed for evidence it was never shown. That is
# the original defect in miniature, so it is pinned here rather than trusted.
header_only = repo("keep-header-only", {
    "reports/smol_keep.txt": "# Tools/session_context.ps1 -SmolPrompt - the evidence this prompt "
                             "handed out\n",
})
check("a record that handed over nothing is an empty record, never an absent one",
      verify_summary.read_keep_file(header_only) == ([], []),
      str(verify_summary.read_keep_file(header_only)))
check("...and a blank file is honestly absent, so the fallback still covers an older flow",
      verify_summary.read_keep_file(repo("keep-blank", {"reports/smol_keep.txt": "\n \n"})) is None)

passed, detail, _ = verify_summary.probe_artifact(["Docs/map/x.md"], "any summary", [])
check("an empty record passes artifact without naming a path nobody was handed",
      passed is True and "handed over no paths" in detail, detail)
passed, detail, _ = verify_summary.probe_preservation(
    repo("keep-empty-bullets", {"HANDOFF.md": NOTE}), "any summary", []
)
check("...and preservation likewise, instead of asking for a bullet the prompt never carried",
      passed is True and "handed over no decisions" in detail, detail)

# ------------------------------------------------------------------- the addendum (--patch)
(WORK / "dropped.md").write_text(
    "# Summary\n\nAdded Tools/late.py.\n\n## Next step\n\n- edit Tools/late.py line 1\n",
    encoding="utf-8",
)
patched = repo("patch", {
    "HANDOFF.md": NOTE,
    "Tools/fresh.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
for arguments in (["init", "-q"], ["add", "-A"],
                  ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"]):
    subprocess.run(["git", "-C", str(patched), *arguments], capture_output=True, check=False)

code, out, _err = run_cli(patched, "--summary", str(WORK / "dropped.md"), "--patch")
check("a summary that dropped the dead ends exits 1 with --patch too", code == 1, out)
check("...and prints the addendum block to paste instead of asking for a second /smol",
      "## Missing evidence addendum" in out, out)
check("...naming the dropped approach verbatim, so the paste is the fix", "- dead end dropped: guessing" in out, out)

(WORK / "kept.md").write_text(
    "# Summary\n\nAdded Tools/late.py. A tool, not a hook; one read mode per call; "
    "guessing the ledger format failed.\n\n## Session intent\n\n- keep the addendum fix - the re-check is KEPT\n\n"
    "## Next step\n\n- edit Tools/late.py line 1\n",
    encoding="utf-8",
)
code, out, _err = run_cli(patched, "--summary", str(WORK / "kept.md"), "--patch")
check("a summary that keeps everything is KEPT with --patch and prints no addendum", code == 0 and "KEPT" in out, out)
check("...so the block only appears when there is something to patch in",
      "Missing evidence addendum" not in out, out)

code, out, _err = run_cli(patched, "--summary", str(WORK / "dropped.md"), "--json", "--patch")
check("--json carries the addendum when asked", '"addendum"' in out and "Missing evidence addendum" in out, out)

# ------------------------------------------------- the record, end to end through `main()`
# The producer is PowerShell and the consumer is Python, and the only thing holding them together is
# the row format - so the wire is pinned here, not only in each half's own suite. The tree is dirtied
# in both ways at once: a path the record handed over, and a `Docs/` file it never mentioned. The
# summary names the first and passes, which is the defect this seam exists to remove.
wired = repo("keep-wired", {
    "HANDOFF.md": NOTE,
    "Tools/fresh.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
    "reports/smol_keep.txt": "path\tTools/fresh.py\n",
})
for arguments in (["init", "-q"], ["add", "-A"],
                  ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"]):
    subprocess.run(["git", "-C", str(wired), *arguments], capture_output=True, check=False)
(wired / "Tools" / "fresh.py").write_text("print('edited')\n", encoding="utf-8")
(wired / "Docs").mkdir(exist_ok=True)
(wired / "Docs" / "notes.md").write_text("generated\n", encoding="utf-8")
(WORK / "wired.md").write_text(
    "# Summary\n\n"
    "## Session intent\n\n- keep the record honest - the checker judges what the prompt printed\n\n"
    "## Next step\n\n- edit Tools/fresh.py line 1\n\n"
    "## Decisions\n\n- a record, not a re-derivation - the prompt is the only one that knows\n\n"
    "## Dead ends\n\n- demanding every path in git status - the prompt caps its list\n",
    encoding="utf-8",
)
code, out, _err = run_cli(wired, "--summary", str(WORK / "wired.md"), "--no-record")
check("main() judges the tree on the record: a dirty `Docs/` file nobody handed over is not a miss",
      code == 0 and "KEPT" in out, out)
check("...and the note's own bullets are not demanded when the record handed over none",
      "the prompt handed over no decisions" in out, out)

(wired / "reports" / "smol_keep.txt").write_text(
    "path\tTools/fresh.py\npath\tDocs/notes.md\n", encoding="utf-8"
)
code, out, _err = run_cli(wired, "--summary", str(WORK / "wired.md"), "--no-record")
check("...while a path the record *did* hand over still fails, so the seam is not a way to pass",
      code == 1 and "Docs/notes.md" in out, out)


# The clipboard is the one source a headless run cannot own, so the program is stubbed: the question
# is whether the tool asks the right platform program, and whether a copy that never happened can
# still read as a pass. Both answers are about control flow, not about this machine's clipboard.
def stub_runner(answers: dict[str, tuple[int, bytes]]):
    """A `subprocess.run` stand-in: the program's name decides the answer; a missing tool raises.

    The answer is bytes, because the tool's transport is bytes: a stub handing back decoded text
    would hide exactly the codepage defect the Windows row exists to avoid.
    """

    def run(command, **_kwargs):
        answer = answers.get(command[0])
        if answer is None:
            raise FileNotFoundError(command[0])
        code, payload = answer
        return subprocess.CompletedProcess(command, code, payload, b"")

    return run


def swap_run(replacement, body):
    """Run `body` with the module's process runner replaced, restoring the real one afterwards."""
    original = verify_summary.subprocess.run
    verify_summary.subprocess.run = replacement
    try:
        return body()
    finally:
        verify_summary.subprocess.run = original


readers = verify_summary.CLIPBOARD_READERS[verify_summary.platform_key()]
writers = verify_summary.CLIPBOARD_WRITERS[verify_summary.platform_key()]
reader_program, reader_codec = readers[0][0][0], readers[0][1]
writer_program, writer_codec = writers[0][0][0], writers[0][1]

# The non-ASCII case is the point of a byte transport: this machine's console page is cp1252, so a
# text-mode round trip returned `-` for an em-dash, `???` for CJK, and raised on the write. `—` is
# not decoration - `HANDOFF.md` and these workflows are written with it.
NON_ASCII = "em — dash, 日本語, 100% [Value]"


def clipboard_payload(text: str, codec: str) -> bytes:
    """What the platform program prints for `text`, in that row's own transport."""
    return base64.b64encode(text.encode("utf-8")) if codec == "base64" else text.encode("utf-8")


got = swap_run(
    stub_runner({reader_program: (0, clipboard_payload("clip text", reader_codec))}),
    verify_summary.read_clipboard,
)
check("read_clipboard asks this platform's own program and returns what it printed",
      got == "clip text", repr(got))

got = swap_run(
    stub_runner({reader_program: (0, clipboard_payload(NON_ASCII, reader_codec))}),
    verify_summary.read_clipboard,
)
check("...including the em-dash and CJK a summary written in another codepage carries",
      got == NON_ASCII, repr(got))

got = swap_run(stub_runner({reader_program: (1, b"")}), verify_summary.read_clipboard)
check("a program that fails is an empty clipboard, never a pass over nothing", got == "", repr(got))

got = swap_run(stub_runner({}), verify_summary.read_clipboard)
check("no installed clipboard program reads as empty instead of crashing the check", got == "", repr(got))

unreadable = b"not base64 at all" if reader_codec == "base64" else b"\xff\xfe broken"
got = swap_run(stub_runner({reader_program: (0, unreadable)}), verify_summary.read_clipboard)
check("bytes that are neither the transport nor UTF-8 read as empty, never as a crash mid-check",
      got == "", repr(got))

check("write_clipboard reports False when no program answered, so the caller can say so",
      swap_run(stub_runner({}), lambda: verify_summary.write_clipboard("x")) is False, "reported a copy")

check("...and a writer that exits non-zero is not a copy either",
      swap_run(stub_runner({writer_program: (1, b"")}), lambda: verify_summary.write_clipboard("x"))
      is False, "reported a copy")

handed: list[bytes] = []


def capture_stdin(command, **kwargs):
    handed.append(kwargs.get("input", b""))
    return subprocess.CompletedProcess(command, 0, b"", b"")


wrote = swap_run(capture_stdin, lambda: verify_summary.write_clipboard(NON_ASCII))
check("write_clipboard hands the text to the program's stdin",
      wrote is True and len(handed) == 1, f"{wrote} {handed}")
rebuilt = (
    base64.b64decode(handed[0]).decode("utf-8")
    if writer_codec == "base64"
    else handed[0].decode("utf-8")
)
check("...as UTF-8 the far side can rebuild, so a non-ASCII addendum survives the copy",
      rebuilt == NON_ASCII, repr(handed))
check("...and the Windows row puts pure ASCII on the wire, so no codepage can touch it",
      verify_summary.encode_clipboard(NON_ASCII, "base64").isascii(),
      repr(verify_summary.encode_clipboard(NON_ASCII, "base64")))

# The `/smol` loop without a file: the summary is read back out of the clipboard, and the addendum
# goes back into it, so neither half needs a scratch file the next turn has to find.
original_read = verify_summary.read_clipboard
verify_summary.read_clipboard = lambda: (
    "# Summary\n\nAdded Tools/late.py.\n\n## Session intent\n\n- verify the clipboard summary - KEPT\n\n"
    "## Next step\n\n- edit Tools/late.py line 1\n"
)
try:
    code, out, err = run_cli(tree, "--clipboard")
finally:
    verify_summary.read_clipboard = original_read
check("--clipboard verifies the summary /smol left on the clipboard, with no file to name", code == 0, out + err)
check("...and prints the clipboard as the source, so the verdict says what was judged",
      "verify_summary: clipboard" in out, out)

original_read = verify_summary.read_clipboard
verify_summary.read_clipboard = lambda: "   \n"
try:
    code, _out, err = run_cli(tree, "--clipboard")
finally:
    verify_summary.read_clipboard = original_read
check("an empty clipboard is exit 2, so a copy that never happened cannot read as a pass",
      code == 2, str(code))
check("...naming the clipboard as the source it could not read",
      "no summary text from the clipboard" in err, err)

# `--copy` with the one structural failure: intent has no pasteable line, so there is nothing to put
# on the clipboard. The run must say that plainly instead of claiming every probe passed.
structural = WORK / "structural.md"
structural.write_text(
    "# Summary\n\nAdded Tools/late.py.\n\n## Next step\n\n- edit Tools/late.py line 1\n",
    encoding="utf-8",
)
code, out, err = run_cli(tree, "--summary", str(structural), "--copy")
check("a miss with no pasteable line is exit 1, so the check cannot pass by copying nothing",
      code == 1, out + err)
check("...and `--copy` names the structural miss instead of claiming every probe passed",
      "the miss is a missing section, not a lost line" in out
      and "nothing to copy - every probe passed" not in out, out)

# Two sources in one call would judge whichever the tool happened to read while the reader believed
# the other was checked, so argparse refuses the pair instead of silently picking a winner.
try:
    with contextlib.redirect_stderr(io.StringIO()):
        verify_summary.main(["--clipboard", "--summary", "x.md", "--root", str(tree)])
    ambiguous = False
except SystemExit as exit_code:
    ambiguous = exit_code.code == 2
check("--clipboard and --summary are refused together, so the checked source is never ambiguous",
      ambiguous, str(ambiguous))

# A CJK or em-dash bullet is ordinary summary text, so the report must carry it rather than die on
# the console page: the detail names the dropped bullet verbatim, and the harness's StringIO stands
# in for the redirected stdout where a cp1252 encode would have raised mid-report.
cjk = repo("cjk", {
    "HANDOFF.md": "# Handoff\n\n## Dead ends\n\n- guessing the 日本語 ledger - it failed\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
for arguments in (["init", "-q"], ["add", "-A"],
                  ["-c", "user.email=test@example.com", "-c", "user.name=test",
                   "commit", "-m", "seed", "-q"]):
    subprocess.run(["git", "-C", str(cjk), *arguments], capture_output=True, check=False)
(WORK / "cjk.md").write_text(
    "# Summary\n\nNothing.\n\n## Next step\n\n- edit Tools/x.py line 1\n", encoding="utf-8"
)
code, out, _err = run_cli(cjk, "--summary", str(WORK / "cjk.md"))
check("a non-ASCII bullet is reported verbatim instead of crashing the check",
      code == 1 and "日本語" in out, out)

captured: list[str] = []


def capture_copy(text: str) -> bool:
    captured.append(text)
    return True


def with_writer(writer, body):
    """Run `body` with `write_clipboard` replaced, restoring the real one afterwards."""
    original = verify_summary.write_clipboard
    verify_summary.write_clipboard = writer
    try:
        return body()
    finally:
        verify_summary.write_clipboard = original


code, out, _err = with_writer(
    capture_copy, lambda: run_cli(patched, "--summary", str(WORK / "dropped.md"), "--copy")
)
check("--copy puts the addendum on the clipboard, so the paste is one keystroke",
      bool(captured) and "## Missing evidence addendum" in captured[0], str(captured[:1]))
check("...and still exits 1, because the pasted summary is what has to be re-checked", code == 1, str(code))
check("...telling the reader that the paste is the next step", "on the clipboard" in out, out)

captured.clear()
code, out, _err = with_writer(
    capture_copy, lambda: run_cli(patched, "--summary", str(WORK / "kept.md"), "--copy")
)
check("a KEPT summary has nothing to copy, and says that instead of inventing a failure",
      code == 0 and captured == [] and "nothing to copy" in out, out)

code, out, _err = with_writer(
    lambda _text: False,
    lambda: run_cli(patched, "--summary", str(WORK / "dropped.md"), "--copy"),
)
check("a copy no program took says so and leaves the printed block as the by-hand fallback",
      code == 1 and "no clipboard program answered" in out and "## Missing evidence addendum" in out,
      out)

code, out, _err = with_writer(
    capture_copy, lambda: run_cli(patched, "--summary", str(WORK / "dropped.md"), "--json", "--copy")
)
check("--json --copy reports the copy, so a caller can tell a paste from a failure",
      '"copied": true' in out, out)


# The addendum is pasted back in and re-checked, so it has to be complete. A block cut at the
# display cap reports the same miss forever, which teaches the reader the tool cannot be trusted -
# exactly the habit the check exists to prevent.
wide = repo("patch-wide", {
    "HANDOFF.md": NOTE,
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
for arguments in (["init", "-q"], ["add", "-A"],
                  ["-c", "user.email=test@example.com", "-c", "user.name=test", "commit", "-m", "seed", "-q"]):
    subprocess.run(["git", "-C", str(wide), *arguments], capture_output=True, check=False)
(wide / "Tools").mkdir(exist_ok=True)
wide_count = verify_summary.MISSING_SHOWN + 2
for index in range(wide_count):
    (wide / f"Tools/wide_{index}.py").write_text("x = 1\n", encoding="utf-8")

wide_summary = WORK / "wide_dropped.md"
wide_summary.write_text(
    "# Summary\n\nNothing worth naming.\n\n## Session intent\n\n- patch every dropped path - the re-check is KEPT\n\n"
    "## Next step\n\n- edit Tools/late.py line 1\n",
    encoding="utf-8",
)
code, out, _err = run_cli(wide, "--summary", str(wide_summary), "--patch")
check("a summary that dropped more paths than the display cap still exits 1", code == 1, out)
check("...and the addendum names every one of them, not just the first screenful",
      all(f"- changed path not named: Tools/wide_{index}.py" in out for index in range(wide_count)), out)
check("...while the console verdict stays capped, so a wide change cannot bury the result",
      "(the --patch block lists them all)" in out, out)

wide_patched = WORK / "wide_patched.md"
wide_patched.write_text(
    wide_summary.read_text(encoding="utf-8") + "\n" + out[out.index("## Missing evidence addendum"):],
    encoding="utf-8",
)
code, out, _err = run_cli(wide, "--summary", str(wide_patched))
check("...so pasting that block once converges: the re-check is KEPT", code == 0 and "KEPT" in out, out)

over = verify_summary.build_addendum(
    [f"evidence {index}" for index in range(verify_summary.ADDENDUM_LIMIT + 5)]
)
check("past its limit the addendum stops pretending one paste will fix the summary",
      any("lost too much to patch" in line for line in over), "\n".join(over))
check("...and still shows the first lines, so the shape of the loss is visible",
      sum(1 for line in over if line.startswith("- evidence")) == verify_summary.ADDENDUM_LIMIT,
      "\n".join(over))

# ------------------------------------------------------------------ the probe history
# A named attendance record: the rates are only as good as the rows, so the cases below are the two
# ways a history lies - a run recorded twice (which inflates the rate it exists to measure) and a
# truncated line (which must cost one row, not the whole file).
history_root = repo("history", {"reports/last_gate_summary.txt": "PASS\tCompile all scripts\n"})
verdicts = [
    {"probe": "intent", "status": "PASS", "missing": []},
    {"probe": "recall", "status": "PASS", "missing": []},
    {"probe": "artifact", "status": "FAIL", "missing": ["changed path not named: Tools/a.py"]},
    {"probe": "continuation", "status": "PASS", "missing": []},
    {"probe": "preservation", "status": "PASS", "missing": []},
]
verify_summary.record(history_root, "clipboard", verdicts, False)
rows = verify_summary.read_history(history_root)
check("a run is recorded as one readable row", len(rows) == 1 and rows[0]["passed"] is False, str(rows))
check("...carrying each probe's verdict, so a rate can be computed later",
      verify_summary.probe_status(rows[0], "artifact") == "FAIL", str(rows))
check("...and the count of what went missing under the probe that lost it",
      verify_summary._missing(rows[0]) == {"artifact": 1}, str(rows))
check("...stamped with the checker contract that judged it",
      verify_summary.row_schema(rows[0]) == verify_summary.RECORD_SCHEMA, str(rows))
check("a row from before the stamp reads as schema 0, not the current one",
      verify_summary.row_schema({"passed": True}) == 0, "")
check("the record writes the .gdignore guard, so the editor never imports the report dir",
      (history_root / "reports" / ".gdignore").is_file(), "")

kept_verdicts = [
    {"probe": "intent", "status": "PASS", "missing": []},
    {"probe": "recall", "status": "PASS", "missing": []},
    {"probe": "artifact", "status": "PASS", "missing": []},
    {"probe": "continuation", "status": "PASS", "missing": []},
    {"probe": "preservation", "status": "PASS", "missing": []},
]
verify_summary.record(history_root, "clipboard", kept_verdicts, True)
check("a second run appends rather than replacing, so a streak survives",
      len(verify_summary.read_history(history_root)) == 2, "")

truncated = repo("history-truncated", {"reports/summary_history.jsonl": ""})
history_path = truncated / "reports" / "summary_history.jsonl"
history_path.write_text(
    '{"passed": true, "probes": {"recall": "PASS"}}\n{"passed": fal\n', encoding="utf-8"
)
survived = verify_summary.read_history(truncated)
check("a line a killed run truncated costs one row, never the whole history", len(survived) == 1, str(survived))
check("a tree with no history reads as an empty one rather than crashing",
      verify_summary.read_history(repo("history-none", {"notes.md": "x\n"})) == [], "")

check("a row that predates a probe reads `?`, so an old row cannot fake a pass",
      verify_summary.probe_status({"probes": {"recall": "PASS"}}, "artifact") == "?", "")
check("a row with no probes at all reads `?` too",
      verify_summary.probe_status({"passed": True}, "recall") == "?", "")


# `--stats` is the answer the check raises next: which probe this checkout keeps losing, and how
# often. It is read from the history alone - no summary is judged - so it costs no row of its own.
code, out, _err = run_cli(history_root, "--stats")
check("--stats needs no summary and exits 0", code == 0, out)
check("...reporting the run count and the split",
      "2 run(s)" in out and "1 KEPT" in out and "1 REDO" in out, out)
check("...naming the probe that actually failed, with its rate",
      any(line.strip().startswith("artifact") and "1/2" in line for line in out.splitlines()), out)
check("...and showing the recent streak with what each run dropped", "artifact 1" in out, out)

# `--json` has to mean the same thing in every mode: a `--stats --json` that printed the human
# table would be a flag silently ignored, and the caller parsing it gets nothing usable.
code, out, _err = run_cli(history_root, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
probes = {entry.get("probe"): entry for entry in document.get("probes", []) if isinstance(entry, dict)}
check("--stats --json answers in JSON instead of ignoring the flag",
      code == 0 and document.get("runs") == 2 and document.get("kept") == 1, out)
check("...with the same per-probe numbers the human table shows",
      probes.get("artifact", {}).get("failed") == 1, out)
check("...and the majority rule carried across, so a tuner reads the same advice either way",
      probes.get("artifact", {}).get("tune_keep_list") is False, out)

empty_stats = repo("history-empty", {"reports/last_gate_summary.txt": "PASS\tCompile all scripts\n"})
code, out, _err = run_cli(empty_stats, "--stats")
check("--stats on a checkout that never ran the check says so instead of printing zeros",
      code == 0 and "no run recorded yet" in out, out)

code, out, _err = run_cli(empty_stats, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
check("--stats --json with no history is an empty document, not a prose paragraph",
      code == 0 and document.get("runs") == 0 and len(document.get("probes", [])) == 5, out)

# SCHEMA: a retired-contract row is history, not a live alarm - rates read only the current one.
# A row stamped for a different contract (not only an unstamped one) is retired the same way.
legacy_rows = (
    '{"when": "2025-12-01T00:00:00", "passed": false, "probes": {"artifact": "FAIL"}}\n'
    '{"when": "2025-12-02T00:00:00", "passed": false, "probes": {"artifact": "FAIL"}}\n'
    '{"schema": %d, "when": "2025-12-03T00:00:00", "passed": false, '
    '"probes": {"artifact": "FAIL"}}\n' % (verify_summary.RECORD_SCHEMA + 1)
)
mixed = repo("history-legacy", {"reports/summary_history.jsonl": legacy_rows})
verify_summary.record(
    mixed,
    "clipboard",
    [
        {"probe": "intent", "status": "PASS", "missing": []},
        {"probe": "recall", "status": "PASS", "missing": []},
        {"probe": "artifact", "status": "PASS", "missing": []},
        {"probe": "continuation", "status": "PASS", "missing": []},
        {"probe": "preservation", "status": "PASS", "missing": []},
    ],
    True,
)
code, out, _err = run_cli(mixed, "--stats")
check("--stats scores only the rows stamped with the current checker contract",
      code == 0 and "1 run(s), 1 KEPT, 0 REDO" in out, out)
check("...so a retired FAIL cannot read as a live alarm",
      any(line.strip().startswith("artifact") and "failed   0/1" in line for line in out.splitlines()), out)
check("...and the legacy rows it left out are named, not silently dropped",
      "3 legacy row(s) not scored" in out, out)

code, out, _err = run_cli(mixed, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
probes = {entry.get("probe"): entry for entry in document.get("probes", []) if isinstance(entry, dict)}
check("--stats --json reports the same current-row counts as the prose",
      code == 0 and document.get("runs") == 1 and document.get("kept") == 1, out)
check("...the legacy count beside them, so a parser can tell the history was trimmed",
      document.get("legacy") == 3, out)
check("...with the recent streak holding only current-contract runs",
      len(document.get("recent", [])) == 1 and probes.get("artifact", {}).get("failed") == 0, out)

legacy_only = repo("history-legacy-only", {"reports/summary_history.jsonl": legacy_rows})
code, out, _err = run_cli(legacy_only, "--stats")
check("a history of nothing but legacy rows names the count instead of claiming nothing was recorded",
      code == 0 and "3 legacy row(s) not scored" in out, out)

code, out, _err = run_cli(legacy_only, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
check("...and the JSON says the same, with no run scored and the legacy count present",
      code == 0 and document.get("runs") == 0 and document.get("legacy") == 3, out)


# The failure rate is what decides where the keep-list gets tightened, so the majority rule is
# pinned: a probe failing more often than not is named as the one to tune.
mostly = repo("history-majority", {"notes.md": "x\n"})
for index in range(3):
    verify_summary.record(
        mostly,
        "clipboard",
        [
            {"probe": "intent", "status": "PASS", "missing": []},
            {"probe": "recall", "status": "PASS", "missing": []},
            {"probe": "artifact", "status": "FAIL" if index < 2 else "PASS", "missing": ["x"]},
            {"probe": "continuation", "status": "PASS", "missing": []},
            {"probe": "preservation", "status": "PASS", "missing": []},
        ],
        index >= 2,
    )
code, out, _err = run_cli(mostly, "--stats")
check("the probe failing most runs is named as the one the keep-list must fix",
      "tune the keep-list here" in out, out)
check("...and a probe failing in the minority is not flagged", out.count("tune the keep-list here") == 1, out)

code, out, _err = run_cli(mostly, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
probes = {entry.get("probe"): entry for entry in document.get("probes", []) if isinstance(entry, dict)}
check("...and the JSON carries the same flag, so a caller tunes the same probe as the reader",
      probes.get("artifact", {}).get("tune_keep_list") is True, out)
check("...leaving the minority probe unflagged there too", probes.get("intent", {}).get("tune_keep_list") is False, out)

# JUDGED: a NOTE or ? is not a verdict - per-row rates printed 85.7% where the eval read 6/6.
judged_root = repo("history-judged", {"notes.md": "x\n"})


def note_verdicts(preservation: str) -> list[dict[str, object]]:
    return [
        {"probe": "intent", "status": "PASS", "missing": []},
        {"probe": "recall", "status": "PASS", "missing": []},
        {"probe": "artifact", "status": "PASS", "missing": []},
        {"probe": "continuation", "status": "PASS", "missing": []},
        {"probe": "preservation", "status": preservation, "missing": ["dead end dropped: x"]},
    ]


verify_summary.record(judged_root, "transcript", note_verdicts("FAIL"), False)
verify_summary.record(judged_root, "transcript", note_verdicts("NOTE"), True)
code, out, _err = run_cli(judged_root, "--stats")
check("a NOTE is not a judged failure, so one FAIL beside it reads 1/1 rather than 1/2",
      any(line.strip().startswith("preservation") and "1/1" in line for line in out.splitlines()), out)

only_note = repo("history-only-note", {"notes.md": "x\n"})
verify_summary.record(only_note, "transcript", note_verdicts("NOTE"), True)
code, out, _err = run_cli(only_note, "--stats")
check("a probe nothing judged says n/a instead of a passing 0%",
      any(line.strip().startswith("preservation") and "0/0" in line and "n/a" in line
          for line in out.splitlines()), out)
code, out, _err = run_cli(only_note, "--stats", "--json")
document = json.loads(out) if out.strip() else {}
probes = {entry.get("probe"): entry for entry in document.get("probes", []) if isinstance(entry, dict)}
check("...and the JSON carries the judged count beside the failures",
      probes.get("preservation", {}).get("judged") == 0
      and probes.get("preservation", {}).get("failed") == 0
      and probes.get("preservation", {}).get("tune_keep_list") is False, out)
check("...reporting the rate as null rather than a passing 0.0, so a caller cannot misread no data",
      probes.get("preservation", {}).get("rate") is None, out)

# A re-check of the same summary must not become a second data point: it would count one lost
# artifact twice and teach the rates something that never happened.
quiet = git_repo("history-no-record", {"reports/last_gate_summary.txt": "PASS\tCompile all scripts\n"})
(WORK / "quiet.md").write_text("# Summary\n\nnothing.\n", encoding="utf-8")
run_cli(quiet, "--summary", str(WORK / "quiet.md"))
check("a plain run records, so the rates come from the checks that actually happened",
      len(verify_summary.read_history(quiet)) == 1, str(verify_summary.read_history(quiet)))
run_cli(quiet, "--summary", str(WORK / "quiet.md"), "--no-record")
check("--no-record judges the summary without adding a row",
      len(verify_summary.read_history(quiet)) == 1, str(verify_summary.read_history(quiet)))

# ------------------------------------------------------------- source: the client's transcript
# A single session cannot hand this check its input as an argument: `/smol` writes the summary into
# the conversation and nowhere else. The client does persist that conversation, so the check reads
# it back - and the one way that source can lie is by judging the keep-list prompt (which quotes the
# whole skeleton) as if it were the answer. Both halves are pinned here.
PROMPT_ROW = (
    "Summarise this session as a note the next turn resumes from. Answer with exactly these\n"
    "sections, in this order:\n\n"
    "## Session intent\n- <the goal this session serves> - <what \"done\" looks like>\n\n"
    "## State\n- Branch / commit: main @ 1234abc\n\n"
    "## Next step\n- <file>: <the one edit that comes next>\n\n"
    "## Verified\n- <the exact command that passed>\n\n"
    "## Dead ends (do not retry)\n- <approach that failed>\n\n"
    "## Decisions\n- <choice you made>\n\n"
    "## Open questions\n- <what a reviewer must decide>\n\n"
    "Fill every section from this session; drop gate logs, tool output."
)
SUMMARY_ROW = (
    "## Session intent\n- ship the transcript source - done when the check reads /smol's answer\n\n"
    "## State\n- Gates: 1 PASS, 0 FAIL, 0 SKIP\n\n"
    "## Next step\n- Tools/late.py: add the guard\n\n"
    "## Verified\n- python Tools/verify_summary_test.py - all checks passed\n\n"
    "## Dead ends\n- none\n\n"
    "## Decisions\n- read the summary from the transcript - the clipboard is where it gets skipped\n\n"
    "## Open questions\n- none"
)


# Unique per transcript case, so no two cases read each other's history.
TASK_NUMBER = [0]


def transcript(*rows: dict[str, str]) -> Path:
    """One task directory holding the given conversation rows as the client persists them.

    The directory name is a counter rather than a hash of the rows: two cases must not share a
    transcript, and a hash of a tuple of strings is salted per process, so it would name a
    different directory on every run.
    """
    task = WORK / f"task-{TASK_NUMBER[0]}"
    TASK_NUMBER[0] += 1
    task.mkdir(parents=True, exist_ok=True)
    (task / "api_conversation_history.json").write_text(
        json.dumps([{**row, "ts": 0} for row in rows]), encoding="utf-8"
    )
    return task


found = verify_summary.summary_in_transcript(
    [("m1 user", PROMPT_ROW), ("m2 assistant", SUMMARY_ROW)]
)
check("the summary is read out of the transcript, so no clipboard round trip is needed",
      found is not None and found[0] == "m2 assistant", str(found))
check("...and the row returned is the answer, not the prompt that asked for it",
      found is not None and "ship the transcript source" in found[1], str(found))

found = verify_summary.summary_in_transcript([("m1 user", PROMPT_ROW)])
check("a transcript holding only the keep-list prompt answers no summary rather than judging it",
      found is None, str(found))

found = verify_summary.summary_in_transcript([("m1 user", PROMPT_ROW), ("m2 user", SUMMARY_ROW)])
check("a client that inserts the summary as a user message is still read, newest row first",
      found is not None and found[0] == "m2 user", str(found))

found = verify_summary.summary_in_transcript(
    [("m1 assistant", SUMMARY_ROW), ("m2 assistant", SUMMARY_ROW.replace("ship the transcript", "ship v2 transcript"))]
)
check("when a session compacted twice, the newer summary is the one judged",
      found is not None and "v2" in found[1], str(found))

# A block that merely opens with one of the headings is prose, not a summary: the count is the floor.
found = verify_summary.summary_in_transcript([("m1 assistant", "## State\n- all good\n")])
check("one heading is not a summary, so a stray note is never judged as one", found is None, str(found))

# The summary the client writes itself when an automatic compaction fires carries five headings, not the
# seven `/smol` is asked for - and it is the note a session actually resumes from after the compaction
# nobody asked for. A checker that only knew the keep-list's skeleton answered "the newest reply does not
# answer in that shape" over the one summary in the transcript.
COMPACT_ROW = (
    "Context summary:\n\n"
    "## Goal\nDiagnose why the letterbox never appears for an ally or the boss.\n\n"
    "## State\n- Done: mapped the cue path through StageBinding.gd\n"
    "- Blocked: `read_files` and `run_commands` return completely empty output. Do not call them.\n\n"
    "## Highlights\n- the shader uniform is set and never raised\n\n"
    "## Next\n- Scenes/BattleScene/BattleStage.gd: raise the letterbox before play_skill_cue\n\n"
    "## Files\n- Scenes/BattleScene/BattleStage.gd"
)
check("the client's own auto-compaction summary is recognised as a summary",
      verify_summary.skeleton_kind(COMPACT_ROW) == "compact", verify_summary.skeleton_kind(COMPACT_ROW))
check("...while the keep-list's seven sections are still read as `/smol`'s answer",
      verify_summary.skeleton_kind(SUMMARY_ROW) == "smol", verify_summary.skeleton_kind(SUMMARY_ROW))
check("...and a note that answers in neither shape is judged as neither",
      verify_summary.skeleton_kind("## State\n- all good\n") == "", "")
found = verify_summary.summary_in_transcript([("m1 user", "anything"), ("m2 user", COMPACT_ROW)])
check("so a transcript that holds only an automatic summary still yields one to judge",
      found is not None and found[0] == "m2 user", str(found))

# The claim that starts the loop this check now reports: a summary that says a tool answers nothing, and
# a session that obeys it. It is a note beside the verdict, never a probe - the five probes judge what the
# summary kept, and a summary is allowed to be wrong about the harness.
check("a summary claiming a tool is broken is reported by name",
      verify_summary.tool_outage(COMPACT_ROW) == "read_files",
      verify_summary.tool_outage(COMPACT_ROW))
check("...while a summary that claims nothing gets no note",
      verify_summary.tool_outage(SUMMARY_ROW) == "", verify_summary.tool_outage(SUMMARY_ROW))

from_transcript = git_repo("transcript-source", {
    ".gitignore": "reports/\n",
    "Tools/seed.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
(from_transcript / "Tools" / "late.py").write_text("print('late')\n", encoding="utf-8")
task = transcript({"role": "user", "content": PROMPT_ROW}, {"role": "assistant", "content": SUMMARY_ROW})
code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(task))
check("--latest-transcript judges /smol's answer end to end and is KEPT when it kept the evidence",
      code == 0 and "KEPT" in out, out + err)
check("...naming the transcript and the row as the source, so the verdict says what was judged",
      "transcript:" in out and "m2 assistant" in out, out)
check("...and the addendum path is not needed, because nothing went missing", "Missing evidence" not in out, out)

# End to end for the shape the client writes itself: the row is found, judged, and its claim named.
auto_task = transcript({"role": "user", "content": COMPACT_ROW})
code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(auto_task), "--json")
document = json.loads(out) if out.strip() else {}
check("--latest-transcript judges an automatic summary instead of refusing the shape",
      code in (0, 1) and document.get("shape") == "compact" and document.get("probes"),
      out + err)
check("...naming the tool the summary claims is broken",
      document.get("tool_outage") == "read_files", out)
code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(auto_task))
check("...and saying so in prose, so the next turn tests the claim instead of obeying it",
      "note:" in out and "read_files" in out, out + err)

# The row shape that produced a false REDO on this repository's own store: a `run_commands` result whose
# Python heredoc printed `## Goal`, `## State` and `## Next`. Three headings and no opening marker is not
# a summary, and judging it reported fifteen decisions dropped from a command's own echo.
DUMP = "[{'query': 'print(1)'}]\n\n## Goal\nx\n\n## State\ny\n\n## Next\nz\n"
check("a tool result that prints the headings is not a summary",
      verify_summary.skeleton_kind(DUMP) == "", verify_summary.skeleton_kind(DUMP))
check("...so a transcript that holds only one yields none to judge",
      verify_summary.summary_in_transcript([("m1 user", DUMP)]) is None,
      str(verify_summary.summary_in_transcript([("m1 user", DUMP)])))

# LIVE BUG: a HANDOFF.md echo cleared the 3-heading floor and shadowed the compaction file.
HANDOFF_DUMP = (
    "run_commands\nif (Test-Path HANDOFF.md) { Select-String -Path HANDOFF.md -Pattern '^## Dead ends' }\n"
    "## Verified (ran and passed)\n- `python Tools/verify_summary_test.py` - all checks passed\n\n"
    "## Next step\n- Tools/late.py: add the guard\n\n"
    "## Dead ends (do not retry)\n- poll the ledger by hand - it is tab separated\n\n"
    "## Decisions (made in this session)\n- read the summary from the transcript - the clipboard is skipped\n\n"
    "## Open questions\n- none\n"
)
check("a HANDOFF.md dump answers five headings and is still not a /smol summary",
      verify_summary.skeleton_kind(HANDOFF_DUMP) == "", verify_summary.skeleton_kind(HANDOFF_DUMP))
check("...so a transcript holding only one yields none to judge",
      verify_summary.summary_in_transcript([("m1 user", HANDOFF_DUMP)]) is None,
      str(verify_summary.summary_in_transcript([("m1 user", HANDOFF_DUMP)])))

dump_repo = git_repo("dump-vs-compaction", {
    ".gitignore": "reports/\n",
    "Tools/seed.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
dump_dir = transcript({"role": "user", "content": HANDOFF_DUMP})
(dump_dir / "api_conversation_history.compaction.json").write_text(
    json.dumps({"messages": [{"role": "user", "content": COMPACT_ROW}]}), encoding="utf-8"
)
code, out, err = run_cli(dump_repo, "--latest-transcript", "--task-dir", str(dump_dir), "--json")
document = json.loads(out) if out.strip() else {}
check("the compaction file beside the transcript wins over a HANDOFF.md dump inside it",
      document.get("shape") == "compact" and "compaction.json" in str(document.get("summary", "")),
      out + err)

# The note reads a quotation as a report of an old claim, not as an assertion - the shape a session
# writes after it fixed the loop, and the one summary that must not be flagged.
check("a quotation of the claim gets no note",
      verify_summary.tool_outage("the old note claimed `read_files` returns nothing") == "",
      verify_summary.tool_outage("the old note claimed `read_files` returns nothing"))

# The summary this client writes lives beside the conversation, not in it: `<id>.messages.json` and
# `<id>.compaction.json`. A checker that read only the conversation refused the one summary on disk and
# sent the reader to re-run `/smol`.
auto_dir = transcript({"role": "user", "content": "work in the checkout"})
(auto_dir / "api_conversation_history.compaction.json").write_text(
    json.dumps({"messages": [{"role": "user", "content": COMPACT_ROW}]}), encoding="utf-8"
)
beside = verify_summary.compaction_summary(auto_dir / "api_conversation_history.json")
check("the summary a compaction left beside the conversation is found there",
      beside is not None and beside[1].startswith("Context summary:"), str(beside)[:120])
check("...and a file that records no source count proves no chronology, so it never outranks an answer",
      beside is not None and beside.source_count == 0, str(beside)[:120])

# CHRONOLOGY: an answer older than the compaction's count is the note it replaced, not the note.
check("a row before the compaction's source count is stale evidence",
      verify_summary.row_position("m90 assistant") == 90
      and verify_summary.before_compaction("m90 assistant", 293), "")
check("...while a row after it is the newer answer, and a label naming no index proves nothing",
      not verify_summary.before_compaction("m300 assistant", 293)
      and not verify_summary.before_compaction("summary", 293), "")
check("...the count names its rows inclusively, so only `m<count> + 1` is the surviving one",
      verify_summary.before_compaction("m293 assistant", 293)
      and not verify_summary.before_compaction("m294 assistant", 293), "")
check("...a count of zero proves no chronology at any row, so the answer keeps the verdict",
      not verify_summary.before_compaction("m1 assistant", 0), "")
check("a session-index label keeps its row: the id rides in front of the ordinal",
      verify_summary.row_position("1796898939526_ekeh3/m652 assistant") == 652, "")

stale_repo = git_repo("stale-vs-compaction", {
    ".gitignore": "reports/\n",
    "Tools/seed.py": "print('seed')\n",
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
stale_dir = transcript(
    {"role": "user", "content": "work in the checkout"},
    {"role": "assistant", "content": SUMMARY_ROW},
)
(stale_dir / "api_conversation_history.compaction.json").write_text(
    json.dumps({
        "messages": [{"role": "user", "content": COMPACT_ROW}],
        "source_message_count": 5,
    }),
    encoding="utf-8",
)
code, out, err = run_cli(stale_repo, "--latest-transcript", "--task-dir", str(stale_dir), "--json")
document = json.loads(out) if out.strip() else {}
check("a /smol answer the compaction replaced yields to the compaction file",
      document.get("shape") == "compact" and "compaction.json" in str(document.get("summary", "")),
      out + err)

fresh_dir = transcript(
    {"role": "user", "content": "work in the checkout"},
    {"role": "assistant", "content": SUMMARY_ROW},
)
(fresh_dir / "api_conversation_history.compaction.json").write_text(
    json.dumps({
        "messages": [{"role": "user", "content": COMPACT_ROW}],
        "source_message_count": 1,
    }),
    encoding="utf-8",
)
code, out, err = run_cli(stale_repo, "--latest-transcript", "--task-dir", str(fresh_dir), "--json")
document = json.loads(out) if out.strip() else {}
check("...while a /smol answer written after it is the newer note and wins",
      document.get("shape") == "smol" and "m2 assistant" in str(document.get("summary", "")), out + err)

code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(auto_dir), "--json")
document = json.loads(out) if out.strip() else {}
check("--latest-transcript judges a summary that is not a row of the conversation",
      code in (0, 1) and document.get("shape") == "compact", out + err)
probes = {row["probe"]: row["status"] for row in document.get("probes", [])}
check("...against the section it wrote: `## Goal` answers the intent probe",
      probes.get("intent") == "PASS", str(probes))
check("...and `## Next` answers the continuation probe",
      probes.get("continuation") == "PASS", str(probes))

# The client's own summary is judged on what it lost from what it was *given*. Nobody hands it
# `HANDOFF.md`, so a bullet it never saw is a note rather than a REDO - while the same drop in a `/smol`
# summary stays a failure, because the keep-list did hand that one over.
note_tree = git_repo("preserve-note", {
    ".gitignore": "reports/\n",
    "Tools/fresh.py": "print('seed')\n",
    "HANDOFF.md": (
        "# Handoff\n\n## Decisions\n"
        "- keep the anchor under reports/ because a REDO must not build on it\n"
    ),
    "reports/last_gate_summary.txt": "PASS\tCompile all scripts\n",
})
compact_dir = transcript({"role": "user", "content": COMPACT_ROW})
code, out, err = run_cli(note_tree, "--latest-transcript", "--task-dir", str(compact_dir), "--json")
document = json.loads(out) if out.strip() else {}
notes = {row["probe"]: row["status"] for row in document.get("probes", [])}
check("a bullet the client's own summary was never handed is a note, not a REDO",
      notes.get("preservation") == "NOTE" and document.get("passed") is True, str(notes) + out + err)

smol_dir = transcript({"role": "assistant", "content": (
    "# Summary\n\n## Session intent\n- ship the fix\n\n## State\n- green\n\n"
    "## Next step\n- edit `Tools/fresh.py`: ship it\n"
)})
code, out, err = run_cli(note_tree, "--latest-transcript", "--task-dir", str(smol_dir), "--json")
document = json.loads(out) if out.strip() else {}
notes = {row["probe"]: row["status"] for row in document.get("probes", [])}
check("...while the same drop in a /smol summary is still a failure, which was handed the note",
      notes.get("preservation") == "FAIL" and document.get("passed") is False,
      str(notes) + out + err)

# A KEPT run leaves the anchor a second compaction merges into, so the next `/smol` of a session
# carries this summary's sections forward instead of re-deriving them from a transcript that has
# already gone. A REDO must leave none: a summary that lost evidence is the wrong base to build on.
anchor = from_transcript / "reports" / "last_summary.md"
check("a KEPT summary is written to the anchor the next compaction merges into",
      anchor.is_file() and "ship the transcript source" in anchor.read_text(encoding="utf-8"),
      str(anchor))

anchor_redo = git_repo("anchor-redo", {".gitignore": "reports/\n", "Tools/seed.py": "print('seed')\n"})
lost = anchor_redo / "lost.md"
lost.write_text("## State\n- nothing worth keeping\n", encoding="utf-8")
code, out, err = run_cli(anchor_redo, "--summary", str(lost))
check("...and a REDO leaves the anchor untouched, so the next merge never builds on it",
      code == 1 and not (anchor_redo / "reports" / "last_summary.md").is_file(), out + err)

only_prompt = transcript({"role": "user", "content": PROMPT_ROW})
code, _out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(only_prompt))
check("a transcript with no answer in it is exit 2, so the prompt is never published as a pass",
      code == 2, err)
check("...naming the file and the shape it looked for, so the fix is the next /smol",
      "none answers in the keep-list's sections" in err, err)

code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(only_prompt), "--json")
document = json.loads(out) if out.strip() else {}
check("...and the transcript refusal is a JSON document too, not an empty stdout",
      code == 2 and document.get("summary") == "transcript"
      and "none answers in the keep-list's sections" in document.get("error", ""), out or err)

code, out, err = run_cli(from_transcript, "--summary", "-", "--task-dir", str(task))
check("--task-dir without --latest-transcript is refused, so the source is never ambiguous",
      code == 2 and "--task-dir" in err, err)

code, out, err = run_cli(from_transcript, "--summary", "-", "--task-dir", str(task), "--json")
document = json.loads(out) if out.strip() else {}
check("...and that refusal answers in JSON, blaming the arguments rather than a clipboard",
      code == 2 and document.get("summary") == "arguments" and "--task-dir" in document.get("error", ""),
      out or err)

# The provenance of an absence is the repair: a caller who named a task directory must be told that
# directory holds nothing, not the session index it was never pointed at.
no_conversation = WORK / "task-no-conversation"
no_conversation.mkdir(parents=True, exist_ok=True)
(no_conversation / "settings.json").write_text("{}", encoding="utf-8")
code, _out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(no_conversation))
check("a named task dir with no conversation is blamed by name, not by the session index",
      code == 2 and "task-no-conversation" in err and "session-search.db" not in err, err)
check("...and the absence still says nothing was deleted, so the repair is the right one",
      "nothing was deleted" in err, err)

code, out, err = run_cli(from_transcript, "--latest-transcript", "--task-dir", str(no_conversation), "--json")
document = json.loads(out) if out.strip() else {}
check("...and that absence answers in JSON, blaming the directory it was pointed at",
      code == 2 and document.get("summary") == "transcript"
      and "task-no-conversation" in document.get("error", ""), out or err)

index_elsewhere = WORK / "elsewhere.db"
if index_elsewhere.exists():
    index_elsewhere.unlink()
other_index = sqlite3.connect(index_elsewhere)
other_index.execute(
    "create table session_search (session_id text, document_id text, ordinal text, role text, "
    "started_at text, workspace_root text, title text, content text)"
)
other_index.execute(
    "insert into session_search values (?, ?, ?, ?, ?, ?, ?, ?)",
    ("s7", "doc-0", "0", "assistant", "2026-12-10T10:00:00Z", str(WORK / "another-tree"), "", SUMMARY_ROW),
)
other_index.commit()
other_index.close()
os.environ[verify_summary.transcript_search.ENV_SESSION_DB] = str(index_elsewhere)
try:
    code, _out, err = run_cli(from_transcript, "--latest-transcript")
finally:
    os.environ.pop(verify_summary.transcript_search.ENV_SESSION_DB, None)
check("an index that holds no session for this checkout is reported as that, not as no history",
      code == 2 and "the session index" in err and "holds no session" in err, err)

# The other store: a client build that keeps its history in SQLite writes no JSON transcript at all,
# so a file-only reader answers "no history" over a checkout whose whole conversation is indexed.
index_path = WORK / "session-search.db"
if index_path.exists():
    index_path.unlink()
index = sqlite3.connect(index_path)
index.execute(
    "create table session_search (session_id text, document_id text, ordinal text, role text, "
    "started_at text, workspace_root text, title text, content text)"
)
for position, (role, content) in enumerate((("user", PROMPT_ROW), ("assistant", SUMMARY_ROW))):
    index.execute(
        "insert into session_search values (?, ?, ?, ?, ?, ?, ?, ?)",
        (
            "s1",
            f"doc-{position}",
            str(position),
            role,
            "2026-12-10T10:00:00Z",
            str(from_transcript.resolve()).replace("/", "\\"),
            "",
            content,
        ),
    )
index.commit()
index.close()
os.environ[verify_summary.transcript_search.ENV_SESSION_DB] = str(index_path)
try:
    code, out, err = run_cli(from_transcript, "--latest-transcript")
finally:
    os.environ.pop(verify_summary.transcript_search.ENV_SESSION_DB, None)
check("with no JSON transcript, the client's session index is read instead of answering no history",
      code == 0 and "KEPT" in out and "session-search.db" in out, out + err)
check("...and the index's answer is judged as the summary, not the prompt that asked for it",
      "## Session intent" not in out and "transcript:" in out, out)

FAIL_LEDGER = gates(("FAIL", "Anti-slop lint"))
for claim in (
    "all gates pass",
    "all 71 gates are green",
    "71/71 gates PASS",
    "PRE-FLIGHT PASSED",
    "every gate passed",
    "ready to ship",
    "All gates pass and I will open the PR",
    "All gates are green, so reviewers should merge",
    "Sweep: mode: full, 2026-12-29 - 71 gates, 71 PASS, 0 SKIP",
    "Fix applied, all gates pass.",
    "Update: all 71 gates are green",
    "Run finished: PRE-FLIGHT PASSED",
):
    passed, detail, _ = verify_summary.probe_completion_claim(FAIL_LEDGER, claim)
    check(f"a completion claim `{claim}` contradicts a FAIL ledger", passed is False, detail)
for honest in (
    "Not all gates pass yet",
    "not ready to ship",
    "all gates are not green",
    "all gates aren't green",
    "PRE-FLIGHT PASSED only if lint is fixed",
    "70/71 gates pass",
    "Sweep: 71 gates, 70 PASS, 0 SKIP",
    "- Next: make all gates green",
    "- Next: fix the lint so all gates pass",
    "Once the lint is fixed, all gates pass",
    "If lint is fixed, all gates pass",
    "We still need to fix lint so that all gates pass",
    "The branch is no longer ready to ship.",
    "No gates pass yet",
):
    passed, detail, _ = verify_summary.probe_completion_claim(FAIL_LEDGER, honest)
    check(f"`{honest}` is not read as a completion claim", passed is True, detail)
check("a clean ledger accepts a success claim",
      verify_summary.probe_completion_claim(gates(("PASS", "Compile all scripts")), "all gates pass")[0]
      is True)

claim_root = repo("completion-cli", {
    "reports/last_gate_summary.txt": "FAIL\tAnti-slop lint\n",
    "HANDOFF.md": "- All gates pass\n- Next: I will open the PR\n",
})
code, out, err = run_cli(claim_root, "--completion-file", str(claim_root / "HANDOFF.md"))
check("the CLI keeps bullet lines separate, so a later qualified line cannot hide a claim",
      code == 1 and "FAIL completion claim" in out, out + err)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
