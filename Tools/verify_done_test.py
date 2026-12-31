#!/usr/bin/env python3
"""Regression suite for Tools/verify_done.ps1 - the deterministic stop gate.

    python Tools/verify_done_test.py

Why this exists: the tool's whole value is that it refuses to call a stale sweep a
proof, and a check that passes when it should not is worse than no check at all - it
manufactures the confidence the tool was added to remove. So each case runs the script
the way a hook does - `pwsh -File` inside a scratch git repository, reading stdout and
the exit code - against the five ways a verdict can be wrong: a ledger with a FAIL, a
file edited after the sweep, a file deleted after it, a commit that landed after it,
and a subset sweep passed off as a full one. The ignored paths get the mirror-image
cases, because a gate that fires on `reports/` or a hand-written `HANDOFF.md` would be
turned off within a day.

Timestamps are set explicitly rather than slept for: the freshness rule has a two-second
grace for filesystem granularity, so a test that relies on "now" would pass for the wrong
reason on a slow machine. Where `pwsh` is genuinely absent the suite says so and exits 0.

One case pins the sibling tool's side of the contract instead: `preflight.ps1 -ReviewOnly`
must not rewrite the ledger this tool reads, because a one-gate ledger would turn a review
into the proof of a tree.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("verify_done.ps1")
PREFLIGHT = SCRIPT.with_name("preflight.ps1")

def full_header(root: Path) -> str:
    """A full-sweep header naming the commit it ran on, the way `preflight.ps1` writes one.

    The commit has to be a real object in this repository: the gate refuses a ledger whose HEAD it
    cannot diff against the tree, because an unresolvable one is the same hole as a stale one -
    nothing then proves what landed between the sweep and now. A placeholder SHA would test a
    ledger no sweep ever writes, and every case below would fail for the wrong reason.
    """
    head = git(root, "rev-parse", "--short", "HEAD").stdout.strip()
    return ("# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD " + head
            + "\n# result<TAB>gate<TAB>first line of failure output\n")

# The four names -Strict insists on. A full sweep always records them.
REQUIRED = [
    "PASS\tValidate game data\t\n",
    "PASS\tCompile all scripts\t\n",
    "PASS\tUnit tests (gdUnit4)\t\n",
    "PASS\tAnti-slop lint\t\n",
]

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


def git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True,
        text=True,
        check=False,
    )


def repo(name: str) -> Path:
    """A scratch git repository with one commit and nothing staged."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    git(root, "init", "-q")
    git(
        root,
        "-c",
        "user.name=verify done test",
        "-c",
        "user.email=test@example.com",
        "commit",
        "--allow-empty",
        "-q",
        "-m",
        "scratch",
    )
    return root


def write_ledger(root: Path, body: str) -> float:
    """Write the ledger and return its mtime, which every other file is dated against."""
    reports = root / "reports"
    reports.mkdir(parents=True, exist_ok=True)
    ledger = reports / "last_gate_summary.txt"
    ledger.write_text(body, encoding="utf-8")
    return ledger.stat().st_mtime


def install_completion_checker(root: Path) -> list[Path]:
    """Copy the completion-claim checker into a scratch repository's Tools/."""
    target = root / "Tools"
    target.mkdir(parents=True, exist_ok=True)
    copied: list[Path] = []
    for name in ("verify_summary.py", "session_health.py", "transcript_search.py"):
        destination = target / name
        shutil.copy2(SCRIPT.with_name(name), destination)
        copied.append(destination)
    return copied


def dated(path: Path, when: float) -> None:
    os.utime(path, (when, when))


def run(root: Path, arguments: tuple[str, ...] = (), ceiling: str = "") -> tuple[int, str]:
    environment = dict(os.environ)
    if ceiling:
        environment["GIT_CEILING_DIRECTORIES"] = ceiling
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
        cwd=str(root),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        env=environment,
    )
    text = (completed.stdout + completed.stderr).replace("\r\n", "\n")
    return completed.returncode, text


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so the stop gate cannot be run here.")
    raise SystemExit(0)


