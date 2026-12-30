---
description: Land a green branch as a pull request with proof pasted, arm auto-merge and hand off.
---

# Ship

`main` is protected: work lands through a branch and a pull request, never a direct push.
The gates and the second-pass review come first; this command is the mechanical tail end
of a change that is already green. The proof standard is `.github/PULL_REQUEST_TEMPLATE.md`
— paste results, do not describe them.

## Steps

1. **Green, then commit.** `pwsh -File Tools/preflight.ps1 -Summary` must end
   `PRE-FLIGHT PASSED`. One logical change per commit; confirm every staged path with
   `git status --short` and delete scratch files before `git add .`.
2. **Promote a dead end, or drop it.** Read `## Dead ends` in `HANDOFF.md` before the PR opens. A trap
   that will recur becomes a deterministic check — a rule in `Tools/line_godot_slop.py` or
   `Tools/arch_lint.py`, a gate, a scenario in `Tools/playtest_scenario.txt` — and the prose
   describing it is deleted in the same commit. One that will not recur is dropped, because the
   note is gitignored and nothing carries it forward: a rule no mistake needs is a gate that only
   costs time. This is the one place a session's mistake becomes the next session's guardrail.
   Commit the promotion and re-run the sweep before the PR opens.
3. **Review the branch, not the tree.** `pwsh -File Tools/preflight.ps1 -ReviewOnly -Summary` runs the
   diff against `origin/main` on its own, which is what a commit that already passed the sweep needs;
   the full `-Review` adds the whole sweep back, and is for a tree that moved since. A one-way door
   needs a human sign-off in the description.
4. **Branch and push.** `git switch -c <type>/<short-name>` → `git push -u origin <type>/<short-name>`.
   If the work was committed on `main`, `git switch -c <branch>` carries the commits over.
5. **Open the PR** with the template filled in:
   `gh pr create --base main --head <branch> --title "<subject>" --body "<summary>"`.
   State the blast radius, the flag and its rollback, the confidence level, and the
   least-sure risk — the reviewer reads those four before the diff.
6. **Arm auto-merge and hand off — do not wait for CI.** `gh pr merge <n> --auto --merge
   --delete-branch` (`--auto`, not `--squash`): GitHub lands the PR when the required checks pass.
   End the task here, recording the PR as armed; never poll or wait for the checks. Check them only
   when the merge must be observed in this session (cutting a release, stacking a dependent PR):
   launch `pwsh -File Tools/bg_run.ps1 -Run 'Tools/wait_pr_checks.ps1 -Pr <n>'` (or
   `repo_bg_run {"mode":"run","command":"Tools/wait_pr_checks.ps1 -Pr <n>"}`) and type back the
   numbered poll it prints — a hand-typed `gh pr checks` loop exits 8 while a check is pending and
   stopped a turn on `#198`. A red gate is a root cause: fix it on the branch, never weaken the gate.
7. **Record what shipped** in `HANDOFF.md`: the PR number, that auto-merge is armed, and the flags
   the change left staged, so the next session does not re-derive them. The merge commit lands after
   the task ends; the next session runs `git switch main; git pull --ff-only` to pick it up.
