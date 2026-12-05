<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DebugMenuPopup.gd` — `class_name DebugMenuPopup` extends `PanelContainer`

`842` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L64 `CMD_GRANT_ITEM: String = "grant_item"`
- L69 `CMD_DISPLAY_NEXT_MONITOR: String = "display_next_monitor"` — Window and display tools. Sent on `display_tool_requested`, not on `debug_command_requested`, because they move the window rather than the battle. Payloads: nex…
- L70 `CMD_DISPLAY_PORTRAIT: String = "display_portrait"`
- L71 `CMD_DISPLAY_RESET: String = "display_reset"`
- L72 `CMD_DISPLAY_OVERSAMPLING: String = "display_oversampling"`
- L76 `OVERSAMPLING_TITLES: Dictionary` — The atlas densities the Screen tab offers, with the label each button wears. The policy in Core/Graphics/FontOversampling.gd picks one of these for the canvas b…
- L79 `DAMAGE_STEP: int = 5` — Amounts the quick action buttons apply.
- L80 `SHIELD_STEP: int = 10`
- L81 `REGEN_STEP: int = 2`
- L82 `GLOOM_STEP: int = 3`
- L85 `PANEL_WIDTH: float = 336.0` — Where the panel sits: bottom-left, directly above the button that opens it.
- L86 `PANEL_HEIGHT: float = 404.0`
- L87 `SEAT_LEFT: float = 18.0`
- L88 `SEAT_BOTTOM: float = 50.0`
- L89 `PADDING: int = 10`
- L91 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L93 `BORDER_WIDTH: int = 2` — Accent border width, shared with the hover tooltip slab (HudTooltipTheme.tres).
- L97 `TAB_FONT_SIZE: int = 12` — Tab header size. The theme's 16 px does not fit five headers in the panel's width: the last two were clipped into a scrolling strip, where they could not be cli…
- L100 `TAB_PADDING: float = 5.0` — The palette fits five tabs into 336 px, so its tabs keep a tighter horizontal padding than the options window's.
- L101 `ROW_SEPARATION: int = 5`
- L102 `BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L105 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)` — Palette lifted from SkillTooltipPopup so the tools read as part of the HUD.
- L106 `PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)`
- L107 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L108 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L109 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L110 `OVERFLOW_COLOR: Color = Color(1.0, 0.55, 0.45)`
- L111 `READY_COLOR: Color = Color(0.55, 1.0, 0.68)`
- L112 `LOCKED_COLOR: Color = Color(1.0, 0.72, 0.35)`

State:
- L118 `display_label: Label` — The live display readout on the Screen tab, and the three buttons that move the window, all exposed so tooling can read and click the real controls rather than…
- L119 `next_monitor_button: Button`
- L120 `portrait_button: Button`
- L121 `reset_window_button: Button`
- L124 `oversampling_buttons: Dictionary = {}` — The Font oversampling row, keyed by the factor each button forces (0.0 = the shipped policy), exposed for the same reason: a real click is the only proof the ro…
- L128 `_status_label: Label`
- L129 `_hand_label: Label`
- L130 `_deck_label: Label`
- L131 `_turn_label: Label`
- L132 `_hand_cap_label: Label`
- L133 `_target_selector: OptionButton`
- L134 `_tier_selector: OptionButton`
- L135 `_value_spin: SpinBox`
- L136 `_close_button: Button`
- L139 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the panel with a real pointer drag instead of poking its offsets.
- L140 `_dragging: bool = false`
- L143 `_gated_buttons: Array[Button] = []`
- L144 `_target_entries: Array[Dictionary] = []`
- L146 `_target_labels: PackedStringArray = PackedStringArray()`
- L149 `_flags_hint: Label`
- L150 `_flags_list: VBoxContainer`
- L151 `_flag_labels: PackedStringArray = PackedStringArray()`
- L152 `_flag_toggles: Dictionary[String, CheckButton] = {}`

Public API:
- L177-199 `refresh(snapshot: Dictionary, targets: Array[Dictionary]) -> void` — Pushes live readouts and the unit list down from the scene. Called whenever the state changes (every action, every turn), never by this panel itself. turn/wave/…
- L204-213 `set_gameplay_enabled(enabled: bool) -> void` — Enables or greys out every state-mutating tool. The scene locks the panel while the game is animating and unlocks it as soon as it waits for a player action.
- L216-217 `is_open() -> bool`
- L220-221 `open_menu() -> void`
- L224-226 `close_menu() -> void`
- L229-233 `toggle_menu() -> void`
- L238-249 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L259-262 `refresh_display(snapshot: Dictionary) -> void` — Pushes the window's live display state down from the scene: which monitor it is on and what shape that monitor and the window are, the scale the canvas is drawn…

Private:
- L157-168 `_init`
- L267-275 `_seat_above_bottom_left`
- L281-293 `_move_by`
- L296-306 `_apply_chrome`
- L309-350 `_build_layout`
- L355-402 `_build_cards_tab`
- L405-447 `_build_resources_tab`
- L450-501 `_build_units_tab`
- L507-539 `_build_screen_tab`
- L545-553 `_build_flags_tab`
- L558-573 `_rebuild_flags`
- L576-600 `_build_flag_rows`
- L603-607 `_sync_flag_values`
- L610-619 `_flag_enabled`
- L622-630 `_flag_tooltip`
- L633-637 `_on_flag_toggled`
- L640-645 `_make_tab`
- L648-654 `_make_label`
- L657-658 `_make_section`
- L661-666 `_make_row`
- L670-678 `_make_gated_button`
- L681-684 `_make_button`
- L687-691 `_button_name`
- L694-701 `_make_tool_button`
- L704-725 `_display_text`
- L728-729 `_make_unit_button`
- L732-736 `_current_target_args`
- L741-755 `_rebuild_targets`
- L760-775 `_snap_int`
- L778-786 `_snap_float`
- L789-794 `_snap_vec`
- L801-808 `_on_header_gui_input`
- L811-812 `_on_close_pressed`
- L815-816 `_on_action_pressed`
- L819-820 `_on_display_tool_pressed`
- L825-831 `_on_unit_action_pressed`
- L834-838 `_on_spawn_custom_pressed`

Uses: HudOptionsChrome
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugFlagsTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/HUD/CanvasDropdown.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryBonusView.gd, Scenes/HUD/InventoryChrome.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/PauseMenuOverlay.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/SoundTabView.gd
Loads: —

