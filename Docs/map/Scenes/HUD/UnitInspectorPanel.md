<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`842` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L817 `class DirectionalBeak extends ` (members are not indexed)

Signals:
- L19 `closed` — The frame closed itself (its close button).
- L21 `keyword_clicked(keyword_id: String, detail_rect: Rect2)` — A linked term inside a skill card was clicked; the rect is in canvas space.
- L23 `keyword_hover_started(keyword_id: String, detail_rect: Rect2)` — The pointer landed on a linked term, so its card can be peeked without a click.
- L25 `keyword_hover_ended(keyword_id: String)` — The pointer left that term.
- L27 `selection_changed` — The inspected unit changed, so a card docked beside the frame is stale.

Constants:
- L31 `SLOT_SKILL_1: String = "skill_1"`
- L32 `SLOT_SKILL_2: String = "skill_2"`
- L33 `SLOT_ULTIMATE: String = "ultimate"`
- L35 `PANEL_WIDTH: float = 368.0`
- L36 `PANEL_MAX_HEIGHT: float = 480.0`
- L37 `PANEL_MIN_HEIGHT: float = 96.0`
- L39 `TOP_BAR_CLEARANCE: float = 76.0` — The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
- L41 `HAND_BAR_CLEARANCE: float = 207.0` — The hand strip is 195 px tall, plus the 12 px screen margin under it.
- L42 `SCREEN_MARGIN: float = 12.0`
- L44 `FRAME_INSET: float` — The panel's own border and padding, added on top of the blocks it carries.
- L47 `RAIL_CLEARANCE: float = 88.0` — The Moxie orb rail sits on the screen edge and its ally orbs are clickable (the free Ultimate), so the frame stops short of it: inspecting a unit never disables…
- L50 `ANCHOR_GAP: float = 16.0` — Space between the unit's face and the frame. Wider than the beak, so the beak still lands in the gap rather than on the unit it points at.
- L51 `BEAK_WIDTH: float = 9.0`
- L52 `BEAK_HALF_HEIGHT: float = 9.0`
- L54 `BEAK_CORNER_MARGIN: float = 16.0` — The beak tip never reaches the frame's rounded corners.
- L55 `ROW_SEPARATION: int = 8`
- L56 `SECTION_SEPARATION: int = 10`
- L57 `FADE_TIME: float = 0.12`
- L58 `PADDING: int = 16`
- L59 `BORDER_WIDTH: int = 1`
- L60 `ACCENT_HEIGHT: float = 3.0`
- L61 `ROW_TEXT_INSET: float = 20.0`
- L62 `CLOSE_GLYPH_HALF_EXTENT: float = 3.0`
- L63 `CLOSE_GLYPH_STROKE: float = 1.5`
- L65 `PORTRAIT_SIZE: float = 56.0`
- L66 `STATUS_ICON_SIZE: float = 16.0`
- L67 `TITLE_FONT_SIZE: int = 16`
- L68 `MUTED_FONT_SIZE: int = 12`
- L70 `PANEL_BG: Color = Color(0.078, 0.072, 0.102, 0.97)`
- L71 `PANEL_RIM: Color = Color(1, 1, 1, 0.13)`
- L72 `TITLE_COLOR: Color = Color(0.96, 0.97, 1)`
- L73 `SECTION_COLOR: Color = Color(0.66, 0.74, 0.88)`
- L74 `MUTED_COLOR: Color = Color(0.62, 0.68, 0.79)`
- L75 `THIS_TURN_INK: Color = Color(1, 0.78, 0.36)`
- L76 `ULTIMATE_INK: Color = Color(0.84, 0.72, 1)`
- L77 `SHIELD_INK: Color = Color(0.52, 0.76, 1)`
- L78 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L79 `BODY_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L80 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L82 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L83 `SOURCE_TITLE: String = "UNIT"`
- L84 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L85 `SOURCE_ULTIMATE: String = "Ultimate"`
- L86 `KEY_SLOT_SKILL: String = "ui.unit_inspector.slot.skill"`
- L87 `SOURCE_SLOT_SKILL: String = "Skill %d"`
- L89 `KEY_ULT_PILL: String = "ui.unit_inspector.pill.ult"` — The Ultimate's slot badge, the third pill in the same rhythm as the hand's ODD and EVEN.
- L90 `SOURCE_ULT_PILL: String = "ULT"`
- L91 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L92 `SOURCE_THIS_TURN: String = "This turn"`
- L93 `KEY_READY: String = "ui.unit_inspector.ready"`
- L94 `SOURCE_READY: String = "Ready"`
- L95 `KEY_CLOSE: String = "ui.inventory.close"`
- L96 `SOURCE_CLOSE: String = "Close"`
- L97 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L98 `SOURCE_MERGED: String = "Merged"`
- L99 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L100 `SOURCE_NO_SKILL: String = "No description."`

Onready:
- L130 `_panel: PanelContainer`
- L131 `_column: VBoxContainer`
- L132 `_top_accent: Panel`
- L133 `_portrait: TextureRect`
- L134 `_name_label: Label`
- L135 `_close_button: Button`
- L136 `_vitals: UnitInspectorVitals`
- L137 `_statuses_margin: MarginContainer`
- L138 `_statuses_row: HFlowContainer`
- L139 `_skills_box: VBoxContainer`

State:
- L105 `_beak: DirectionalBeak`
- L107 `_card_catalog: CardIconCatalog`
- L108 `_status_catalog: StatusIconCatalog`
- L109 `_tooltip_catalog: TooltipIconCatalog`
- L111 `_allies: Array[Unit] = []`
- L112 `_enemies: Array[Unit] = []`
- L113 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L114 `_state: GameState`
- L115 `_intents: Array[EnemyIntent] = []`
- L116 `_kit: Array[Dictionary] = []`
- L117 `_slot_bodies: Dictionary[String, String] = {}`
- L118 `_slot_bonuses: Dictionary[String, String] = {}`
- L119 `_card_texts: Array[RichTextLabel] = []`
- L121 `_selected: Unit`
- L122 `_anchor_rect: Rect2 = Rect2()`
- L123 `_placed_right: bool = true`
- L124 `_fade_tween: Tween`
- L125 `_fitting: bool = false`

Public API:
- L164-169 `static styled_label(font_size: int, color: Color) -> Label` — A bare label the caller sizes and tints, never the theme, so a caption matches the card it sits in rather than the global default.
- L173-180 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L185-210 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L215-235 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L239-244 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L248-249 `is_open() -> bool` — True while the frame is on screen.
- L254-255 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L259-260 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L264-265 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L269-270 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L274-279 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L283-284 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L288-289 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L293-294 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L298-299 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L303-304 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L308-317 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L144-157 `_ready`
- L322-329 `_portrait_of`
- L332-337 `_render_all`
- L340-346 `_render_header`
- L349-361 `_render_statuses`
- L364-395 `_make_status_chip`
- L398-415 `_render_skills`
- L418-453 `_make_skill_row`
- L457-464 `_parity_tag`
- L467-470 `_slot_ink`
- L473-476 `_slot_pill`
- L479-482 `_ultimate_ready`
- L485-493 `_card_body`
- L496-499 `_intent_data`
- L502-503 `_intended_body`
- L506-507 `_card_subtitle`
- L510-522 `_card_bonus`
- L525-533 `_bonus_line`
- L537-551 `_intent_slot`
- L554-558 `_intent_for`
- L561-566 `_skill_header`
- L569-570 `_bonus_label`
- L573-579 `_strip_prefix`
- L582-585 `_status_title`
- L588-591 `_name_of`
- L595-608 `_unbracketed`
- L611-614 `_linked`
- L617-619 `_keywords_active`
- L622-623 `_body_color`
- L627-632 `_keyword_anchor`
- L635-638 `_plain`
- L641-642 `_ink`
- L645-662 `_fit_to_viewport`
- L665-669 `_frame_width`
- L673-692 `_placement`
- L696-699 `_side_x`
- L702-703 `_covers_anchor`
- L706-710 `_place_accent`
- L713-730 `_place_beak`
- L734-744 `_desired_height`
- L747-756 `_animate_in`
- L759-762 `_kill_fade_tween`
- L765-766 `_copy`
- L769-776 `_to_int`
- L781-794 `_on_close_button_draw`
- L797-801 `_on_detail_meta_clicked`
- L804-811 `_on_detail_meta_hover`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, HudTooltipOverlay, KeywordGlossary, KitProseFormatter, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/UnitInspectorSkillRow.gd, Scenes/HUD/UnitInspectorVitals.gd, Tools/SnapshotRunner.gd
Loads: —

