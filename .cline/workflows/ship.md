---
description: Land a green branch as a pull request with proof pasted, then merge and resync.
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
2. **Review the branch, not the tree.** `pwsh -File Tools/preflight.ps1 -Review -Summary`
   diffs the branch against `origin/main`, so the commit has to exist first. A one-way
   door needs a human sign-off in the description.
3. **Branch and push.** `git switch -c <type>/<short-name>` → `git push -u origin <type>/<short-name>`.
   If the work was committed on `main`, `git switch -c <branch>` carries the commits over.
4. **Open the PR** with the template filled in:
   `gh pr create --base main --head <branch> --title "<subject>" --body "<summary>"`.
   State the blast radius, the flag and its rollback, the confidence level, and the
   least-sure risk — the reviewer reads those four before the diff.
5. **Wait for the checks.** `gh pr checks <n>` until `validate` and `Scripts and tests`
   are green. A red gate is a root cause: fix it on the branch, never weaken the gate.
6. **Merge and resync.** `gh pr merge <n> --merge --delete-branch` (`--merge`, not
   `--squash`), then `git switch main; git pull --ff-only`.
7. **Record what shipped** in `HANDOFF.md`: the PR number, the merge commit and the flags
   the change left staged, so the next session does not re-derive them.
