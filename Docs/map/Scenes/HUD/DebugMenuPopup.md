<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DebugMenuPopup.gd` — `class_name DebugMenuPopup` extends `PanelContainer`

`810` lines · [back to the map](../../../CODEBASE_MAP.md)

> Tester-only tool palette for the battle scene. Every button here is a *request*: it emits `debug_command_requested` upward and the turn loop performs the mutati…

Sections: Signals · Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)
- L28 `enum Scope` = ALLIES, ENEMIES, ALL
- L30 `enum CardTier` = BASE, MERGED, DOUBLE_MERGED

Signals:
- L16 `debug_command_requested(command: String, args: Dictionary)` — A tester pressed a tool. `command` is one of the CMD_* ids below and `args` is that tool's payload, documented next to its CMD_* constant.
- L19 `menu_closed` — The panel closed itself (its own close button), so the owner can re-label the button that toggles it.
- L23 `display_tool_requested(command: String, args: Dictionary)` — A tester pressed a window and display tool. These do not touch GameState, so they travel on their own signal: unlike `debug_command_requested` they stay usable…

Constants:
- L36 `CMD_SPAWN_RANDOM: String`
- L37 `CMD_SPAWN_CUSTOM: String`
- L38 `CMD_DRAW: String`
- L39 `CMD_DRAW_TO_MAX: String = "draw_to_max"             # {}`
- L40 `CMD_BUFF_HAND: String`
- L41 `CMD_DISCARD_RANDOM: String = "discard_random"       # {}`
- L42 `CMD_CLEAR_HAND: String = "clear_hand"               # {}`
- L43 `CMD_GRANT_ACTIONS: String`
- L44 `CMD_GRANT_MERGES: String`
- L45 `CMD_STEP_MAX_HAND: String = "step_max_hand"         # { delta: int }`
- L46 `CMD_GRANT_NEXT_BONUS: String = "grant_next_bonus"   # { amount: int }`
- L47 `CMD_STEP_DICE: String`
- L48 `CMD_FILL_MOXIE: String`
- L49 `CMD_DRAIN_MOXIE: String`
- L50 `CMD_HEAL_FULL: String`
- L51 `CMD_DAMAGE: String`
- L52 `CMD_TRUE_DAMAGE: String`
- L53 `CMD_ADD_SHIELD: String`
- L54 `CMD_CLEAR_SHIELD: String`
- L55 `CMD_KILL: String`
- L56 `CMD_APPLY_STATUS: String`
- L57 `CMD_CLEAR_STATUSES: String`
- L58 `CMD_REROLL_INTENTS: String = "reroll_intents"       # {}`
- L59 `CMD_RESPAWN_WAVE: String = "respawn_wave"           # {}`
- L60 `CMD_CLEAR_WAVE: String = "clear_wave"               # {}`
- L61 `CMD_SHOW_VICTORY: String = "show_victory"           # {}`
- L62 `CMD_SHOW_DEFEAT: String = "show_defeat"             # {}`
- L63 `CMD_SET_FLAG: String`
- L68 `CMD_DISPLAY_NEXT_MONITOR: String = "display_next_monitor"` — Window and display tools. Sent on `display_tool_requested`, not on `debug_command_requested`, because they move the window rather than the battle. Payloads: nex…
- L69 `CMD_DISPLAY_PORTRAIT: String = "display_portrait"`
- L70 `CMD_DISPLAY_RESET: String = "display_reset"`
- L71 `CMD_DISPLAY_OVERSAMPLING: String = "display_oversampling"`
- L74 `DAMAGE_STEP: int = 5` — Amounts the quick action buttons apply.
- L75 `SHIELD_STEP: int = 10`
- L76 `REGEN_STEP: int = 2`
- L77 `GLOOM_STEP: int = 3`
- L80 `PANEL_WIDTH: float = 336.0` — Where the panel sits: bottom-left, directly above the button that opens it.
- L81 `PANEL_HEIGHT: float = 404.0`
- L82 `SEAT_LEFT: float = 18.0`
- L83 `SEAT_BOTTOM: float = 50.0`
- L84 `PADDING: int = 10`
- L86 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L88 `BORDER_WIDTH: int = 2` — Accent border width, shared with the hover tooltip slab (HudTooltipTheme.tres).
- L92 `TAB_FONT_SIZE: int = 12` — Tab header size. The theme's 16 px does not fit five headers in the panel's width: the last two were clipped into a scrolling strip, where they could not be cli…
- L93 `ROW_SEPARATION: int = 5`
- L94 `BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L97 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)` — Palette lifted from SkillTooltipPopup so the tools read as part of the HUD.
- L98 `PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)`
- L99 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L100 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L101 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L102 `OVERFLOW_COLOR: Color = Color(1.0, 0.55, 0.45)`
- L103 `READY_COLOR: Color = Color(0.55, 1.0, 0.68)`
- L104 `LOCKED_COLOR: Color = Color(1.0, 0.72, 0.35)`

