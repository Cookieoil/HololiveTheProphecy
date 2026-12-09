# Skill — tdd

**Use when** building a feature or fixing a bug test-first, or when someone says
"red-green-refactor".

The loop is red → green. This skill is the discipline that makes the loop produce tests worth
keeping. Read `.agents/standards/testing.md` once for the seams, the anti-patterns and what a
good test is; every cycle below consults it.

## Steps

1. **Agree the seams before writing a test.** Ask: "what is the public interface, and which
   seams should we test?" Give each proposed seam a one-line note on what it catches and what
   it misses. You cannot test everything; this is how effort lands on the critical paths.
   In this repo the seams are the `Core/` pure logic, `BattleSimulator` for the loop, and
   `UiInteractionDriver` for the real UI — pick the lowest one that reproduces the behaviour.

2. **One vertical slice at a time.** One seam, one test, one minimal implementation per
   cycle. Do not write all the tests first — that tests the *shape* of code you have not
   built, and the tests go insensitive to real change.

3. **Red before green.** Write the failing test, then only enough code to pass it. Do not
   anticipate future tests or add speculative features.

4. **Expected values come from an independent source** — a known-good literal, a worked
   example, the spec. Never recompute the expected value the way the code does; that is a
   tautology that passes by construction.

5. **Refactoring is not part of the loop.** It belongs to review (see the code-review skill).
   Keep the red→green cycle about behaviour.

## Guardrails

- A test at an unconfirmed seam is not written.
- If the only available seam is too shallow to reproduce the real bug, that is itself a
  finding — note it and flag it for `improve-architecture`, do not write false-confidence
  coverage.
- Run one suite while the loop is red: `pwsh -File Tools/run_test.ps1 -Suite <name>` (the
  whole sweep is `-All`, which is gate 4 and belongs before a commit, not in the loop).
  `-Digest` folds a green run into one line; leave it off while red, where the failure
  excerpt is the answer.
