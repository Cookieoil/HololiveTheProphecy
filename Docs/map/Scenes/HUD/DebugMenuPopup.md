<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/DebugMenuPopup.gd` — `class_name DebugMenuPopup` extends `PanelContainer`

`802` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L93 `ROW_SEPARATION: int = 5`
- L94 `BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L97 `HUD_THEME: Theme` — The shared HUD theme. The palette hangs off its own CanvasLayer, so no ancestor hands it one.
- L99 `PANEL_BG: Color = UiPalette.PANEL_BG` — Palette tokens, shared through `UiPalette` so the tools read as part of the HUD.
- L100 `PANEL_BORDER: Color = UiPalette.PANEL_BORDER`
- L101 `TITLE_COLOR: Color = UiPalette.TITLE_COLOR`
- L102 `SECTION_COLOR: Color = UiPalette.SECTION_COLOR`
- L103 `READOUT_COLOR: Color = UiPalette.READOUT_COLOR`
- L104 `OVERFLOW_COLOR: Color = UiPalette.OVERFLOW_COLOR`
- L105 `READY_COLOR: Color = UiPalette.READY_COLOR`
- L106 `LOCKED_COLOR: Color = UiPalette.LOCKED_COLOR`

State:
- L112 `display_label: Label` — The live display readout on the Screen tab, and the three buttons that move the window, all exposed so tooling can read and click the real controls rather than…
- L113 `next_monitor_button: Button`
- L114 `portrait_button: Button`
- L115 `reset_window_button: Button`
- L118 `oversampling_buttons: Dictionary = {}` — The Font oversampling row, keyed by the factor each button forces (0.0 = the shipped policy), exposed for the same reason: a real click is the only proof the ro…
- L122 `_status_label: Label`
- L123 `_hand_label: Label`
- L124 `_deck_label: Label`
- L125 `_turn_label: Label`
- L126 `_hand_cap_label: Label`
- L127 `_target_selector: OptionButton`
- L128 `_tier_selector: OptionButton`
- L129 `_value_spin: SpinBox`
- L130 `_close_button: Button`
- L133 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the panel with a real pointer drag instead of poking its offsets.
- L134 `_dragging: bool = false`
- L135 `_gated_buttons: Array[Button] = []`
- L136 `_target_entries: Array[Dictionary] = []`
- L137 `_target_labels: PackedStringArray = PackedStringArray()`
- L138 `_flags_hint: Label`
- L139 `_flags_list: VBoxContainer`
- L140 `_flag_labels: PackedStringArray = PackedStringArray()`
- L141 `_flag_toggles: Dictionary[String, CheckButton] = {}`

Public API:
- L165-187 `refresh(snapshot: Dictionary, targets: Array[Dictionary]) -> void` — Pushes live readouts and the unit list down from the scene. Called whenever the state changes (every action, every turn), never by this panel itself. turn/wave/…
- L192-201 `set_gameplay_enabled(enabled: bool) -> void` — Enables or greys out every state-mutating tool. The scene locks the panel while the game is animating and unlocks it as soon as it waits for a player action.
- L204-205 `is_open() -> bool`
- L208-209 `open_menu() -> void`
- L212-214 `close_menu() -> void`
- L217-221 `toggle_menu() -> void`
- L226-237 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L247-250 `refresh_display(snapshot: Dictionary) -> void` — Pushes the window's live display state down from the scene: which monitor it is on and what shape that monitor and the window are, the scale the canvas is drawn…

Private:
- L146-156 `_init`
- L255-263 `_seat_above_bottom_left`
- L266-278 `_move_by`
- L281-291 `_apply_chrome`
- L294-330 `_build_layout`
- L333-380 `_build_cards_tab`
- L383-425 `_build_resources_tab`
- L428-479 `_build_units_tab`
- L482-514 `_build_screen_tab`
- L517-525 `_build_flags_tab`
- L528-543 `_rebuild_flags`
- L546-568 `_build_flag_rows`
- L571-575 `_sync_flag_values`
- L578-587 `_flag_enabled`
- L590-598 `_flag_tooltip`
- L601-605 `_on_flag_toggled`
- L608-613 `_make_tab`
- L616-622 `_make_label`
- L625-626 `_make_section`
- L629-634 `_make_row`
- L637-645 `_make_gated_button`
- L648-651 `_make_button`
- L654-658 `_button_name`
- L661-668 `_make_tool_button`
- L671-692 `_display_text`
- L695-696 `_make_unit_button`
- L699-703 `_current_target_args`
- L706-720 `_rebuild_targets`
- L723-738 `_snap_int`
- L741-749 `_snap_float`
- L752-757 `_snap_vec`
- L763-770 `_on_header_gui_input`
- L773-774 `_on_close_pressed`
- L777-778 `_on_action_pressed`
- L781-782 `_on_display_tool_pressed`
- L785-791 `_on_unit_action_pressed`
- L794-798 `_on_spawn_custom_pressed`

Uses: UiPalette
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugFlagsTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/HudTabsStyleTest.gd, GDTest/HudTooltipTest.gd, GDTest/UiTokensTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Scenes/HUD/HudPanelTheme.tres

