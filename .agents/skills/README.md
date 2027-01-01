# Skills — repeatable workflows

A skill is a short, composable procedure an agent follows on demand, so a repeatable
engineering ritual does not have to be re-derived every session. Invoke one by naming it in
a prompt ("use the diagnose skill", "grill me on this plan"). Each skill states when to
reach for it; keep them small and adapt them.

Nothing here is loaded until you open it — that is the point.

Each skill is also registered as a native Cline skill in `.cline/skills/`, whose `SKILL.md`
carries only the frontmatter (`name` + `description`) that lets a matching prompt trigger it.
The body stays in this folder, so the procedure has exactly one home and cannot drift; a new
skill needs both files, and `GDTest/AgentReferenceLibraryTest.gd` fails if one is missing.

| Skill | Use when |
| --- | --- |
| [research](research.md) | a task needs understanding before code — where it lives, what breaks, which approach fits |
| [plan](plan.md) | the work is understood and the next turn is a fast, literal Act model — writes and lints `PLAN.md` so nothing is left to invent |
| [grill-with-docs](grill-with-docs.md) | you are about to build something with real design branches, and want the branches resolved before code |
| [tdd](tdd.md) | you are building a feature or fixing a bug test-first |
| [diagnose](diagnose.md) | a bug or a performance regression is reported |
| [code-review](code-review.md) | a change is ready to review before opening a PR |
| [agent-dispatch](agent-dispatch.md) | a committed branch should get a local agentic second opinion from a read-only reviewer CLI |
| [verify](verify.md) | you changed behaviour and need to prove it the way a player meets it, then keep the proof |
| [improve-architecture](improve-architecture.md) | the codebase feels hard to navigate, or after a surge of development |
| [handoff](handoff.md) | a session is ending or starting, and the next one must resume from `HANDOFF.md` instead of re-deriving |
| [retro](retro.md) | a session is done and the environment should improve for the next one |

## Writing a new skill

A skill is steps first, reference second. Keep it in the shape the other files here use:
*what it is for*, *when it fires*, the **steps**, then any reference the steps cite. Push
anything only some runs need behind a pointer to another file. Prefer a word a model already
knows ("red", "seam", "triage") over a coined one — it recruits the model's priors for free.
State the target behaviour positively; a prohibition drags the forbidden thing into context.