def run_preflight(root: Path, arguments: tuple[str, ...]) -> tuple[int, str]:
    """Run Tools/preflight.ps1 in a scratch repository, the way a caller would."""
    try:
        completed = subprocess.run(
            [PWSH, "-NoProfile", "-NonInteractive", "-File", str(PREFLIGHT), *arguments],
            cwd=str(root),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
            timeout=180,
        )
    except subprocess.TimeoutExpired:
        return 124, "<timed out after 180s>"
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")

WORK = Path(tempfile.mkdtemp(prefix="verify-done-test-"))


# ------------------------------------------------------------- no ledger at all
missing = repo("no-ledger")
code, out = run(missing)
check("with no ledger it refuses to imply a pass", "no gate sweep recorded" in out, out)
check("...and exits 2, because unverified is not the same as unproven",
      code == 2, str(code))

# ------------------------------------------------------- a green, fresh tree
clean = repo("clean")
clean_mtime = write_ledger(clean, full_header(clean) + "".join(REQUIRED))
(clean / "Core").mkdir()
(clean / "Core" / "Turn.gd").write_text("# committed already\n", encoding="utf-8")
dated(clean / "Core" / "Turn.gd", clean_mtime - 60)
git(clean, "add", "Core/Turn.gd")
git(clean, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "src")
code, out = run(clean)
check("a green sweep over an unchanged tree verifies", code == 0, str(code))
check("...naming the sweep it judged and the counts", "VERIFIED:" in out and "4/4 gates PASS" in out, out)
code, out = run(clean, ("-Strict",))
check("-Strict accepts a full sweep that names every load-bearing gate", code == 0, str(code))

# --------------------------------------------- the mirror image: a FAIL line
broken = repo("broken")
write_ledger(broken, full_header(broken) + "".join(REQUIRED) + "FAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned pattern\n")
code, out = run(broken)
check("a recorded failure is never reported as verified", code == 1, str(code))
check("...and the failing gate is named with its first line",
      "FAIL Anti-slop lint - Scenes/HUD/Thing.gd:12: banned pattern" in out, out)

# --------------------------------- a source file edited after the sweep ran
edited = repo("edited")
edited_mtime = write_ledger(edited, full_header(edited) + "".join(REQUIRED))
(edited / "Core").mkdir()
(edited / "Core" / "Turn.gd").write_text("# v1\n", encoding="utf-8")
git(edited, "add", "Core/Turn.gd")
git(edited, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "src")
# Now the sweep is the newest thing, and then the source moves past it. The content has
# to change as well as the timestamp: git compares content, so a bare touch is invisible
# to the diff the tool reads, and the test would pass for the wrong reason.
dated(edited / "reports" / "last_gate_summary.txt", edited_mtime - 60)
(edited / "Core" / "Turn.gd").write_text("# v2, edited after the sweep\n", encoding="utf-8")
dated(edited / "Core" / "Turn.gd", edited_mtime - 30)
code, out = run(edited)
check("a source edited after the sweep invalidates the verdict", code == 1, str(code))
check("...and the changed path is named rather than summarised",
      "changed after the sweep: Core/Turn.gd" in out, out)
check("...with the command that re-verifies it", "Tools/preflight.ps1" in out, out)

# ------------------------------------------- a source deleted after the sweep
deleted = repo("deleted")
deleted_mtime = write_ledger(deleted, full_header(deleted) + "".join(REQUIRED))
(deleted / "Core").mkdir()
(doomed := deleted / "Core" / "Gone.gd").write_text("# doomed\n", encoding="utf-8")
git(deleted, "add", "Core/Gone.gd")
git(deleted, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "src")
dated(deleted / "reports" / "last_gate_summary.txt", deleted_mtime - 60)
dated(doomed, deleted_mtime - 60)
doomed.unlink()
code, out = run(deleted)
check("a deletion has no timestamp, so it invalidates at once", code == 1, str(code))
check("...and says it was deleted rather than edited",
      "Core/Gone.gd (deleted since the sweep)" in out, out)

