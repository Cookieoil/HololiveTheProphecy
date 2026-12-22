<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`843` lines · [back to the map](../../../CODEBASE_MAP.md)

> The docked unit inspector: one panel for either row, one skill at a time. A click on any live ally or enemy opens it on the half away from that unit's row, so t…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `closed` — The panel closed itself (its close button or a click on the scrim).
- L20 `keyword_clicked(keyword_id: String, detail_rect: Rect2)` — A linked term inside the open detail block was clicked; the rect is in canvas space.

Constants:
- L24 `SIDE_ALLIES: String = "allies"`
- L25 `SIDE_ENEMIES: String = "enemies"`
- L26 `SLOT_SKILL_1: String = "skill_1"`
- L27 `SLOT_SKILL_2: String = "skill_2"`
- L28 `SLOT_ULTIMATE: String = "ultimate"`
- L29 `SLOTS: PackedStringArray`
- L31 `PANEL_WIDTH: float = 392.0`
- L32 `PANEL_MAX_HEIGHT: float = 480.0`
- L34 `PANEL_HEIGHT_RATIO: float = 0.66` — Share of the screen height the panel may take at most, so the hand strip stays clear.
- L35 `SCREEN_MARGIN: float = 12.0`
- L36 `PADDING: int = 14`
- L37 `ROW_SEPARATION: int = 8`
- L38 `CORNER_RADIUS: int = 0`
- L39 `BORDER_WIDTH: int = 2`
- L41 `SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.18)` — A light scrim: the hand behind it has to stay readable while a unit is inspected.
- L42 `FADE_TIME: float = 0.12`
- L43 `SLOT_CHIP_MIN_HEIGHT: float = 30.0`
- L44 `SLOT_CHIP_SEPARATION: int = 6`
- L45 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L46 `PILL_MIN_WIDTH: float = 34.0`
- L47 `PILL_HEIGHT: float = 26.0`
- L48 `STATUS_COLUMNS: int = 6`
- L49 `DETAIL_MIN_HEIGHT: float = 120.0`
- L52 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — One flat chrome across the panels, lifted from the debug palette.
- L53 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L54 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L55 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L56 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L57 `ACCENT: Color = HudOptionsChrome.ACCENT`
- L58 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L59 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L60 `CHIP_BG_ACTIVE: Color = HudOptionsChrome.SECTION_BG`
- L61 `CHIP_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L62 `CHIP_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L64 `TITLE_FONT_SIZE: int = 14`
- L65 `BODY_FONT_SIZE: int = 13`
- L66 `MUTED_FONT_SIZE: int = 12`
- L67 `CHIP_FONT_SIZE: int = 12`
- L69 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L70 `SOURCE_TITLE: String = "UNIT"`
- L71 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L72 `SOURCE_ULTIMATE: String = "Ultimate"`
- L73 `KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"`
- L74 `SOURCE_STAT_HP: String = "HP"`
- L75 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L76 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L77 `KEY_STATUS_NONE: String = "ui.unit_inspector.status.none"`
- L78 `SOURCE_STATUS_NONE: String = "No statuses"`
- L79 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L80 `SOURCE_THIS_TURN: String = "This turn"`
- L81 `KEY_ALLIES: String = "ui.inventory.scope.allies"`
- L82 `SOURCE_ALLIES: String = "Allies"`
- L83 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L84 `SOURCE_ENEMIES: String = "Enemies"`
- L85 `KEY_CLOSE: String = "ui.inventory.close"`
- L86 `SOURCE_CLOSE: String = "Close"`
- L87 `KEY_SKILL_HEADER: String = "ui.skill.header"`
- L88 `SOURCE_SKILL_HEADER: String = "Skill %d (%s)"`
- L89 `KEY_ODD: String = "ui.skill.parity.odd"`
- L90 `SOURCE_ODD: String = "Odd"`
- L91 `KEY_EVEN: String = "ui.skill.parity.even"`
- L92 `SOURCE_EVEN: String = "Even"`
- L93 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L94 `SOURCE_MERGED: String = "Merged"`
- L95 `KEY_SHIELD: String = "ui.keyword.shield.title"`
- L96 `SOURCE_SHIELD: String = "Shield"`
- L97 `KEY_MOXIE: String = "ui.keyword.moxie.title"`
- L98 `SOURCE_MOXIE: String = "Moxie"`
- L99 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L100 `SOURCE_NO_SKILL: String = "No description."`

