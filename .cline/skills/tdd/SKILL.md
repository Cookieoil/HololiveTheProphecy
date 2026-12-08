---
name: tdd
description: Use when building a feature or fixing a bug test-first, or when the user says "red-green-refactor", "write the test first" or "make it fail first".
---

# TDD

The procedure is [`.agents/skills/tdd.md`](../../../.agents/skills/tdd.md): read it, then follow its
five steps and guardrails. The seams and anti-patterns are in
[`.agents/standards/testing.md`](../../../.agents/standards/testing.md).

Run the loop one suite at a time: `pwsh -File Tools/run_test.ps1 -Suite <name>`.