State:
- L110 `display_label: Label` — The live display readout on the Screen tab, and the three buttons that move the window, all exposed so tooling can read and click the real controls rather than…
- L111 `next_monitor_button: Button`
- L112 `portrait_button: Button`
- L113 `reset_window_button: Button`
- L117 `_status_label: Label`
- L118 `_hand_label: Label`
- L119 `_deck_label: Label`
- L120 `_turn_label: Label`
- L121 `_hand_cap_label: Label`
- L122 `_target_selector: OptionButton`
- L123 `_tier_selector: OptionButton`
- L124 `_value_spin: SpinBox`
- L125 `_close_button: Button`
- L128 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the panel with a real pointer drag instead of poking its offsets.
- L129 `_dragging: bool = false`
- L132 `_gated_buttons: Array[Button] = []`
- L133 `_target_entries: Array[Dictionary] = []`
- L135 `_target_labels: PackedStringArray = PackedStringArray()`
- L138 `_flags_hint: Label`
- L139 `_flags_list: VBoxContainer`
- L140 `_flag_labels: PackedStringArray = PackedStringArray()`
- L141 `_flag_toggles: Dictionary[String, CheckButton] = {}`

Public API:
- L166-188 `refresh(snapshot: Dictionary, targets: Array[Dictionary]) -> void` — Pushes live readouts and the unit list down from the scene. Called whenever the state changes (every action, every turn), never by this panel itself. turn/wave/…
- L193-202 `set_gameplay_enabled(enabled: bool) -> void` — Enables or greys out every state-mutating tool. The scene locks the panel while the game is animating and unlocks it as soon as it waits for a player action.
- L205-206 `is_open() -> bool`
- L209-210 `open_menu() -> void`
- L213-215 `close_menu() -> void`
- L218-222 `toggle_menu() -> void`
- L227-238 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L248-251 `refresh_display(snapshot: Dictionary) -> void` — Pushes the window's live display state down from the scene: which monitor it is on and what shape that monitor and the window are, the scale the canvas is drawn…

Private:
- L146-157 `_init`
- L256-264 `_seat_above_bottom_left`
- L270-282 `_move_by`
- L285-295 `_apply_chrome`
- L298-338 `_build_layout`
- L343-390 `_build_cards_tab`
- L393-428 `_build_resources_tab`
- L431-482 `_build_units_tab`
- L488-516 `_build_screen_tab`
- L522-530 `_build_flags_tab`
- L535-550 `_rebuild_flags`
- L553-577 `_build_flag_rows`
- L580-584 `_sync_flag_values`
- L587-596 `_flag_enabled`
- L599-607 `_flag_tooltip`
- L610-614 `_on_flag_toggled`
- L617-622 `_make_tab`
- L625-631 `_make_label`
- L634-635 `_make_section`
- L638-643 `_make_row`
- L647-655 `_make_gated_button`
- L658-659 `_make_button`
- L662-669 `_make_tool_button`
- L672-693 `_display_text`
- L696-697 `_make_unit_button`
- L700-704 `_current_target_args`
- L709-723 `_rebuild_targets`
- L728-743 `_snap_int`
- L746-754 `_snap_float`
- L757-762 `_snap_vec`
- L769-776 `_on_header_gui_input`
- L779-780 `_on_close_pressed`
- L783-784 `_on_action_pressed`
- L787-788 `_on_display_tool_pressed`
- L793-799 `_on_unit_action_pressed`
- L802-806 `_on_spawn_custom_pressed`

Uses: —
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugFlagsTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd
Loads: —

