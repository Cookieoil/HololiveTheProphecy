<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`794` lines · [back to the map](../../../CODEBASE_MAP.md)

> The docked unit frame: one panel for either row, one skill at a time. A frame rather than a page. The portrait, the HP bar and the Moxie pips share one header b…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L22 `closed` — The panel closed itself (its close button or a click on the scrim).
- L24 `keyword_clicked(keyword_id: String, detail_rect: Rect2)` — A linked term inside the open detail block was clicked; the rect is in canvas space.
- L26 `selection_changed` — The inspected unit, its row or its open skill changed, so a docked card is stale.

Constants:
- L30 `SIDE_ALLIES: String = "allies"`
- L31 `SIDE_ENEMIES: String = "enemies"`
- L32 `SLOT_SKILL_1: String = "skill_1"`
- L33 `SLOT_SKILL_2: String = "skill_2"`
- L34 `SLOT_ULTIMATE: String = "ultimate"`
- L36 `PANEL_WIDTH: float = 392.0`
- L37 `PANEL_MAX_HEIGHT: float = 480.0`
- L38 `PANEL_MIN_HEIGHT: float = 300.0`
- L40 `TOP_BAR_CLEARANCE: float = 76.0` — The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
- L42 `HAND_BAR_CLEARANCE: float = 207.0` — The hand strip is 195 px tall, plus the 12 px screen margin under it.
- L43 `SCREEN_MARGIN: float = 12.0`
- L44 `ROW_SEPARATION: int = 6`
- L46 `SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.18)` — A light scrim: the hand behind it has to stay readable while a unit is inspected.
- L47 `FADE_TIME: float = 0.12`
- L48 `SLIDE_TIME: float = 0.16`
- L49 `SLOT_CHIP_MIN_HEIGHT: float = 30.0`
- L50 `SLOT_CHIP_SEPARATION: int = 6`
- L51 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)`
- L52 `PORTRAIT_SIZE: float = 44.0`
- L53 `STATUS_COLUMNS: int = 6`
- L54 `DETAIL_MIN_HEIGHT: float = 96.0`
- L56 `TITLE_COLOR: Color = UnitInspectorChrome.TITLE_COLOR`
- L57 `SECTION_COLOR: Color = UnitInspectorChrome.SECTION_COLOR`
- L58 `ALLY_INK: Color = UnitInspectorChrome.ALLY_INK`
- L59 `ENEMY_INK: Color = UnitInspectorChrome.ENEMY_INK`
- L60 `THIS_TURN_INK: Color = UnitInspectorChrome.THIS_TURN_INK`
- L61 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L62 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L64 `TITLE_FONT_SIZE: int = 14`
- L65 `BODY_FONT_SIZE: int = 13`
- L66 `MUTED_FONT_SIZE: int = 12`
- L67 `CHIP_FONT_SIZE: int = 12`
- L69 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L70 `SOURCE_TITLE: String = "UNIT"`
- L71 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L72 `SOURCE_ULTIMATE: String = "Ultimate"`
- L73 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L74 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L75 `KEY_STATUS_NONE: String = "ui.unit_inspector.status.none"`
- L76 `SOURCE_STATUS_NONE: String = "No statuses"`
- L77 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L78 `SOURCE_THIS_TURN: String = "This turn"`
- L79 `KEY_ALLIES: String = "ui.inventory.scope.allies"`
- L80 `SOURCE_ALLIES: String = "Allies"`
- L81 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L82 `SOURCE_ENEMIES: String = "Enemies"`
- L83 `KEY_CLOSE: String = "ui.inventory.close"`
- L84 `SOURCE_CLOSE: String = "Close"`
- L85 `KEY_SKILL_HEADER: String = "ui.skill.header"`
- L86 `SOURCE_SKILL_HEADER: String = "Skill %d (%s)"`
- L87 `KEY_ODD: String = "ui.skill.parity.odd"`
- L88 `SOURCE_ODD: String = "Odd"`
- L89 `KEY_EVEN: String = "ui.skill.parity.even"`
- L90 `SOURCE_EVEN: String = "Even"`
- L91 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L92 `SOURCE_MERGED: String = "Merged"`
- L93 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L94 `SOURCE_NO_SKILL: String = "No description."`

State:
- L100 `scrim: ColorRect` — The dimmed backdrop the frame draws over the board: paint only, it takes no pointer.
- L104 `_panel: PanelContainer`
- L105 `_portrait: TextureRect`
- L106 `_name_label: Label`
- L107 `_side_label: Label`
- L108 `_close_button: Button`
- L109 `_roster: UnitInspectorRoster`
- L110 `_vitals: UnitInspectorVitals`
- L111 `_status_grid: GridContainer`
- L112 `_status_empty: Label`
- L113 `_chip_row: HBoxContainer`
- L114 `_intent_label: Label`
- L115 `_detail_scroll: ScrollContainer`
- L116 `_detail_body: RichTextLabel`
- L117 `_slot_chips: Array[Button] = []`
- L119 `_card_catalog: CardIconCatalog`
- L120 `_status_catalog: StatusIconCatalog`
- L121 `_tooltip_catalog: TooltipIconCatalog`
- L122 `_status_strip: UnitStatusStrip = UnitStatusStrip.new()`
- L124 `_allies: Array[Unit] = []`
- L125 `_enemies: Array[Unit] = []`
- L126 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L127 `_state: GameState`
- L128 `_intents: Array[EnemyIntent] = []`
- L129 `_kit: Array[Dictionary] = []`
- L131 `_side: String = SIDE_ALLIES`
- L132 `_selected: Unit`
- L133 `_slot: String = SLOT_SKILL_1`
- L134 `_dock_right: bool = true`
- L135 `_fade_tween: Tween`
- L136 `_slide_tween: Tween`

Public API:
- L160-168 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L172-194 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Opens on `target`, on the side of `target`'s own row and at its default skill.
- L198-227 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Redraws every row from the latest board without changing the side or the open skill.
- L231-237 `close_panel() -> void` — Hides the panel and tells its owner, so whatever opened it can catch up.
- L241-242 `is_open() -> bool` — True while the panel is on screen.
- L246-247 `current_side() -> String` — The row the panel is reading: SIDE_ALLIES or SIDE_ENEMIES.
- L251-252 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L256-257 `selected_slot() -> String` — The skill slot on screen: SLOT_SKILL_1, SLOT_SKILL_2 or SLOT_ULTIMATE.
- L261-262 `detail_is_open() -> bool` — True while the detail block under the chips is showing a skill's prose.
- L266-267 `docked_right() -> bool` — True while the frame is docked against the right edge, which is the ally row's side.
- L271-276 `detail_rect() -> Rect2` — The open detail block in canvas space, so the owner can dock a card beside it.
- L280-285 `panel_edge_rect() -> Rect2` — The open detail block widened to the frame's own edge, so a docked card clears the border.
- L289-290 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L294-295 `intent_slot() -> String` — The slot the inspected enemy's rolled intent names this turn, or "" for an ally.
- L299-300 `slot_chips() -> Array[Button]` — The three skill chips, in draw order.
- L304-305 `unit_pills() -> Array[Button]` — The portrait tiles of the row on screen, in draw order.
- L309-310 `side_tabs() -> Array[Button]` — The two side tabs, Allies first.
- L314-324 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L141-146 `_init`
- L149-154 `_ready`
- L329-354 `_build_layout`
- L357-399 `_build_header`
- L402-406 `_build_roster`
- L409-411 `_build_vitals`
- L414-424 `_build_status`
- L427-436 `_build_chips`
- L439-461 `_build_detail`
- L464-473 `_render_all`
- L476-487 `_render_header`
- L490-495 `_render_statuses`
- L498-525 `_render_chips`
- L528-535 `_render_intent`
- L538-567 `_render_detail`
- L570-571 `_units_on_side`
- L574-580 `_living_units`
- L583-595 `_default_slot`
- L598-612 `_intent_slot`
- L615-619 `_intent_for`
- L622-626 `_entry_for_slot`
- L629-634 `_skill_header`
- L637-640 `_chip_label`
- L643-650 `_bonus_label`
- L653-656 `_name_of`
- L659-662 `_linked`
- L665-667 `_keywords_active`
- L670-671 `_ink`
- L674-687 `_fit_to_viewport`
- L690-703 `_seat_x`
- L706-715 `_animate_in`
- L718-721 `_kill_fade_tween`
- L724-727 `_kill_slide_tween`
- L730-732 `_kill_tweens`
- L735-736 `_copy`
- L739-746 `_to_int`
- L751-765 `_on_side_chosen`
- L768-776 `_on_unit_chosen`
- L779-785 `_on_chip_pressed`
- L788-792 `_on_detail_meta_clicked`

Uses: AccessibilityProfile, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorRoster, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd
Loads: —