# A deletion the sweep recorded in the ledger header is not a later edit.
recorded = repo("deleted-recorded")
(recorded / "Core").mkdir()
(recorded / "Core" / "Gone.gd").write_text("# doomed\n", encoding="utf-8")
git(recorded, "add", "Core/Gone.gd")
git(recorded, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "src")
(recorded / "Core" / "Gone.gd").unlink()
write_ledger(recorded, full_header(recorded) + "# deleted: Core/Gone.gd\n" + "".join(REQUIRED))
git(recorded, "add", "-A")
code, out = run(recorded, ("-Staged",))
check("a deletion the sweep recorded in the ledger rides a staged commit", code == 0, out)

# The header names one path, not a blanket amnesty: a second deletion after the sweep still fails.
(recorded / "Core" / "Late.gd").write_text("# late\n", encoding="utf-8")
git(recorded, "add", "Core/Late.gd")
git(recorded, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "late")
(recorded / "Core" / "Late.gd").unlink()
git(recorded, "add", "-A")
code, out = run(recorded, ("-Staged",))
check("...while a deletion the ledger never recorded still fails the stop gate",
      code == 1 and "Core/Late.gd (deleted since the sweep)" in out, out)

# ------------------------------------ state the sweep wrote is not a source change
noise = repo("noise")
noise_mtime = write_ledger(noise, full_header(noise) + "".join(REQUIRED))
(noise / "Docs").mkdir()
(noise / "Docs" / "CODEBASE_MAP.md").write_text("# generated\n", encoding="utf-8")
(noise / "HANDOFF.md").write_text("# Handoff\n", encoding="utf-8")
for checker in install_completion_checker(noise):
    dated(checker, noise_mtime - 60)
dated(noise / "Docs" / "CODEBASE_MAP.md", noise_mtime + 60)
dated(noise / "HANDOFF.md", noise_mtime + 60)
(noise / "Tools" / "__pycache__").mkdir()
(noise / "Tools" / "__pycache__" / "session_health.cpython-314.pyc").write_bytes(b"\x00")
dated(noise / "Tools" / "__pycache__" / "session_health.cpython-314.pyc", noise_mtime + 60)
code, out = run(noise)
check("generated Docs/ and a session HANDOFF.md cannot fail the gate", code == 0, str(code))
check("...because a gate that fires on its own output gets switched off",
      "changed after the sweep" not in out, out)
check("a nested Tools/__pycache__ bytecode file written after the sweep cannot fail the gate",
      code == 0 and "changed after the sweep" not in out, out)

missing = repo("missing-checker")
missing_mtime = write_ledger(missing, full_header(missing) + "".join(REQUIRED))
(missing / "HANDOFF.md").write_text("# Handoff\n", encoding="utf-8")
dated(missing / "HANDOFF.md", missing_mtime - 60)
code, out = run(missing)
check("a missing completion checker fails the stop gate when a claim file exists",
      code == 1 and "completion claim could not be checked" in out, out)

snapshot = repo("snapshot-only")
snapshot_mtime = write_ledger(snapshot, full_header(snapshot) + "".join(REQUIRED) + "FAIL\tAnti-slop lint\t\n")
(snapshot / "reports").mkdir(exist_ok=True)
snapshot_claim = snapshot / "reports" / "session_snapshot.md"
snapshot_claim.write_text("all gates pass\n", encoding="utf-8")
for checker in install_completion_checker(snapshot):
    dated(checker, snapshot_mtime - 60)
dated(snapshot_claim, snapshot_mtime - 60)
code, out = run(snapshot)
check("a snapshot-only completion claim is reported by its own name",
      code == 1
      and "completion claim in reports/session_snapshot.md contradicts the gate ledger" in out
      and "HANDOFF.md" not in out,
      out)

