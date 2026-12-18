# Runbook — the gate list

The exact command behind every gate `.clinerules` names, plus what a red one means. Run from the
repo root: these are the same commands CI runs, so a local pass is the runner's pass modulo the
tool being installed. `pwsh -File Tools/preflight.ps1` runs all of them in this order; `-Scoped`
reports a domain this branch never touched as SKIP and records which domains it judged, and
`Tools/verify_done.ps1` refuses a commit whose path sits in a domain that scope left out. Reach
for a single command only when you are diagnosing that one gate.

**Never commit past a red gate.** Fix the root cause; do not weaken the gate, add an ignore entry
or narrow the scope. A gate that is wrong is fixed in the gate, with a case in its own
`Tools/<module>_test.py` pinned to the failure that exposed it.

## The fourteen

1. **Data** — `godot --headless --path . "res://Tools/validator.tscn" -- --strict`
   Schema, cross-references and warnings. Warnings are errors: `Data/json/` is the source of truth,
   so a warning there is a lie the runtime will read (`.agents/adr/0002-json-is-the-source-of-truth.md`).
2. **Compile** — `godot --headless --path . --script res://Tools/check_scripts.gd`
   Every `.gd` file typechecked. The only thing that can prove static typing; warnings-as-errors in
   `project.godot` means an unsafe access is a compile failure, so a `@warning_ignore` is never the fix.
3. **Symbol index** — `godot --headless --path . --script res://Tools/check_navigation.gd`
   `Docs/` still describes this tree. Generated, never hand-edited: regenerate with
   `godot --headless --path . --script res://Tools/gen_code_index.gd` (or `preflight.ps1 -FixIndex`).
4. **Unit tests** — `godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://GDTest -c --ignoreHeadlessMode`
   Every `GDTest/` suite. A UI change also needs a case driving real input through
   `Tools/UiInteractionDriver.gd` (`.agents/standards/testing.md`).
5. **Anti-slop lint** — `python Tools/line_godot_slop.py --strict`
   Comment shapes, member `##` docs (8-line cap), the file-header ratchet, size/branch ratchets,
   zero narrated comments per file (a numbered step, a change log, a code-shaped line, a label that
   restates the code below it), the 4-line `#` block ratchet, and the byte caps on `AGENTS.md` and
   `.clinerules`. `--diff` is the loop form of the same rule: it judges what a change *adds* against
   `HEAD`, which a file's ratchet slack cannot absorb, and `quick_check.ps1 -Changed` and the
   pre-commit hook run it. Then `python Tools/arch_lint.py` for the layer
   direction (`Core/` points only downward), held at zero findings. Then `python Tools/pwsh_lint.py`
   for the host: no `.ps1` may read `$env:OS` to decide its platform (a harness can export `OS=Linux`
   on a Windows machine), so `$IsWindows` is the answer and the assignment form stays legal.
6. **Python lint** — `ruff check Tools/ --config Tools/ruff.toml`
   Defect rules only, held at zero. `Tools/ruff.toml` says why the style rules are out; fix a new
   finding at the source rather than adding it to an ignore list.
7. **Python tooling tests** — `python Tools/line_godot_slop_test.py` plus every other
   `Tools/<module>_test.py` suite, then `python Tools/audit_entropy.py` for the drift no single-file
   gate can see (a feature flag nothing gates, an EventBus signal with no raiser or listener).
   `--grade` is not part of the gate: it prints the scorecard `/gc` picks a target from and always
   exits 0, because no size or comment count is a defect on its own.
8. **Localization parity** — `python Tools/extract_localization.py --check` then
   `python Tools/validate_localization.py`
   Translations are generated. A dropped `[Value]`/`%d`/`{icon:...}` token or unbalanced BBCode is a
   runtime fallback the player meets as English in the middle of a sentence.
9. **Secret scan** — `gitleaks git . --no-banner --redact`
   The whole history, not the working tree: a secret removed from `HEAD` is still in the log.
10. **Workflow lint** — `actionlint`
    The YAML, the expressions and the shell embedded in `.github/workflows/`.
11. **Seed replay** — `godot --headless --path . res://Tools/simulate_runs.tscn -- --seeds 3`
    The turn machine still produces a convergent battle from a fixed seed. A determinism break is
    invisible to a unit test that never plays two turns.
12. **Migration parity** — `psql -v ON_ERROR_STOP=1 -w -d <scratch-db> -f Server/supabase/tests/migrations_test.sql`
    Skipped when `psql` is absent, and the skip is recorded as `SKIP` rather than a pass. A cluster
    that is installed but idle is started for the run and stopped after it (never one you started),
    so an install is the only setup a local sweep needs. A view change that only looks harmless can
    stop the chain here (`create or replace view` cannot add a column in the middle), so a skip is a
    debt to pay in CI, never a green tick.
13. **Real input** — `godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn`
    **Required for any change under `Scenes/` or `Shaders/`.** Green gates rasterise nothing and
    click nothing; the recipe and the scenario language are `.agents/runbooks/ui-proof.md`.
14. **Steering docs still true** — `python Tools/doc_links.py`
    Every path `AGENTS.md`, `.clinerules`, `GLOSSARY.md`, `.agents/` and `.cline/` name must exist,
    spelling included, because nothing else in the repository reads those files.

## The ledger

Every run writes `reports/last_gate_summary.txt`: one `PASS`/`FAIL`/`SKIP` line per gate, tab
separated, plus the first failing line of output. That file is what makes a resumed session cheap —
`pwsh -File Tools/session_context.ps1` prints it, so a compacted session reads the verdicts instead
of re-running the sweep to learn them, and `pwsh -File Tools/verify_done.ps1 -Strict` reads the same
file to certify the sweep is newer than every change.

## Choosing a subset while editing

The full sweep is the commit gate; the inner loop is cheaper on purpose. `pwsh -File
Tools/quick_check.ps1` is the one-edit check (anti-slop + architecture + doc links, about a second;
`-Files <paths>` scopes it, `-Compile` adds gate 2, `-Index` adds gate 3, `-Fix` runs the one
deterministic fixer first). `pwsh -File Tools/preflight.ps1 -Fast -Summary` is the wider loop. A
large diff, log or query result goes through `Tools/digest.ps1` (or `Tools/diff_summary.py` for a
diff) so its full length never lands in the context window; both leave the whole log on disk and
name it.

`python Tools/godot_lsp_check.py` is the per-edit half of gate 2 without the engine: with the Godot
editor open it asks the editor's language server (default `127.0.0.1:6005`) for the diagnostics of
the `.gd` files the working tree changed, in about a quarter of a second, and applies this
repository's policy rather than the LSP's - `project.godot` raises warnings to errors, so a
severity-2 diagnostic fails it exactly as it fails `check_scripts.gd`. It is the same verdict, not
a weaker one. Exit 2 means the question could not be asked (no editor, no such file, a bad argument,
a server that never answered) and is never a pass: "nothing is wrong" and "I could not look" must not
print the same thing. Gate 2 and the tree-wide compile are still what certify a commit.
