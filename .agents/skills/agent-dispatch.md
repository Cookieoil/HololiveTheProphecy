# Skill — agent-dispatch

**Use when** a committed branch should get a second opinion from a local reviewer CLI that can
read the whole checkout, not only the diff — a trunk change, a `ONE-WAY DOOR` diff, or a request
to "dispatch codex to review". The CI half is `Tools/fresh_review.py`; this is the local,
agentic half.

## One-time setup

1. Install the Codex CLI: `npm install -g @openai/codex`
2. Export the OpenRouter key — it is read from the environment and never stored or printed:
   `$env:OPENROUTER_API_KEY = "sk-or-..."`
3. Append the provider block to the Codex user config (`%USERPROFILE%\.codex\config.toml`):
   `python Tools/agent_dispatch.py --init-config`

## Steps

1. **Commit first.** The tool diffs `origin/main...HEAD` (or `--staged` / `--diff <file>`), so
   uncommitted work is invisible to it.
2. **Run the repo's deterministic reviewer first** (`pwsh -File Tools/preflight.ps1 -ReviewOnly`)
   and pass its report, so the CLI agent starts from the mechanical findings instead of
   re-finding them:
   `python Tools/agent_dispatch.py --spec PLAN.md --review review.md --visible`
   `--visible` opens a Windows Terminal tab tailing the live log; the run is supervised either way.
3. **Run it through the background runner** when the shell call must return in seconds:
   `pwsh -File Tools/bg_run.ps1 -Run 'python Tools/agent_dispatch.py --base origin/main'`
4. **Read the verdict**: `reports/dispatch/` holds the run's `review.md` (rendered section),
   `result.json` (`status`, `findings`, `blocking`, `exit_code`) and `run.log` (raw stream).
5. **React to the exit code**: `0` advisory or no finding; `1` at least one `high` finding — fix
   it or show it false on the branch; `2` the dispatch failed — read the status printed first:

| status | what it means | what to do |
| --- | --- | --- |
| `missing_input` | a supplied `--spec`, `--review` or `--diff` path is unreadable | fix the path; an option left out is still optional |
| `diff_failed` | `git diff` exited non-zero (bad `--base`, not a repository) | run the diff by hand and fix the ref |
| `missing_cli` | codex is not on PATH | run the install step, or fall back to `Tools/fresh_review.py` |
| `config_missing` | the provider block is absent from the Codex config | `python Tools/agent_dispatch.py --init-config` |
| `invalid_command` | the `--cmd` template could not be parsed (an unclosed quote) | fix the template's quoting |
| `missing_api_key` | neither key variable is set | export `OPENROUTER_API_KEY` for this shell |
| `auth_required` | the CLI reported a 401 or a login prompt | re-run `--init-config`, check the key |
| `permission_denied` | the CLI asked for approval; read-only sandbox was bypassed | stop and report it, do not retry blindly |
| `rate_limited` | quota or 429 from OpenRouter | one retry later, then fall back to `Tools/fresh_review.py` |
| `idle_timeout` / `wall_timeout` | the child produced nothing, or ran past `--timeout` | read `run.log`, narrow the diff or raise `--timeout` |
| `invalid_output` | the answer was outside the JSON contract | read `run.log`, re-run once |
| `crash` | the CLI exited non-zero | read `run.log`; the exit code is printed beside the status |

6. **Never re-run a failed dispatch in a loop.** Only `rate_limited` earns one retry; every other
   status needs the named fix first, and `missing_cli` / `config_missing` / `missing_api_key` fall
   back to the CI reviewer for this branch.

## The contract

- `Tools/agent_dispatch.py` owns nothing but supervision: the prompt, the JSON schema, the
  grounding rules and the markdown rendering come from `Tools/fresh_review.py`, so the two
  reviewers cannot drift apart.
- The Codex adapter runs read-only (`--sandbox read-only --ephemeral`) with `openai/gpt-6.2-sol`
  over OpenRouter and answers through `--output-schema` and `--output-last-message`;
  `--agent custom --cmd` is the escape hatch for another CLI.
- Watchdogs: `--timeout` (wall, default 180 s) and `--idle-timeout` (default 60 s). An interactive
  prompt, an auth error or a quota error aborts immediately instead of waiting for the budget, and
  the whole child process tree is killed.
- The API key is read from the environment and never lands in the log, report or result file.