# ------------------------------ a pending verification-gated task is not a verified tree
# `Tools/task_progress.py` marks a task done only when its own Check exits 0, so a summary claiming
# completion over a pending task is the false-completion failure RT-13 names. The stop gate is the
# last moment to notice, and the file lives under `reports/`, so it cannot fail freshness as well.
progress = repo("task-progress")
progress_mtime = write_ledger(progress, full_header(progress) + "".join(REQUIRED))
task_file = progress / "reports" / "task_progress.json"
task_file.write_text(
    '{"items": ['
    '{"id": 1, "description": "wire the intent probe",'
    ' "check": "python Tools/verify_summary_test.py", "passes": false},'
    '{"id": 2, "description": "pin RT-20",'
    ' "check": "python Tools/redteam_guardrails_test.py", "passes": true}'
    ']}',
    encoding="utf-8",
)
dated(task_file, progress_mtime - 60)
code, out = run(progress)
check("a pending verification-gated task refuses the completion claim", code == 1, str(code))
check("...naming the task and the Check that closes it",
      "task not met: wire the intent probe (Check: python Tools/verify_summary_test.py)" in out, out)
check("...while a task already proven does not appear", "pin RT-20" not in out, out)
# The mirror: once every check has passed the same file is no obstacle, so the gate cannot be
# turned off by leaving an old all-green list behind.
task_file.write_text(
    '{"items": ['
    '{"id": 1, "description": "wire the intent probe",'
    ' "check": "python Tools/verify_summary_test.py", "passes": true}'
    ']}',
    encoding="utf-8",
)
dated(task_file, progress_mtime - 60)
code, out = run(progress)
check("...and a task list whose checks all passed still verifies",
      code == 0 and "VERIFIED:" in out, out)

# ------------------------------------------------ a subset sweep is not a proof
subset = repo("subset")
write_ledger(subset, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: fast (subset) - HEAD abc1234\n"
             "# header\nPASS\tCompile all scripts\t\nPASS\tAnti-slop lint\t\n")
code, out = run(subset)
check("a subset sweep still passes a plain run, which is what the inner loop wants",
      code == 0, str(code))
code, out = run(subset, ("-Strict",))
check("...but -Strict refuses it", code == 1, str(code))
check("...naming what was skipped", "subset" in out, out)

partial = repo("partial")
write_ledger(partial, full_header(partial) + "PASS\tCompile all scripts\t\nPASS\tAnti-slop lint\t\n")
code, out = run(partial, ("-Strict",))
check("-Strict refuses a full sweep that never names the data gate",
      code == 1 and '"Validate game data"' in out, out)

# A scoped sweep only proves the domains its scope line names.
scoped = repo("scoped")
scoped_head = git(scoped, "rev-parse", "--short", "HEAD").stdout.strip()
(scoped / ".github" / "workflows").mkdir(parents=True)
(scoped / ".github" / "workflows" / "w.yml").write_text("# w\n", encoding="utf-8")
write_ledger(scoped, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD " + scoped_head + "\n"
             "# scope: ci\n# scope-vs: origin/main - the domains above are what this sweep judged\n"
             + "".join(REQUIRED))
code, out = run(scoped, ("-Strict",))
check("a scoped sweep satisfies -Strict while the branch sits inside its scope", code == 0, out)
(scoped / "Tools").mkdir()
(scoped / "Tools" / "t.py").write_text("# t\n", encoding="utf-8")
git(scoped, "add", "Tools/t.py")
code, out = run(scoped, ("-Staged",))
check("...but a staged path in a domain the sweep skipped fails the stop gate",
      code == 1 and "tools domain" in out, out)
write_ledger(scoped, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD " + scoped_head + "\n"
             "# scope: tools\n# scope-vs: origin/main - the domains above are what this sweep judged\n"
             + "".join(REQUIRED))
code, out = run(scoped, ("-Staged",))
check("...and the same commit rides a sweep that judged that domain", code == 0, out)

# A malformed scope line is refused: absent, and `none` (every harness domain skipped).
(scoped / "Core").mkdir()
(scoped / "Core" / "g.gd").write_text("# g\n", encoding="utf-8")
git(scoped, "add", "Core/g.gd")
write_ledger(scoped, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD " + scoped_head + "\n"
             + "".join(REQUIRED))
