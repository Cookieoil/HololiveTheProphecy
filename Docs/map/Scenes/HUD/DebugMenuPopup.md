<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DebugMenuPopup.gd` — `class_name DebugMenuPopup` extends `PanelContainer`

`693` lines · [back to the map](../../../CODEBASE_MAP.md)

> Tester-only tool palette for the battle scene. Every button here is a *request*: it emits `debug_command_requested` upward and the turn loop performs the mutati…

Sections: Signals · Enums · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L24 `enum Scope` = ALLIES, ENEMIES, ALL
- L26 `enum CardTier` = BASE, MERGED, DOUBLE_MERGED

Signals:
- L16 `debug_command_requested(command: String, args: Dictionary)` — A tester pressed a tool. `command` is one of the CMD_* ids below and `args` is that tool's payload, documented next to its CMD_* constant.
- L19 `menu_closed` — The panel closed itself (its own close button), so the owner can re-label the button that toggles it.

Constants:
- L32 `CMD_SPAWN_RANDOM: String`
- L33 `CMD_SPAWN_CUSTOM: String`
- L34 `CMD_DRAW: String`
- L35 `CMD_DRAW_TO_MAX: String = "draw_to_max"             # {}`
- L36 `CMD_BUFF_HAND: String`
- L37 `CMD_DISCARD_RANDOM: String = "discard_random"       # {}`
- L38 `CMD_CLEAR_HAND: String = "clear_hand"               # {}`
- L39 `CMD_GRANT_ACTIONS: String`
- L40 `CMD_GRANT_MERGES: String`
- L41 `CMD_STEP_MAX_HAND: String = "step_max_hand"         # { delta: int }`
- L42 `CMD_GRANT_NEXT_BONUS: String = "grant_next_bonus"   # { amount: int }`
- L43 `CMD_STEP_DICE: String`
- L44 `CMD_FILL_MOXIE: String`
- L45 `CMD_DRAIN_MOXIE: String`
- L46 `CMD_HEAL_FULL: String`
- L47 `CMD_DAMAGE: String`
- L48 `CMD_TRUE_DAMAGE: String`
- L49 `CMD_ADD_SHIELD: String`
- L50 `CMD_CLEAR_SHIELD: String`
- L51 `CMD_KILL: String`
- L52 `CMD_APPLY_STATUS: String`
- L53 `CMD_CLEAR_STATUSES: String`
- L54 `CMD_REROLL_INTENTS: String = "reroll_intents"       # {}`
- L55 `CMD_RESPAWN_WAVE: String = "respawn_wave"           # {}`
- L56 `CMD_CLEAR_WAVE: String = "clear_wave"               # {}`
- L57 `CMD_SHOW_VICTORY: String = "show_victory"           # {}`
- L58 `CMD_SHOW_DEFEAT: String = "show_defeat"             # {}`
- L59 `CMD_SET_FLAG: String`
- L62 `DAMAGE_STEP: int = 5` — Amounts the quick action buttons apply.
- L63 `SHIELD_STEP: int = 10`
- L64 `REGEN_STEP: int = 2`
- L65 `GLOOM_STEP: int = 3`
- L68 `PANEL_WIDTH: float = 336.0` — Where the panel sits: bottom-left, directly above the button that opens it.
- L69 `PANEL_HEIGHT: float = 404.0`
- L70 `SEAT_LEFT: float = 18.0`
- L71 `SEAT_BOTTOM: float = 50.0`
- L72 `PADDING: int = 10`
- L74 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L76 `BORDER_WIDTH: int = 2` — Accent border width, shared with the hover tooltip slab (HudTooltipTheme.tres).
- L77 `ROW_SEPARATION: int = 5`
- L78 `BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L81 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)` — Palette lifted from SkillTooltipPopup so the tools read as part of the HUD.
- L82 `PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)`
- L83 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L84 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L85 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L86 `OVERFLOW_COLOR: Color = Color(1.0, 0.55, 0.45)`
- L87 `READY_COLOR: Color = Color(0.55, 1.0, 0.68)`
- L88 `LOCKED_COLOR: Color = Color(1.0, 0.72, 0.35)`

State:
- L92 `_status_label: Label`
- L93 `_hand_label: Label`
- L94 `_deck_label: Label`
- L95 `_turn_label: Label`
- L96 `_hand_cap_label: Label`
- L97 `_target_selector: OptionButton`
- L98 `_tier_selector: OptionButton`
- L99 `_value_spin: SpinBox`
- L100 `_close_button: Button`
- L103 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the panel with a real pointer drag instead of poking its offsets.
- L104 `_dragging: bool = false`
- L107 `_gated_buttons: Array[Button] = []`
- L108 `_target_entries: Array[Dictionary] = []`
- L110 `_target_labels: PackedStringArray = PackedStringArray()`
- L113 `_flags_hint: Label`
- L114 `_flags_list: VBoxContainer`
- L115 `_flag_labels: PackedStringArray = PackedStringArray()`
- L116 `_flag_toggles: Dictionary[String, CheckButton] = {}`

Public API:
- L141-163 `refresh(snapshot: Dictionary, targets: Array[Dictionary]) -> void` — Pushes live readouts and the unit list down from the scene. Called whenever the state changes (every action, every turn), never by this panel itself. turn/wave/…
- L168-177 `set_gameplay_enabled(enabled: bool) -> void` — Enables or greys out every state-mutating tool. The scene locks the panel while the game is animating and unlocks it as soon as it waits for a player action.
- L180-181 `is_open() -> bool`
- L184-185 `open_menu() -> void`
- L188-190 `close_menu() -> void`
- L193-197 `toggle_menu() -> void`
- L202-213 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.

Private:
- L121-132 `_init`
- L218-226 `_seat_above_bottom_left`
- L232-244 `_move_by`
- L247-257 `_apply_chrome`
- L260-299 `_build_layout`
- L304-351 `_build_cards_tab`
- L354-389 `_build_resources_tab`
- L392-443 `_build_units_tab`
- L449-456 `_build_screen_tab`
- L462-470 `_build_flags_tab`
- L475-490 `_rebuild_flags`
- L493-517 `_build_flag_rows`
- L520-524 `_sync_flag_values`
- L527-536 `_flag_enabled`
- L539-547 `_flag_tooltip`
- L550-554 `_on_flag_toggled`
- L557-562 `_make_tab`
- L565-571 `_make_label`
- L574-575 `_make_section`
- L578-583 `_make_row`
- L587-595 `_make_gated_button`
- L598-599 `_make_button`
- L602-603 `_make_unit_button`
- L606-610 `_current_target_args`
- L615-629 `_rebuild_targets`
- L634-649 `_snap_int`
- L656-663 `_on_header_gui_input`
- L666-667 `_on_close_pressed`
- L670-671 `_on_action_pressed`
- L676-682 `_on_unit_action_pressed`
- L685-689 `_on_spawn_custom_pressed`

Uses: —
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugFlagsTest.gd, GDTest/DebugMenuTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd
Loads: —

