---
name: agent-dispatch
description: Use when a committed branch should get a local agentic second opinion from a read-only reviewer CLI (Codex CLI with gpt-6.2-sol over OpenRouter), or on request to "dispatch codex to review", "agentic review this branch".
---

# Agent dispatch

The procedure is [`.agents/skills/agent-dispatch.md`](../../../.agents/skills/agent-dispatch.md).

Run `Tools/agent_dispatch.py` on a committed branch (it diffs `origin/main...HEAD`) and read
`reports/dispatch/` for the rendered report, the structured result and the raw log.