code, out = run(scoped, ("-Strict",))
check("a scoped ledger with no # scope: line is refused, not read as whole-tree",
      code == 1 and "no # scope:" in out, out)
write_ledger(scoped, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD " + scoped_head + "\n"
             "# scope: none\n" + "".join(REQUIRED))
code, out = run(scoped, ("-Staged",))
check("...scope: none refuses the staged Tools/ edit it never judged",
      code == 1 and "tools domain" in out, out)
git(scoped, "rm", "--cached", "-q", "Tools/t.py")
code, out = run(scoped, ("-Staged",))
check("...while a game-only commit rides a sweep that judged no harness domain", code == 0, out)
write_ledger(scoped, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: fast (subset) - HEAD abc1234\n"
             "# scope: tools\n" + "".join(REQUIRED))
code, out = run(scoped, ("-Strict",))
check("a # scope: line does not rescue a -Fast ledger", code == 1 and "subset" in out, out)

# The scope loop ignores what the freshness loop ignores, or `supabase/.temp/` reads as `server`.
ignored = repo("scoped-ignored")
(ignored / "supabase" / ".temp").mkdir(parents=True)
(ignored / "supabase" / ".temp" / "x.txt").write_text("scratch\n", encoding="utf-8")
ignored_header = ("# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD "
                  + git(ignored, "rev-parse", "--short", "HEAD").stdout.strip() + "\n# scope: none\n")
write_ledger(ignored, ignored_header + "".join(REQUIRED))
code, out = run(ignored, ("-Strict",))
check("a path the freshness loop ignores is not a domain the scope loop demands", code == 0, out)
(ignored / "Server").mkdir()
(ignored / "Server" / "x.ts").write_text("// s\n", encoding="utf-8")
git(ignored, "add", "Server/x.ts")
write_ledger(ignored, ignored_header + "".join(REQUIRED))
code, out = run(ignored, ("-Staged",))
check("...while a staged server path still fails the same sweep",
      code == 1 and "server domain" in out, out)

# A sweep of A must not certify B: the commit rewrote this path, so its mtime beats the ledger.
landed = repo("full-moved")
landed_mtime = write_ledger(landed, full_header(landed) + "".join(REQUIRED))
(landed / "Data").mkdir()
(landed / "Data" / "features.json").write_text('{"battle_hud_intro": false}\n', encoding="utf-8")
git(landed, "add", "Data/features.json")
git(landed, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "payload")
dated(landed / "Data" / "features.json", landed_mtime + 60)
code, out = run(landed, ("-Strict",))
check("a full sweep of A does not certify a later commit B", code == 1, str(code))
check("...and it names the path the commit wrote, not just the ledger's sha",
      "changed after the sweep: Data/features.json" in out, out)

# The mirror: a commit recording what the sweep already read keeps an older mtime, so it rides.
rode = repo("full-moved-dirty")
rode_mtime = write_ledger(rode, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD "
                          + git(rode, "rev-parse", "--short", "HEAD").stdout.strip()
                          + " + uncommitted changes\n" + "".join(REQUIRED))
(rode / "Core").mkdir()
(rode / "Core" / "Turn.gd").write_text("# judged while the tree was dirty\n", encoding="utf-8")
dated(rode / "Core" / "Turn.gd", rode_mtime - 60)
git(rode, "add", "Core/Turn.gd")
git(rode, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "record what was swept")
code, out = run(rode, ("-Strict",))
check("a commit recording bytes the sweep already read still verifies", code == 0, out)

# An amend or a rebase can strand the ledger commit; an empty diff must not read as nothing-landed.
strayed = repo("full-unreachable")
write_ledger(strayed, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD deadbeef\n"
              + "".join(REQUIRED))
code, out = run(strayed, ("-Strict",))
check("a full ledger whose HEAD git cannot diff is refused, not read as nothing-landed",
      code == 1 and "cannot diff against this tree" in out, out)

# A commit leaves no mtime, so the commits since the ledger's HEAD are judged by scope too.
moved = repo("scoped-moved")
moved_head = git(moved, "rev-parse", "--short", "HEAD").stdout.strip()
write_ledger(moved, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD "
             + moved_head + "\n# scope: none\n" + "".join(REQUIRED))
