<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/TooltipSettings.gd` — `class_name TooltipSettings` extends `RefCounted`

`170` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's tooltip comfort preferences: how long a pointer rests before a hover slab opens, and whether the interface keeps only the tooltips that carry hidde…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `SCHEMA_VERSION: int = 1`
- L20 `FILE_NAME: String = "tooltip_settings.json"`
- L21 `DEFAULT_PATH: String = "user://" + FILE_NAME`
- L25 `DELAYS: Array[float] = [0.0, 0.45, 0.85]` — The delays a player can pick, shortest first: instant, normal, relaxed. Normal and Relaxed sit on the desktop-tooltip interval (400-500 ms, 800 ms) rather than…
- L28 `DEFAULT_DELAY: float = 0.45` — The shipped delay: long enough that sweeping the pointer across the HUD never flashes a slab, short enough that resting on an icon still answers before the poin…
- L30 `DEFAULT_MINIMAL: bool = false` — Shipped minimal mode: off, so the reduced set is opt-in rather than forced.
- L32 `DELAY_LABELS: Array[String] = ["Instant", "Normal", "Relaxed"]` — What the gauge writes on a stop, in the order of DELAYS.

State:
- L37 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L39 `hover_delay_sec: float = DEFAULT_DELAY` — How long the pointer rests on a control before its hover slab opens. Always one of DELAYS.
- L42 `minimal: bool = DEFAULT_MINIMAL` — True when non-essential hover hints stay shut and only tooltips carrying hidden state - a status definition, a recipe, a disabled reason - still open.

Public API:
- L54-56 `restore_defaults() -> void` — Puts every preference back where it shipped.
- L60-61 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L66-68 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. Only a shipped stop survives, so a hand-edited file cannot leave the page with no stop lit and a delay nobody chose.
- L73-74 `set_hover_delay(sec: float) -> void` — The single writer's entry point: take a stop off the gauge. A value between two stops snaps to the nearer one rather than being refused, because the gauge can o…
- L78-79 `set_minimal(value: bool) -> void` — Turns minimal mode on or off.
- L83-84 `delay_index() -> int` — Which stop the gauge should light.
- L88-89 `is_shipped() -> bool` — True when the record asks for the shipped comfort.
- L93-98 `static snap_delay(sec: float) -> float` — The stop nearest `sec`; a tie half-way between two stops takes the shorter one.
- L102-106 `static index_of(sec: float) -> int` — The index of a stop in DELAYS, or -1 when the number is not one of them.
- L110-113 `static delay_at(index: int) -> float` — The stop at an index, and the shipped one for an index off either end.
- L119-120 `static label_for(sec: float) -> String` — What the gauge writes on a stop. Derived from the index rather than kept in a parallel list of strings, because two lists that have to stay the same length drif…
- L124-131 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place.
- L135-144 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L46-48 `_init`
- L149-154 `_read_delay`
- L157-168 `_read_bool`

Uses: —
Used by: Core/Gameplay/TooltipProfile.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TooltipSettingsTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd
Loads: —

