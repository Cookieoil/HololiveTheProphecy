<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DebugMenuPopup.gd` — `class_name DebugMenuPopup` extends `PanelContainer`

`809` lines · [back to the map](../../../CODEBASE_MAP.md)

> Tester-only tool palette for the battle scene. Every button here is a *request*: it emits `debug_command_requested` upward and the turn loop performs the mutati…

Sections: Signals · Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)
- L28 `enum Scope` = ALLIES, ENEMIES, ALL
- L30 `enum CardTier` = BASE, MERGED, DOUBLE_MERGED

Signals:
- L16 `debug_command_requested(command: String, args: Dictionary)` — A tester pressed a tool. `command` is one of the CMD_* ids below and `args` is that tool's payload, documented next to its CMD_* constant.
- L19 `menu_closed` — The panel closed itself (its own close button), so the owner can re-label the button that toggles it.
- L23 `display_tool_requested(command: String, args: Dictionary)` — A tester pressed a window and display tool. These do not touch GameState, so they travel on their own signal: unlike `debug_command_requested` they stay usable…

Constants:
- L35 `CMD_SPAWN_RANDOM: String`
- L36 `CMD_SPAWN_CUSTOM: String`
- L37 `CMD_DRAW: String`
- L38 `CMD_DRAW_TO_MAX: String = "draw_to_max"             # {}`
- L39 `CMD_BUFF_HAND: String`
- L40 `CMD_DISCARD_RANDOM: String = "discard_random"       # {}`
- L41 `CMD_CLEAR_HAND: String = "clear_hand"               # {}`
- L42 `CMD_GRANT_ACTIONS: String`
- L43 `CMD_GRANT_MERGES: String`
- L44 `CMD_STEP_MAX_HAND: String = "step_max_hand"         # { delta: int }`
- L45 `CMD_GRANT_NEXT_BONUS: String = "grant_next_bonus"   # { amount: int }`
- L46 `CMD_STEP_DICE: String`
- L47 `CMD_FILL_MOXIE: String`
- L48 `CMD_DRAIN_MOXIE: String`
- L49 `CMD_HEAL_FULL: String`
- L50 `CMD_DAMAGE: String`
- L51 `CMD_TRUE_DAMAGE: String`
- L52 `CMD_ADD_SHIELD: String`
- L53 `CMD_CLEAR_SHIELD: String`
- L54 `CMD_KILL: String`
- L55 `CMD_APPLY_STATUS: String`
- L56 `CMD_CLEAR_STATUSES: String`
- L57 `CMD_REROLL_INTENTS: String = "reroll_intents"       # {}`
- L58 `CMD_RESPAWN_WAVE: String = "respawn_wave"           # {}`
- L59 `CMD_CLEAR_WAVE: String = "clear_wave"               # {}`
- L60 `CMD_SHOW_VICTORY: String = "show_victory"           # {}`
- L61 `CMD_SHOW_DEFEAT: String = "show_defeat"             # {}`
- L62 `CMD_SET_FLAG: String`
- L63 `CMD_GRANT_ITEM: String = "grant_item"`
- L68 `CMD_DISPLAY_NEXT_MONITOR: String = "display_next_monitor"` — Window and display tools. Sent on `display_tool_requested`, not on `debug_command_requested`, because they move the window rather than the battle. Payloads: nex…
- L69 `CMD_DISPLAY_PORTRAIT: String = "display_portrait"`
- L70 `CMD_DISPLAY_RESET: String = "display_reset"`
- L71 `CMD_DISPLAY_OVERSAMPLING: String = "display_oversampling"`
- L75 `OVERSAMPLING_TITLES: Dictionary` — The atlas densities the Screen tab offers, with the label each button wears. The policy in Core/Graphics/FontOversampling.gd picks one of these for the canvas b…
- L78 `DAMAGE_STEP: int = 5` — Amounts the quick action buttons apply.
- L79 `SHIELD_STEP: int = 10`
- L80 `REGEN_STEP: int = 2`
- L81 `GLOOM_STEP: int = 3`
- L84 `PANEL_WIDTH: float = 336.0` — Where the panel sits: bottom-left, directly above the button that opens it.
- L85 `PANEL_HEIGHT: float = 404.0`
- L86 `SEAT_LEFT: float = 18.0`
- L87 `SEAT_BOTTOM: float = 50.0`
- L88 `PADDING: int = 10`
- L90 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L92 `BORDER_WIDTH: int = 2` — Accent border width, shared with the hover tooltip slab (HudTooltipTheme.tres).
- L96 `TAB_FONT_SIZE: int = 12` — Tab header size. The theme's 16 px does not fit five headers in the panel's width: the last two were clipped into a scrolling strip, where they could not be cli…
- L99 `TAB_PADDING: float = 5.0` — The palette fits five tabs into 336 px, so its tabs keep a tighter horizontal padding than the options window's.
- L100 `ROW_SEPARATION: int = 5`
- L101 `BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L104 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)` — Palette lifted from SkillTooltipPopup so the tools read as part of the HUD.
- L105 `PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)`
- L106 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L107 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L108 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L109 `OVERFLOW_COLOR: Color = Color(1.0, 0.55, 0.45)`
- L110 `READY_COLOR: Color = Color(0.55, 1.0, 0.68)`
- L111 `LOCKED_COLOR: Color = Color(1.0, 0.72, 0.35)`

