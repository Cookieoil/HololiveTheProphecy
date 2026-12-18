# GLOSSARY — Hololive: The Prophecy

The one vocabulary this repository speaks. Code, tests, commit messages, issues and specs name the
same thing the same way, so an agent arriving with no memory reads the same words a maintainer does.

**A glossary and nothing else**: no implementation detail, no design, no scratch notes — those live
in the generated `Docs/` or `.agents/adr/`. Add a term when it is resolved, fix it here first when it
drifts, and put the canonical term in the heading with the others under *Avoid*.

## Gameplay

**Card** — one playing card: it carries a **Value** and, when played, fires a **Skill**.
*Avoid*: token, chip.

**Value** — the number printed on a **Card**. A skill that reads a card reads its
**effective value**.

**Rank** — a card's merge tier: base, merged (MV) or double merged (DMV). Two merged
copies of the same Value are the same Rank; two cards of different Rank are not.
*Avoid*: tier, level, star.

**Merge** — the action that fuses two cards in hand into one of higher **Rank**. It spends
one **Merge**, not one **Action**.

**Convert** — the action that rewrites a single card in hand instead of playing it. It
spends one **Action**.

**Play** — the action that puts a **Card** on an **Ally** and fires that card's **Skill**.
It spends one **Action**.

**Action** — one spend of the turn's `actions_per_turn` budget, used by **Play** and
**Convert**.

**Merge budget** — the `merges_per_turn` spends of the turn, used by **Merge**.

**Turn** — one player decision phase, then the **Enemy** resolution.
*Avoid*: round (a different concept that does not exist here).

**Wave** — an ordered set of **Enemy** units cleared before the next wave; a run is a list
of waves.

**Board** — the battle surface (`Scenes/BattleScene/BattleScene.tscn`) the HUD draws over.

**Ally** — a member of the player's squad (striker / healer / buff).
*Avoid*: hero, player unit.

**Enemy** — a hostile unit, normal or boss.

**Unit** — any figure on the board, **Ally** or **Enemy**.
*Avoid*: character, actor.

**HP** / **Shield** — the two damage pools; **Shield** absorbs damage before **HP**.

**Status** — a buff or debuff riding on a **Unit** (an id plus a count).

**Skill** — an ability a **Unit** owns: Skill 1, Skill 2 and the **Ultimate**.

**Effect** — one atomic instruction inside a **Skill**, resolved as data.
*Avoid*: action, ability.

**Moxie** — the gauge a **Unit** charges; at full, its **Ultimate** can be cast.

**Ultimate** — the third **Skill**, cast when **Moxie** is full. It spends no **Action**.
*Avoid*: super, limit break.

**Dice** / **Roll** — the public randomiser. An **Enemy**'s dice size sets the **Moxie** it
charges.

**Enemy Intent** — the pre-rolled action an **Enemy** will take this turn, shown before it
resolves.

**Run Seed** — the seed that pins the deal, the **Dice** and the **Enemy Intent**s, so a
run replays exactly.

**Run Checkpoint** — the stored run: one file holding the whole of **GameState** — the board, the
piles, the **Grid Inventory**, the counters, the rolled **Enemy Intent**s and the position of every
seeded stream.
*Avoid*: save game, save slot, autosave.

**Resume** — continuing a **Run Checkpoint** instead of starting a run: the board comes back as it was
and the next draw lands where it would have, which is what makes it a continue, not a replay.
*Avoid*: continue, load game.

**Decklist** — the `[value, count]` composition of the starting deck.

**Wave Transition** — how the board changes between waves (`full_turn` or
`immediate_skip`).

**Pile Viewer** — the read-only overlay listing the cards in the **Deck** or the **Discard** pile: the
**Deck** sorted by **Value** (never in draw order, so it does not reveal what is coming), the **Discard**
most recent first.
*Avoid*: deck browser, card list.

