---
description: Land a green branch as a pull request with proof pasted, auto-merge armed, and stop without waiting on CI.
---

# Ship

`main` is protected: work lands through a branch and a pull request, never a direct push.
The gates and the second-pass review come first; this command is the mechanical tail end
of a change that is already green. The proof standard is `.github/PULL_REQUEST_TEMPLATE.md`
— paste results, do not describe them.

**Open the PR, arm auto-merge, and end the turn.** Cline runs one task at a time, and a task that
polls `gh pr checks` holds that slot for minutes; GitHub queues the merge for you, so an agent that
waits is paying for nothing. The detached wait in `Tools/wait_pr_checks.ps1` is for a session whose
whole job is to watch a pull request, never for the turn that opened it.

## Open the PR and stop

1. **Green, then commit.** `pwsh -File Tools/preflight.ps1 -Summary` must end
   `PRE-FLIGHT PASSED`. One logical change per commit; confirm every staged path with
   `git status --short` and delete scratch files before `git add .`.
2. **Review the branch, not the tree.** `pwsh -File Tools/preflight.ps1 -ReviewOnly -Summary` runs the
   diff against `origin/main` on its own, which is what a commit that already passed the sweep needs;
   the full `-Review` adds the whole sweep back, and is for a tree that moved since. A one-way door
   needs a human sign-off in the description.
3. **Promote a dead end, or drop it — before the PR opens.** Read `## Dead ends` in `HANDOFF.md`. A
   trap that will recur becomes a deterministic check — a rule in `Tools/line_godot_slop.py` or
   `Tools/arch_lint.py`, a gate, a scenario in `Tools/playtest_scenario.txt` — and the prose
   describing it is deleted in the same commit. One that will not recur is dropped, because the
   note is gitignored and nothing carries it forward: a rule no mistake needs is a gate that only
   costs time. This is the one place a session's mistake becomes the next session's guardrail, so
   it rides in this pull request.
4. **Branch and push.** `git switch -c <type>/<short-name>` → `git push -u origin <type>/<short-name>`.
   If the work was committed on `main`, `git switch -c <branch>` carries the commits over.
5. **Open the PR** with the template filled in:
   `gh pr create --base main --head <branch> --title "<subject>" --body "<summary>"`.
   State the blast radius, the flag and its rollback, the confidence level, and the
   least-sure risk — the reviewer reads those four before the diff.
6. **Arm auto-merge — never wait.** `gh pr merge <n> --auto --merge` (`--merge`, not `--squash`;
   no `--delete-branch` — the merge queue rejects it, and the repository deletes the branch on
   merge). The `main` ruleset requires `validate`, `Scripts and tests`, `Second-pass review` and the
   rest of the release checks, so GitHub queues the pull request the moment they go green. A
   hand-typed `gh pr checks` poll exits 8 while anything is pending, which pays the budget twice: a
   failed call per poll, and the same command five times in a row stops the turn (this happened on
   `#198`, six green checks later). `Tools/wait_pr_checks.ps1` refuses a blocking wait without
   `-AllowWait` and `Tools/bg_run.ps1` refuses to launch one.
7. **Record and report.** Write the PR number in `HANDOFF.md` — the merge commit once it lands, and
   the flags the change left staged, so the next session does not re-derive them — then end the turn
   with the PR URL and the one-call status read:
   `pwsh -File Tools/wait_pr_checks.ps1 -Pr <n> -Once` (0 green, 1 red, 2 cannot tell, 3 pending).

## Red, or a pull request that must be landed by hand

A red gate is a root cause: fix it on the branch, never weaken the gate. `-Once` reads the current
verdict in one call. A session whose whole job is to watch the checks launches the detached wait
with the flag that permits it —
`pwsh -File Tools/bg_run.ps1 -Run 'Tools/wait_pr_checks.ps1 -Pr <n> -AllowWait'` — and its
`PASSED:`/`FAILED:` line names the failing check with its link. When auto-merge cannot be armed,
`gh pr merge <n> --merge` merges by hand (same no-`--delete-branch` rule); either way resync with
`git switch main; git pull --ff-only`.
