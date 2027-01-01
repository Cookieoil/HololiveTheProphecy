# Skill — code-review

**Use when** a change is ready to review before opening a PR, or on request to "review since
X". A two-axis review of the diff between `HEAD` and a fixed point.

Read `.agents/standards/review.md` for the Fowler smell baseline and the blast-radius tiers;
this skill is the procedure.

## Steps

1. **Pin the fixed point.** Take the ref/commit/branch the user named (default `origin/main`).
   Capture the diff once: `git diff <fixed-point>...HEAD` (three-dot, against the merge-base)
   and the commit list `git log <fixed-point>..HEAD --oneline`. Confirm the ref resolves and
   the diff is non-empty before going further.

2. **Run the repo's own reviewer first.**
   `godot --headless --path . --script res://Tools/review_diff.gd -- --base <fixed-point> --strict`
   — it prints the blast radius, the **reversibility** (`one_way` vs. `two_way`), the staged-flag
   status, and the blocking/advisory findings. Fix the `--strict` failures (`undocumented_api`,
   `core_purity`, `assertionless_test`, `weakened_assertion`, `junk_comment`,
   `synthetic_ui_bypass`) before a human reads it. Reversibility is a different question from
   blast radius: a one-file deploy workflow or a destructive migration is a one-way door even
   when the diff is tiny, and a large trunk refactor behind a flag is not.

3. **Standards axis.** Does the diff conform to `AGENTS.md`, `.agents/standards/` and the
   ADRs? Cite the rule for each finding. Then apply the smell baseline — each is a labelled
   judgement call ("possible Feature Envy"), never a hard violation, and a documented repo
   standard overrides it. Skip anything a gate already enforces.

4. **Spec axis.** Find the originating spec (issue reference in a commit message, a path the
   user passed, a doc under `docs/`/`.agents/`). Report: requirements missing or partial;
   behaviour that was not asked for (scope creep); requirements that look implemented but
   look wrong. If there is no spec, say "no spec available" and skip this axis.

5. **Aggregate under `## Standards` and `## Spec`.** Do not merge or rerank across the axes —
   the separation is what stops one axis masking the other. End with findings-per-axis and the
   worst issue *within each axis*.

6. **Adversarial pass for a trunk change or a one-way door.** Add `-- --adversarial` and hand a
   fresh reviewer only the brief, the diff, the touched map pages and `GLOSSARY.md`, asking it
   to break the change. CI does that handoff on its own for every non-draft pull request that
   passes `validate` when `FRESH_REVIEW_API_KEY` is set (`Tools/fresh_review.py`,
   `standards/review.md`). A one-way
   door (`reversibility: one_way` — a destructive migration, a deploy workflow, a live external
   surface, a removed kill switch) needs this pass and an explicit human sign-off **whatever
   its blast radius**, because a revert does not undo it. See `standards/review.md`.

7. **Local agentic second opinion (optional).** When a reviewer CLI is installed, `python
   Tools/agent_dispatch.py --visible` hands the committed branch to a read-only Codex agent
   (`openai/gpt-6.2-sol` over OpenRouter) that can read the checkout instead of only the diff;
   the procedure and its failure statuses are in [`agent-dispatch.md`](agent-dispatch.md).

## Architecture gate (four questions)

Ask these of every diff before the Spec axis; a failure on any of the four is a Standards finding:

1. Does this belong in a `.tscn`/`Theme` or `Data/json/` instead of GDScript?
2. Did we split by domain responsibility, or just to stay under the 900-line ceiling?
3. Is this flag needed for rollback/experimentation, or is it dead-branch tax?
4. Are we adding to a god object (`BattleScene`, `GameState`, `UnitUI`, `InventoryPopup`)
   instead of extracting a clean collaborator?

## Guardrails

- Commit before reviewing — the tool diffs the branch against the base, so it reads what is
  committed.
- A change touching `Scenes/` or `Shaders/` carries a `Visual proof: required` line: the
  snapshot and playtest are the proof, not the green gates.