**Item** — one entry of `Data/json/items.json`: a footprint of grid **Cells**, a name, and modifiers in
the shared vocabulary (`Core/Hooks/ModifierKeys.gd`) that change every ally's numbers. Either a
**Component**, **Finished** or a **Stone**.
*Avoid*: relic, trinket, gear.

**Component** — a *fragment*: an **Item** bought or granted whole that carries numbers and nothing else.
It declares no **Recipe** and offers no **Socket**, because a purchase is not a build decision yet.
*Avoid*: part, base item.

**Finished** — a *completed item*: an **Item** built out of **Components** that carries their numbers
**and** a mechanic of its own (`item_effect`), plus the **Socket** row a **Stone** rewrites it through.
The mechanic is what a player buys the item for; the numbers are what the recipe carried over.
*Avoid*: upgrade, tier-2 item.

**Recipe** — the list of **Component** ids a **Finished** **Item** consumes, so crafting and packing the
bag stay one decision.
*Avoid*: build, combine.

**Grid Inventory** — the squad's shared bag (`Core/Inventory/GridInventory.gd`): a fixed grid of
**Cells** plus a **Stash**. Every ally benefits from whatever is **Placed** in it.
*Avoid*: backpack, inventory Tetris.

**Cell** — one square of the **Grid Inventory**. An **Item**'s **Shape** is the set of cells it
covers, and it may be turned a quarter at a time (**Rotation**).
*Avoid*: slot, tile.

**Placed** / **Stashed** — an **Item** in the **Grid Inventory** is either *placed*, where it
grants its modifiers to every ally, or *stashed*, where it grants nothing until it fits.
*Avoid*: equipped, active, benched.

**Stone** — a one-cell **Item** (`"tier": "stone"`) with two lives: **Placed** in the **Grid Inventory**
it grants its own numbers like any fragment; **socketed** into a **Finished** item it rewrites that
item's mechanic instead. The four shipped stones are `damage_stone`, `regen_stone`, `gloom_stone` and
`luck_stone`.
*Avoid*: gem, rune, disk.

**Mechanic** — what a **Finished** item does beyond its numbers (`"item_effect"`): a **Trigger**, a
chance and a payoff, in the same vocabulary a **Stone** speaks. `warblade` pays the squad Moxie after a
card is played, `bulwark` shields when an ally is hit, `choir` heals at round start.
*Avoid*: passive, ability, special.

