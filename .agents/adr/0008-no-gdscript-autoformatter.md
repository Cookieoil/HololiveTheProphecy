# 0008. GDScript style stays hand-maintained; no `gdformat` in the loop

- **Status:** Accepted
- **Decision:** The Python half of `Tools/` gets a deterministic fixer (`ruff --fix` under
  `quick_check.ps1 -Fix`); the GDScript half does not. `Tools/line_godot_slop.py`, `arch_lint.py`
  and the engine's warnings-as-errors are the style gates, and an agent matches the surrounding
  style by reading it rather than by running a formatter.

## Context

HumanLayer's *"never send an LLM to do a linter's job"* and OpenAI's *Harness Engineering* both
argue for an auto-formatter: a mechanical finding is cheaper to apply than to describe back to the
model. This repo already follows that for Python. The question was whether to extend it to
GDScript with `gdtoolkit`'s `gdformat`.

`gdformat` was tried, not assumed against. Version 4.5.0 parses this project's Godot 4.7 GDScript
(`@export`, typed arrays/dicts, `#region`) without a parser error - so the objection is not
compatibility. It is that its canonical style is not this repository's: `gdformat --check Core/`
reports "would reformat" on every file it reads, across the whole tree. The formatter has no
configuration to adopt the existing style, only the choice of whether to rewrite.

## Decision

No GDScript formatter. The rule a future change has to respect: a style gate is a *check* the agent
can pass by editing, never a *rewrite* of files it did not touch. `Tools/line_godot_slop.py` already
enforces the shapes that rot fastest - banned comment forms, the member-doc line cap, the
file-header ratchet - and the compiler's `unsafe_*` warnings-as-errors enforce the typing rules. Those
catch a real defect; `gdformat` would only catch a whitespace preference the repo does not hold.

## Consequences

- Every `.gd` diff stays semantic. A review reads the change, not a reformat wrapped around it, and
  a one-file edit never produces a diff in a style the neighbouring files do not share.
- The mechanical findings that *are* rules still fail a gate (`line_godot_slop.py`, `arch_lint.py`),
  so "the linter caught it" is preserved where the linter has something to say.
- The cost is real and named: matching an unfamiliar file's indentation and spacing is work the agent
  does by reading. In-context learning already covers it - a few searches of the codebase set the
  pattern - and the slop lint catches the banned shapes if it slips.

## Alternatives considered

- **`gdformat --fix` scoped to the files just edited** (`quick_check.ps1 -Files`) - reformats each
  edited file into a style the rest of the tree does not use, so every change leaves a style island
  and every diff carries whitespace noise the reviewer has to scroll past.
- **`gdformat` repo-wide, once** - a diff touching every script in `Core/`, `Managers/`, `Scenes/`,
  unreviewable in one PR, and it rewrites hand formatting that the slop lint and the region-order
  convention are deliberately tuned to.
- **`gdlint` instead of `gdformat`** - duplicates `line_godot_slop.py` and `arch_lint.py`, which are
  tuned to this repository's conventions (comment shapes, doc caps, layer direction) rather than to
  a general style guide, so adopting it would mean maintaining two rule sets that disagree.
