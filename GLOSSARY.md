# GLOSSARY — Hololive: The Prophecy

The one vocabulary this repository speaks. Code, tests, commit messages, issues and specs
all name the same thing the same way, so an agent arriving with no memory (which is every
agent) reads the same words a maintainer does.

**This file is a glossary and nothing else.** No implementation detail, no design, no
scratch notes — those belong in the generated `Docs/` or in `.agents/adr/`. When a term is
resolved during a session, add it here immediately; when a term drifts, fix it here first.
When a word is overloaded, put the canonical term in the heading and the others under
*Avoid*.

## Gameplay

**Card** — one playing card: it carries a **Value** and, when played, fires a **Skill**.
A card is an instance created and destroyed as the deck is built and spent.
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

**Run Checkpoint** — the stored run: one file holding the whole of **GameState** — the board,
the piles, the **Grid Inventory**, the counters, the rolled **Enemy Intent**s and the position
of every seeded stream. Written whenever the player commits a decision, so it never sits more
than one decision behind them.
*Avoid*: save game, save slot, autosave.

**Resume** — continuing a **Run Checkpoint** instead of starting a new run. The board comes
back as it was and the next draw lands where it would have, which is what makes it a continue
rather than a replay.
*Avoid*: continue, load game.

**Decklist** — the `[value, count]` composition of the starting deck.

**Wave Transition** — how the board changes between waves (`full_turn` or
`immediate_skip`).

**Pile Viewer** — the read-only overlay listing the cards in the **Deck** or the
**Discard** pile: the **Deck** sorted by **Value** (never in draw order, so it does not
reveal what is coming) and the **Discard** most recent first.
*Avoid*: deck browser, card list.

**Item** — one entry of `Data/json/items.json`: a footprint of grid **Cells**, a name, and a
set of modifiers in the shared vocabulary (`Core/Hooks/ModifierKeys.gd`) that change every
ally's numbers. An item is either a **Component**, **Finished** or a **Stone**.
*Avoid*: relic, trinket, gear.

**Component** — a *fragment*: an **Item** bought or granted whole that carries numbers and nothing
else. It declares no **Recipe** and offers no **Socket**, because a purchase is not a build decision
yet - the same split Teamfight Tactics draws between a component and a completed item.
*Avoid*: part, base item.

**Finished** — a *completed item*: an **Item** built out of **Components** that carries their
numbers **and** a mechanic of its own (`item_effect`), plus the **Socket** row a **Stone** rewrites
that mechanic through. The mechanic is what a player buys the item for; the numbers are what the
recipe carried over.
*Avoid*: upgrade, tier-2 item.

**Recipe** — the list of **Component** ids a **Finished** **Item** consumes. A finished item is
larger than the parts it eats, which is what makes crafting and packing one decision.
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

**Stone** — a one-cell **Item** (`"tier": "stone"`) with two lives: **Placed** in the **Grid
Inventory** it grants its own numbers like any other fragment, and **socketed** into a **Finished**
item it rewrites that item's mechanic instead. The four shipped stones are `damage_stone`,
`regen_stone`, `gloom_stone` and `luck_stone`.
*Avoid*: gem, rune, disk.

**Mechanic** — what a **Finished** item does beyond its numbers (`"item_effect"`): a **Trigger**, a
chance and a payoff, authored in the same vocabulary a **Stone** speaks. A mechanic is what makes a
completed item worth building - `warblade` pays the squad Moxie after a card is played, `bulwark`
shields the squad when an ally is hit, `choir` heals at round start, `hollow_idol` hexes the enemy side.
*Avoid*: passive, ability, special.

**Operator** — what a stone authors under `stone_effect`: a `primary` block (a **Twist**) and a
`secondary` block (a **Support**). An operator names *what* it does to the host's **Mechanic**, never
*which* item and never *when*: the verbs are `empower` (grow what the item already does - its numbers,
and in the **Primary** slot the numbers of its effect too), `twist`
(replace what it pays out), `ride` (pay one more thing on the item's own trigger) and `echo` (a chance
to fire twice, and a higher ceiling). The beat is always the item's, so no block names a `trigger`:
the two roles take different verbs on purpose - a **Primary** block writes the payoff, a **Support**
block only ever adds - which is why one stone produces a different mechanic on every item it is
put in.
*Avoid*: kind, mode, gem type.

**Twist** — what a stone in the **Primary** slot does: it rewrites the host item's **Mechanic** and
keeps the beat that mechanic fires on. It either makes it bigger (`empower`), widens it (`echo`), or
replaces what it pays out (`twist`). `regen_stone` on `warblade` still reads *after you play a card*
and pays Regeneration instead of Moxie; `gloom_stone` puts the Gloom on whatever beat the item already
owned. The trigger, the chance and the echo stay the item's, which is why a twist reads as that item
with a different payoff rather than as a second item in the same slot.
*Avoid*: override, swap, second mechanic.

