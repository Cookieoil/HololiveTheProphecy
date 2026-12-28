<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/FloatingCombatText.gd` — `class_name FloatingCombatText` extends `RefCounted`

`297` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the signed numbers that pop off one `UnitUI` when its HP or shield moves: the damage taken on the impact frame, the HP healed, the shield gained and the sh…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `KIND_DAMAGE: String = "damage"` — The four readings a popup has, named the way the unit widget reports a delta.
- L15 `KIND_HEAL: String = "heal"`
- L16 `KIND_SHIELD_GAIN: String = "shield_gain"`
- L17 `KIND_SHIELD_LOSS: String = "shield_loss"`
- L21 `FONT_SIZE: int = 16` — Larger than the 12px HP plate beside the bar: the popup is the momentary answer to "how much", and it has to read at a glance while the bar is still draining.
- L22 `HEAVY_FONT_SIZE: int = 20`
- L23 `SMALL_FONT_SIZE: int = 13`
- L24 `OUTLINE_SIZE: int = 4`
- L25 `OUTLINE_SIZE_SMALL: int = 3`
- L26 `OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.92)`
- L27 `DAMAGE_COLOR: Color = Color(1.0, 0.44, 0.38, 1.0)`
- L28 `HEAL_COLOR: Color = Color(0.52, 0.96, 0.56, 1.0)`
- L30 `SHIELD_GAIN_COLOR: Color = Color(0.88, 0.95, 1.0, 1.0)` — SYNC: the same silver shield ink the bar cap and the reading use (UnitHealthBar.SHIELD_FILL).
- L31 `SHIELD_LOSS_COLOR: Color = Color(0.66, 0.80, 0.92, 1.0)`
- L32 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L34 `HEAVY_SHARE: float = 0.25` — A hit worth this share of the target's max HP reads heavier than a chip.
- L37 `RISE_HEIGHT: float = 34.0` — How far a number travels while it holds and fades, in canvas pixels.
- L38 `RISE_TIME: float = 0.5`
- L39 `HOLD_TIME: float = 0.55`
- L40 `FADE_TIME: float = 0.35`
- L41 `POP_TIME: float = 0.1`
- L42 `POP_SCALE: float = 1.35`
- L45 `FAN_OFFSETS: Array[Vector2] = [` — The bounded slots consecutive popups take around the portrait: two rows of three, so a burst stays on the unit instead of drifting off one edge.
- L50 `GLYPH_HEIGHT_RATIO: float = 1.2` — Side of the square glyph slot a shield reading carries, as a multiple of its font size.

State:
- L54 `_layer: Control`
- L55 `_anchor: Control`
- L56 `_bound_unit: Unit`
- L57 `_icon: Texture2D = null`
- L58 `_live: int = 0`
- L59 `_spawn_seq: int = 0`
- L61 `_tweens: Array[Tween] = []`

Public API:
- L67-71 `bind(layer: Control, anchor: Control) -> void` — Hands the popups the layer they draw on and the widget they rise above. Called from `UnitUI._ready()`, once the scene is in the tree.
- L76-77 `set_icon(icon: Texture2D) -> void` — Sets the authored glyph a shield reading carries beside its number. A null texture leaves the signed number on its own, so a missing asset never pops an empty s…
- L82-93 `bind_unit(target: Unit) -> void` — Points the popups at `target`'s heal and shield signals, dropping the previous unit's listeners and any number it still had in flight.
- L97-107 `clear() -> void` — Frees every popup still on screen and restarts the fan, so a rebound widget starts clean.
- L112-116 `on_hit_landed(hp_lost: int, shield_lost: int, max_hp: int) -> void` — Pops a hit on the frame the bar drops it: the HP lost as damage and the shield that absorbed part of it, sized heavier when the hit took a quarter of the unit o…
- L120-121 `on_healed(amount: int) -> void` — Pops the HP `Unit.heal()` actually restored.
- L125-126 `on_shield_gained(amount: int) -> void` — Pops the shield `Unit.gain_shield()` actually added.
- L130-131 `on_shield_reduced(amount: int) -> void` — Pops the shield a card or skill removed directly; a round-end expiry never calls this.
- L136-155 `spawn(kind: String, amount: int, heavy: bool = false) -> bool` — Pops one signed number for a positive `amount`: `kind` is one of the KIND_* ids. Returns false without spawning when there is nothing to show or no layer to dra…
- L159-161 `static signed_text(kind: String, amount: int) -> String` — The signed copy one popup prints: a gain carries a plus, a loss a minus.
- L165-166 `static is_shield_kind(kind: String) -> bool` — Whether a reading is about shield, so its popup carries the shield glyph beside the number.
- L171-182 `static color_for(kind: String) -> Color` — The ink one popup uses, lifted to one white for a high-contrast reader; the sign and the shield glyph keep the kinds apart without colour.

Private:
- L186-195 `_disconnect_bound_unit`
- L198-211 `_make_popup`
- L214-227 `_make_label`
- L230-240 `_make_glyph`
- L243-248 `_font_size`
- L251-263 `_spawn_position`
- L266-288 `_animate`
- L291-295 `_on_popup_finished`

Uses: AccessibilityProfile, BattleSpeedProfile, Unit
Used by: GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