(moved / "Tools").mkdir()
(moved / "Tools" / "late.py").write_text("# late\n", encoding="utf-8")
git(moved, "add", "Tools/late.py")
git(moved, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "late")
code, out = run(moved, ("-Strict",))
check("a commit after the sweep is judged, not hidden by a clean working tree",
      code == 1 and "Tools/late.py" in out and "committed after the sweep" in out, out)
moved_game = repo("scoped-moved-game")
write_ledger(moved_game, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD "
             + git(moved_game, "rev-parse", "--short", "HEAD").stdout.strip()
             + "\n# scope: none\n" + "".join(REQUIRED))
(moved_game / "Core").mkdir()
(moved_game / "Core" / "g.gd").write_text("# g\n", encoding="utf-8")
git(moved_game, "add", "Core/g.gd")
git(moved_game, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "game")
code, out = run(moved_game, ("-Strict",))
check("...while a game-only commit after the sweep rides it", code == 0, out)

# A rebase or gc can strand the ledger's HEAD: an empty diff must not read as "nothing landed".
unreachable = repo("scoped-unreachable")
write_ledger(unreachable, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD deadbeef\n"
             "# scope: none\n" + "".join(REQUIRED))
code, out = run(unreachable, ("-Strict",))
check("a scoped ledger whose HEAD git cannot diff is refused, not read as nothing-landed",
      code == 1 and "cannot diff against this tree" in out, out)

# One path can be committed after the sweep and then edited again: the scope loop must name it once.
twice = repo("scoped-twice")
twice_head = git(twice, "rev-parse", "--short", "HEAD").stdout.strip()
write_ledger(twice, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD "
             + twice_head + "\n# scope: none\n" + "".join(REQUIRED))
(twice / "Tools").mkdir()
(twice / "Tools" / "late.py").write_text("# late\n", encoding="utf-8")
git(twice, "add", "Tools/late.py")
git(twice, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "late")
(twice / "Tools" / "late.py").write_text("# late again\n", encoding="utf-8")
code, out = run(twice, ("-Strict",))
scope_hits = [line for line in out.splitlines() if "was committed after the sweep and is in" in line]
check("a path committed after the sweep and dirty again is reported once, not twice",
      code == 1 and len(scope_hits) == 1 and "Tools/late.py" in scope_hits[0], out)

# The proof block is pasted into a one-screen PR body: a scoped sweep's 48 skips must not fill it.
proof = repo("scoped-proof")
proof_head = git(proof, "rev-parse", "--short", "HEAD").stdout.strip()
write_ledger(proof, "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: scoped - HEAD " + proof_head + "\n"
             "# scope: none\n" + "".join(REQUIRED)
             + "SKIP\tAnti-slop lint rules\tTools/ unchanged on this branch diff (-Scoped)\n"
             + "SKIP\tBounded search\tTools/ unchanged on this branch diff (-Scoped)\n"
             + "SKIP\tEdge gateway tests\tServer/ unchanged on this branch diff (-Scoped)\n"
             + "SKIP\tWorkflow lint\tactionlint not found\n")
code, out = run(proof, ("-Proof",))
check("the proof block groups a scoped sweep's skips by reason",
      code == 0 and "- SKIP (2 gates): Tools/ unchanged" in out and "- SKIP (1 gate): Server/" in out, out)
check("...and still names a missing-tool skip on its own line",
      "- SKIP: Workflow lint - actionlint not found" in out, out)