**Socket** — one of the slots a **Finished** **Item** offers for a **Stone** (`"stone_slots"`).
Slot 0 is the **Primary** slot, where the stone **Twists** the item; every later slot is a
**Support** slot, where the stone only adds to whatever the row already built - so an item with an
empty primary slot still keeps its own mechanic when a stone goes into slot 1. A **Component**
offers none.
*Avoid*: gem slot, hole, rune socket.

**Primary** / **Support** (a socket) — the twisting slot and the additive ones. A stone authors
both roles (`stone_effect.primary`, `stone_effect.secondary`), so one stone is worth a full twist in
slot 0 and a smaller rider, boost or echo in a later slot.
*Avoid*: main slot, bonus slot, secondary slot.

**Compiled effect** — what one item and its socket row actually do, as data
(`Core/Inventory/CompiledItemEffect.gd`): the always-on numbers plus the item's **Mechanic** as the
stones rewrote it, in socket order. `StoneEffect.compile()` builds it, `StoneRunner.run()` executes
it and `StoneText` writes the sentence the panel draws, so the three can never disagree about what a
socketed item does.
*Avoid*: resolved item, final item.


**Inventory Window** — the overlay (`Scenes/HUD/InventoryPopup.gd`) that shows the grid, the
stash and the crafting bench; opened from the **Inventory** button on the top bar or the inventory
key (**I** by default, rebindable on the Hotkeys page). Escape gives a held item back first and
only closes the window when nothing is held.
*Avoid*: backpack screen, bag screen.

## Codebase

**Core** — the pure-logic layer under `res://Core/`: `RefCounted`/`Resource` only, no
nodes, no rendering.
*Avoid*: engine (that is Godot).

**GameState** — the single mutable battle state, held as pure data.

**UnitData** — the template a **Unit** is built from (max HP, Moxie, its three Skill slots).

**EventBus** — the global signal bus for UI logging and passive hooks. Game logic never
depends on it.
*Avoid*: message queue, pubsub.

**Modifier** — something the combat pipeline asks to change a number (a **Status**, a unit
passive, a turn buff, a **Placed** **Item**). It answers a query and never mutates the board.
*Avoid*: buff (that is a beneficial **Status**), patch.

**Hook** — a combat event announced to every **Modifier** in force, in a fixed order, so an
**Item** or a status can react without the turn loop knowing its name.
*Avoid*: trigger (a **Skill**'s own condition), callback.

**GameManager** — the orchestrator that holds the **GameState** and the **GameUI** and
runs the loop.

**GameUI** — the abstract UI contract the **GameManager** talks to. **BattleScene**
implements it; **BattleSimulator** fakes it headlessly.

**BattleScene** — the one real battle scene: the presentation layer that implements
**GameUI**.

**Determinism** — the property that a run replays exactly from its **Run Seed**.

**Telemetry** — the opt-in gameplay recording pipeline: Consent → Decision → Sink/Spool →
Uploader.

**Feature Flag** — a staged on/off switch plus a rollout share for new behaviour, declared
in `Data/json/features.json`. It reaches every run (100) unless its entry declares a
`canary` reason for a smaller share.

**Seam** — the public boundary a test observes behaviour through, never an internal.

**Gate** — one of the mandated pre-flight checks (see `AGENTS.md`).

**Ratchet** — a metric that may only shrink, recorded in `Tools/slop_baseline.json`.

**Slop** — the patterns the linter bans outright (imperative timers, frame pumps, upward
tree walks, rotting comment shapes).

**Generated map** — the script / scene / signal / data index under `Docs/`, produced by
`Tools/gen_code_index.gd`. Never hand-edited.

**Blast radius** — how deep a change reaches: **trunk** (a human reads every line) or
**leaf** (skim once the gates are green).

## Relationships

- A **Wave** holds many **Enemy** units; a **Unit** is an **Ally** or an **Enemy**.
- A **Unit** owns three **Skill**s (Skill 1, Skill 2, **Ultimate**); a **Skill** owns
  **Effect**s.
- A **Card** is **Play**ed onto an **Ally**, or **Merge**d or **Convert**ed instead.
- An **Item** covers **Cells** in the **Grid Inventory**; a **Finished** one consumes its
  **Recipe**'s **Components**, and only a **Placed** item reaches the allies.
- A **Turn** spends **Action**s and **Merge**s, then resolves **Enemy Intent**s.
- A **Run Seed** pins the deal, the **Dice** and the **Enemy Intent**s.
- **GameManager** drives the **GameState** through the **GameUI** and announces **EventBus**
  signals.

## Flagged ambiguities

- *"action"* named both a turn budget spend (Play / Convert) and a Skill's atomic
  instruction. Resolved: the budget spend is an **Action**; the instruction inside a Skill
  is an **Effect**.
- *"merge"* named both the player action and the resulting card's tier. Resolved: the
  action is **Merge**; the tier is **Rank**.
- *"value"* named both the printed number and the modifier-adjusted number a skill uses.
  Resolved: the printed number is the **Value**; the adjusted one is the **effective
  value**.
- *"unit"* named both the template and the live figure. Resolved: the template is
  **UnitData**; the live figure is a **Unit**.
