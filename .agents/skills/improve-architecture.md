# Skill — improve-architecture

**Use when** the codebase feels hard to navigate, after a surge of development, or on a
weekly cadence. Surfaces **deepening opportunities**: refactors that turn shallow modules
into deep ones, for testability and AI-navigability.

A module has **depth** when a lot of behaviour sits behind a small interface. A shallow
module's interface is nearly as complex as its implementation — it costs a reader as much as
it hides. The repo already rewards depth: `Core/GameState` is deep (one small API, the whole
battle rule set); a HUD script that mostly re-exposes a child's methods is shallow.

## Steps

1. **Scope before you scan (YAGNI).** Deepening pays off by making *future* changes easier, so
   weight the parts of the codebase that recently changed. If the user named a direction, take
   it; otherwise walk back a stretch of `git log --oneline` and let the hotspots pull your
   attention. Read `GLOSSARY.md` and any ADR in the area first.

2. **Explore organically; note friction.** Where does understanding one concept require
   bouncing between many small modules? Where is a module shallow? Where were pure functions
   extracted for testability but the real bugs hide in how they are called (no locality)?
   Where do modules leak across their seams? Which parts are hard to test through their
   current interface? Never open `addons/` or `Trash/`.

3. **Apply the deletion test** to anything you suspect is shallow: would deleting it
   *concentrate* complexity, or merely move it? "Concentrates" is the signal you want.

4. **Present candidates**, each with: the files involved, the friction, the change in plain
   English, the benefit in locality and leverage (and how tests improve), and a
   recommendation strength (`Strong` / `Worth exploring` / `Speculative`). If a candidate
   contradicts an ADR, say so and only raise it when the friction is real enough to reopen the
   ADR. Do not propose interfaces yet.

5. **Grill the one the user picks.** Walk the decision tree (see the grill-with-docs skill):
   the shape of the deepened module, what sits behind the seam, which tests survive. Update
   `GLOSSARY.md` as names crystallise, and offer an ADR if the user rejects a candidate for a
   load-bearing reason a future explorer should know.

## Guardrails

- Everything goes behind the gates: the refactor is done only when `preflight` is green and,
  for a UI move, the before/after snapshots are identical.
- Never run an architecture pass that "cleans up" a deliberate ADR constraint — reopen the
  ADR instead.