# ----------------------------------- -Staged judges the index, not the whole tree
staged = repo("staged")
staged_mtime = write_ledger(staged, full_header(staged) + "".join(REQUIRED))
(staged / "Core").mkdir()
(staged / "Core" / "A.gd").write_text("# a\n", encoding="utf-8")
(staged / "Core" / "B.gd").write_text("# b\n", encoding="utf-8")
git(staged, "add", "Core")
git(staged, "-c", "user.name=t", "-c", "user.email=t@e", "commit", "-q", "-m", "src")
dated(staged / "reports" / "last_gate_summary.txt", staged_mtime - 120)
dated(staged / "Core" / "A.gd", staged_mtime - 60)
dated(staged / "Core" / "B.gd", staged_mtime - 60)
# B is edited but left out of the index: a scratch edit must not block the commit.
(staged / "Core" / "B.gd").write_text("# b, still being written\n", encoding="utf-8")
dated(staged / "Core" / "B.gd", staged_mtime + 60)
code, out = run(staged, ("-Staged",))
check("an unstaged edit does not block a commit it is not part of", code == 0, str(code))
code, out = run(staged)
check("...while a whole-tree check does see it", code == 1, str(code))
# A is edited and staged: now the commit carries bytes the sweep never read.
(staged / "Core" / "A.gd").write_text("# a, changed after the sweep\n", encoding="utf-8")
dated(staged / "Core" / "A.gd", staged_mtime + 60)
git(staged, "add", "Core/A.gd")
code, out = run(staged, ("-Staged",))
check("a staged edit the sweep never read fails the stop gate",
      code == 1 and "Core/A.gd" in out, out)

# --------------------------------------------------------- the proof block
code, out = run(clean, ("-Proof",))
check("the proof block is paste-ready for the PR template",
      "## Proof (Tools/verify_done.ps1)" in out and "gates, 4 PASS, 0 SKIP" in out, out)
check("...and exits 0, because printing proof is not a check", code == 0, str(code))

# ------------------------------------------------- the session's recorded goal rides along
# Goal drift is the failure a green sweep cannot see, so the recorded intent is printed beside the
# verdict. The two directions matter: a recorded goal must appear, and no goal must stay silent
# rather than print an empty label a reader would take for a missing intent statement.
code, out = run(clean)
check("a clean tree with no recorded intent says nothing about one",
      "intent" not in out, out)
(clean / "reports" / "session_intent.txt").write_text("ship the suffix rename\n", encoding="utf-8")
code, out = run(clean)
check("a recorded intent is printed beside the verdict",
      code == 0 and "VERIFIED:" in out and "intent on record: ship the suffix rename" in out, out)
code, out = run(clean, ("-Proof",))
check("...and the proof block carries it, so the PR reviewer reads the goal too",
      "- Intent: ship the suffix rename" in out, out)
(broken / "reports" / "session_intent.txt").write_text("ship the suffix rename\n", encoding="utf-8")
code, out = run(broken)
check("...while a red sweep still fails and names the goal it is judging",
      code == 1 and "intent on record:" in out, out)

# ------------------------------- -ReviewOnly must not touch the ledger it did not write
# The review is the sub-second half of the sweep, added so a green branch is not swept a second time.
# Its contract is an absence: a one-gate ledger would replace the full one, and the next run of this
# same tool would then read a review as the proof of a tree. `-Godot` points at pwsh because the
# review's arguments are Godot's, so the gate fails here - the interesting half, since the failing
# path has to be as ledger-free as the passing one. The assertion is the ledger's bytes rather than
# the stub's opinion of them.
reviewed = repo("review-only")
review_ledger = reviewed / "reports" / "last_gate_summary.txt"
write_ledger(reviewed, full_header(reviewed) + "".join(REQUIRED))
before = review_ledger.read_bytes()
code, out = run_preflight(reviewed, ("-ReviewOnly", "-Summary", "-Godot", PWSH))
check("-ReviewOnly reports the review it ran", "Second-pass review" in out, out)
check("...and leaves the sweep ledger byte-for-byte intact",
      review_ledger.read_bytes() == before, out)
check("...so no one-gate line reaches the gate history",
      not (reviewed / "reports" / "gate_history.jsonl").exists(), out)

# ------------------------------------------------------- outside a repository
outside = WORK / "outside"
outside.mkdir()
code, out = run(outside, ceiling=str(WORK))
check("outside a repository it refuses instead of reporting a pass",
      code == 2 and "not inside a git repository" in out, out)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