State:
- L105 `scrim: ColorRect` — The dimmed backdrop, exposed so a test can click the real thing to dismiss the panel.
- L109 `_panel: PanelContainer`
- L110 `_title_label: Label`
- L111 `_portrait: TextureRect`
- L112 `_close_button: Button`
- L113 `_tab_row: HBoxContainer`
- L114 `_pill_row: HBoxContainer`
- L115 `_readout_row: HBoxContainer`
- L116 `_hp_label: Label`
- L117 `_shield_label: Label`
- L118 `_moxie_label: Label`
- L119 `_status_grid: GridContainer`
- L120 `_status_empty: Label`
- L121 `_chip_row: HBoxContainer`
- L122 `_detail_scroll: ScrollContainer`
- L123 `_detail_body: RichTextLabel`
- L124 `_unit_pills: Array[Button] = []`
- L125 `_side_tabs_list: Array[Button] = []`
- L126 `_slot_chips: Array[Button] = []`
- L128 `_card_catalog: CardIconCatalog`
- L129 `_status_catalog: StatusIconCatalog`
- L130 `_tooltip_catalog: TooltipIconCatalog`
- L131 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`
- L133 `_allies: Array[Unit] = []`
- L134 `_enemies: Array[Unit] = []`
- L135 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L136 `_state: GameState`
- L137 `_intents: Array[EnemyIntent] = []`
- L138 `_kit: Array[Dictionary] = []`
- L140 `_side: String = SIDE_ALLIES`
- L141 `_selected: Unit`
- L142 `_slot: String = SLOT_SKILL_1`
- L143 `_detail_open: bool = true`
- L144 `_docked_left: bool = true`
- L145 `_fade_tween: Tween`

Public API:
- L167-175 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L179-202 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Opens on `target`, with its side, the default skill slot and a docked half.
- L206-237 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Redraws every row from the latest board without changing the side or the open skill.
- L241-247 `close_panel() -> void` — Hides the panel and tells its owner, so whatever opened it can catch up.
- L251-252 `is_open() -> bool` — True while the panel is on screen.
- L256-257 `current_side() -> String` — The row the panel is reading: SIDE_ALLIES or SIDE_ENEMIES.
- L261-262 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L266-267 `selected_slot() -> String` — The skill slot on screen: SLOT_SKILL_1, SLOT_SKILL_2 or SLOT_ULTIMATE.
- L271-272 `detail_is_open() -> bool` — True while the detail block under the chips is showing a skill's prose.
- L276-281 `detail_rect() -> Rect2` — The open detail block in canvas space, so the owner can dock a card beside it.
- L285-286 `slot_chips() -> Array[Button]` — The three skill chips, in draw order.
- L290-291 `unit_pills() -> Array[Button]` — The unit pills of the row on screen, in draw order.
- L295-296 `side_tabs() -> Array[Button]` — The two side tabs, Allies first.
- L300-310 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L149-154 `_init`
- L157-162 `_ready`
- L314-340 `_build_layout`
- L343-370 `_build_header`
- L373-380 `_build_tabs`
- L383-392 `_make_tab`
- L395-399 `_build_pills`
- L402-411 `_build_readout`
- L414-424 `_build_status`
- L427-431 `_build_chips`
- L434-456 `_build_detail`
- L459-467 `_render_all`
- L470-477 `_render_header`
- L480-487 `_portrait_for`
- L490-497 `_render_tabs`
- L500-506 `_style_tabs`
- L509-531 `_render_pills`
- L534-543 `_render_readout`
- L546-551 `_render_statuses`
- L554-576 `_render_chips`
- L579-603 `_render_detail`
- L604-605 `_units_on_side`
- L608-614 `_living_units`
- L617-633 `_default_slot`
- L636-640 `_intent_for`
- L643-647 `_entry_for_slot`
- L650-655 `_skill_header`
- L658-661 `_chip_label`
- L664-671 `_bonus_label`
- L674-677 `_name_of`
- L680-683 `_linked`
- L686-688 `_keywords_active`
- L691-692 `_ink`
- L695-707 `_chip_box`
- L710-721 `_style_chip`
- L724-735 `_fit_to_viewport`
- L738-747 `_animate_in`
- L750-753 `_kill_tween`
- L756-757 `_copy`
- L760-767 `_to_int`
- L770-775 `_make_label`
- L778-788 `_panel_box`
- L793-796 `_on_scrim_gui_input`
- L799-813 `_on_tab_pressed`
- L816-822 `_on_pill_pressed`
- L825-833 `_on_chip_pressed`
- L836-840 `_on_detail_meta_clicked`

Uses: AccessibilityProfile, CardIconCatalog, DebugMenuPopup, EnemyIntent, FeatureFlags, GameState, HudOptionsChrome, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd
Loads: —

