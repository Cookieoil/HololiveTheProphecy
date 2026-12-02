# Skill — grill-with-docs

**Use when** a plan or a design has real branches to resolve, and you want them resolved with
the user before any code is written. This is not a rubber-stamp — it is a relentless
interview that produces the docs as a side effect.

## Steps

1. **Read first.** Open `GLOSSARY.md`, the relevant `Docs/map/` pages and any ADR in the area
   you are touching, so you argue from the repo's own vocabulary and do not re-litigate a
   settled decision.

2. **Walk the design tree.** Interview the user about every aspect of the plan until you
   reach a shared understanding. Resolve dependencies between decisions one by one — do not
   jump to a plan document after the first question. Ask until the tree is walked; a short
   grilling is usually a sign you stopped early.

3. **Answer from the code when you can.** If a question can be answered by exploring the
   codebase, explore it instead of asking. Ask only what the code cannot tell you.

4. **Crystallise as you go — do not batch.**
   - A new domain term → add it to `GLOSSARY.md` immediately (challenge vague or overloaded
     words, propose the precise canonical term, keep the *Avoid* aliases).
   - A decision that is hard to reverse, surprising without context and a real trade-off →
     offer an ADR in `adr/` (otherwise skip it).
   - A contradiction between what the user says and what the code does → surface it: "the
     code cancels whole cards, but you said partial — which is right?"

5. **Stop at a shared understanding,** not at a document. Do not emit a spec until the
   branches are resolved; if the user wants a spec, hand the resolved tree to a
   spec-writing pass.

## Guardrails

- `GLOSSARY.md` holds words only — never implementation detail, never a scratch pad.
- Only offer an ADR when all three conditions hold. An ADR for an ephemeral choice is noise.