State:
- L117 `display_label: Label` — The live display readout on the Screen tab, and the three buttons that move the window, all exposed so tooling can read and click the real controls rather than…
- L118 `next_monitor_button: Button`
- L119 `portrait_button: Button`
- L120 `reset_window_button: Button`
- L123 `oversampling_buttons: Dictionary = {}` — The Font oversampling row, keyed by the factor each button forces (0.0 = the shipped policy), exposed for the same reason: a real click is the only proof the ro…
- L127 `_status_label: Label`
- L128 `_hand_label: Label`
- L129 `_deck_label: Label`
- L130 `_turn_label: Label`
- L131 `_hand_cap_label: Label`
- L132 `_target_selector: OptionButton`
- L133 `_tier_selector: OptionButton`
- L134 `_value_spin: SpinBox`
- L135 `_close_button: Button`
- L138 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the panel with a real pointer drag instead of poking its offsets.
- L139 `_dragging: bool = false`
- L140 `_gated_buttons: Array[Button] = []`
- L141 `_target_entries: Array[Dictionary] = []`
- L142 `_target_labels: PackedStringArray = PackedStringArray()`
- L143 `_flags_hint: Label`
- L144 `_flags_list: VBoxContainer`
- L145 `_flag_labels: PackedStringArray = PackedStringArray()`
- L146 `_flag_toggles: Dictionary[String, CheckButton] = {}`

Public API:
- L169-191 `refresh(snapshot: Dictionary, targets: Array[Dictionary]) -> void` — Pushes live readouts and the unit list down from the scene. Called whenever the state changes (every action, every turn), never by this panel itself. turn/wave/…
- L196-205 `set_gameplay_enabled(enabled: bool) -> void` — Enables or greys out every state-mutating tool. The scene locks the panel while the game is animating and unlocks it as soon as it waits for a player action.
- L208-209 `is_open() -> bool`
- L212-213 `open_menu() -> void`
- L216-218 `close_menu() -> void`
- L221-225 `toggle_menu() -> void`
- L230-241 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L251-254 `refresh_display(snapshot: Dictionary) -> void` — Pushes the window's live display state down from the scene: which monitor it is on and what shape that monitor and the window are, the scale the canvas is drawn…

Private:
- L151-160 `_init`
- L259-267 `_seat_above_bottom_left`
- L270-282 `_move_by`
- L285-295 `_apply_chrome`
- L298-337 `_build_layout`
- L340-387 `_build_cards_tab`
- L390-432 `_build_resources_tab`
- L435-486 `_build_units_tab`
- L489-521 `_build_screen_tab`
- L524-532 `_build_flags_tab`
- L535-550 `_rebuild_flags`
- L553-575 `_build_flag_rows`
- L578-582 `_sync_flag_values`
- L585-594 `_flag_enabled`
- L597-605 `_flag_tooltip`
- L608-612 `_on_flag_toggled`
- L615-620 `_make_tab`
- L623-629 `_make_label`
- L632-633 `_make_section`
- L636-641 `_make_row`
- L644-652 `_make_gated_button`
- L655-658 `_make_button`
- L661-665 `_button_name`
- L668-675 `_make_tool_button`
- L678-699 `_display_text`
- L702-703 `_make_unit_button`
- L706-710 `_current_target_args`
- L713-727 `_rebuild_targets`
- L730-745 `_snap_int`
- L748-756 `_snap_float`
- L759-764 `_snap_vec`
- L770-777 `_on_header_gui_input`
- L780-781 `_on_close_pressed`
- L784-785 `_on_action_pressed`
- L788-789 `_on_display_tool_pressed`
- L792-798 `_on_unit_action_pressed`
- L801-805 `_on_spawn_custom_pressed`

Uses: HudOptionsChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugFlagsTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/HUD/CanvasDropdown.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/EndTurnButton.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryChrome.gd, Scenes/HUD/InventoryHeaderView.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/PauseMenuOverlay.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