**Operator** — what a stone authors under `stone_effect`: a `primary` block (a **Twist**) and a
`secondary` block (a **Support**). It names *what* it does to the host's **Mechanic**, never *which* item
and never *when*: `empower` (grow what the item already does), `twist` (replace what it pays out), `ride`
(pay one more thing on the item's own trigger), `echo` (a chance to fire twice). No block names a
`trigger` - the beat is always the item's - and the two roles take different verbs.
*Avoid*: kind, mode, gem type.

**Twist** — what a stone in the **Primary** slot does: it rewrites the host item's **Mechanic** and keeps
the beat that mechanic fires on - bigger (`empower`), wider (`echo`), or a different payoff (`twist`).
`regen_stone` on `warblade` still reads *after you play a card* and pays Regeneration instead of Moxie.
*Avoid*: override, swap, second mechanic.

**Socket** — one of the slots a **Finished** **Item** offers a **Stone** (`"stone_slots"`). Slot 0 is the
**Primary** slot, where the stone **Twists** the item; every later slot is a **Support** slot that only
adds to whatever the row already built, so an item with an empty primary slot keeps its own mechanic when
a stone goes into slot 1. A **Component** offers none.
*Avoid*: gem slot, hole, rune socket.

**Primary** / **Support** (a socket) — the twisting slot and the additive ones. A stone authors both roles
(`stone_effect.primary`, `stone_effect.secondary`), so one stone is a full twist in slot 0 and a smaller
rider, boost or echo later.
*Avoid*: main slot, bonus slot, secondary slot.

**Compiled effect** — what one item and its socket row actually do, as data
(`Core/Inventory/CompiledItemEffect.gd`): the always-on numbers plus the **Mechanic** as the stones
rewrote it, in socket order. `StoneEffect.compile()` builds it, `StoneRunner.run()` executes it and
`StoneText` writes the sentence the panel draws, so the three cannot disagree.
*Avoid*: resolved item, final item.


**Inventory Window** — the overlay (`Scenes/HUD/InventoryPopup.gd`) that shows the grid, the stash and the
crafting bench; opened from the **Inventory** button on the top bar or the inventory key (**I** by
default, rebindable on the Hotkeys page). Escape gives a held item back first, and closes the window only
when nothing is held.
*Avoid*: backpack screen, bag screen.

## Codebase

**Core** — the pure-logic layer under `res://Core/`: `RefCounted`/`Resource` only, no nodes, no rendering.
*Avoid*: engine (that is Godot).

**GameState** — the single mutable battle state, held as pure data.

**UnitData** — the template a **Unit** is built from (max HP, Moxie, its three Skill slots).

**EventBus** — the global signal bus for UI logging and passive hooks; game logic never depends on it.
*Avoid*: message queue, pubsub.

**Modifier** — something the combat pipeline asks to change a number (a **Status**, a unit passive, a turn
buff, a **Placed** **Item**). It answers a query and never mutates the board.
*Avoid*: buff (that is a beneficial **Status**), patch.

**Hook** — a combat event announced to every **Modifier** in force, in a fixed order, so an **Item** or a
status can react without the turn loop knowing its name.
*Avoid*: trigger (a **Skill**'s own condition), callback.

**GameManager** — the orchestrator that holds the **GameState** and the **GameUI** and runs the loop.

**GameUI** — the abstract UI contract the **GameManager** talks to: **BattleScene** implements it,
**BattleSimulator** fakes it headlessly.

**BattleScene** — the one real battle scene: the presentation layer that implements **GameUI**.

**Determinism** — the property that a run replays exactly from its **Run Seed**.

**Telemetry** — the opt-in gameplay recording pipeline: Consent → Decision → Sink/Spool → Uploader.

**Feature Flag** — a staged on/off switch plus a rollout share for new behaviour, declared in
`Data/json/features.json`. It reaches every run (100) unless its entry declares a `canary` reason for a
smaller share.

**Seam** — the public boundary a test observes behaviour through, never an internal.

**Gate** — one of the mandated pre-flight checks (see `AGENTS.md`).

**Ratchet** — a metric that may only shrink, recorded in `Tools/slop_baseline.json`.

**Slop** — the patterns the linter bans outright (imperative timers, frame pumps, upward tree walks,
rotting comment shapes).

**Generated map** — the script / scene / signal / data index under `Docs/`, produced by
`Tools/gen_code_index.gd`. Never hand-edited.

**Blast radius** — how deep a change reaches: **trunk** (a human reads every line) or **leaf** (skim once
the gates are green).

## Relationships

- A **Wave** holds many **Enemy** units; a **Unit** is an **Ally** or an **Enemy** and owns three
  **Skill**s (Skill 1, Skill 2, **Ultimate**), each with **Effect**s.
- A **Card** is **Play**ed onto an **Ally**, or **Merge**d or **Convert**ed instead.
- An **Item** covers **Cells** in the **Grid Inventory**; a **Finished** one consumes its **Recipe**'s
  **Components**, and only a **Placed** item reaches the allies.
- A **Turn** spends **Action**s and **Merge**s, then resolves **Enemy Intent**s; a **Run Seed** pins the
  deal, the **Dice** and those intents.
- **GameManager** drives the **GameState** through the **GameUI** and announces **EventBus** signals.

## Flagged ambiguities

- *"action"* named a turn budget spend and a Skill's instruction: the spend is an **Action**, the
  instruction inside a Skill is an **Effect**.
- *"value"* named the printed number and the modifier-adjusted one: **Value** is printed, the
  **effective value** is adjusted. (`merge`/`Merge`+`Rank` and `unit`/`UnitData`+`Unit` are the same
  dispute, resolved in their own entries.)
