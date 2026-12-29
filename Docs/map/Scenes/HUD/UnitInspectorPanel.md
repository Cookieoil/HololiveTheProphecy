<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`823` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L798 `class DirectionalBeak extends ` (members are not indexed)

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
- L63 `PORTRAIT_SIZE: float = 56.0`
- L64 `STATUS_ICON_SIZE: float = 16.0`
- L65 `TITLE_FONT_SIZE: int = 16`
- L66 `MUTED_FONT_SIZE: int = 12`
- L68 `PANEL_BG: Color = Color(0.078, 0.072, 0.102, 0.97)`
- L69 `PANEL_RIM: Color = Color(1, 1, 1, 0.13)`
- L70 `TITLE_COLOR: Color = Color(0.96, 0.97, 1)`
- L71 `SECTION_COLOR: Color = Color(0.66, 0.74, 0.88)`
- L72 `MUTED_COLOR: Color = Color(0.62, 0.68, 0.79)`
- L73 `THIS_TURN_INK: Color = Color(1, 0.78, 0.36)`
- L74 `ULTIMATE_INK: Color = Color(0.84, 0.72, 1)`
- L75 `SHIELD_INK: Color = Color(0.52, 0.76, 1)`
- L76 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L77 `BODY_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L78 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L80 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L81 `SOURCE_TITLE: String = "UNIT"`
- L82 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L83 `SOURCE_ULTIMATE: String = "Ultimate"`
- L84 `KEY_SLOT_SKILL: String = "ui.unit_inspector.slot.skill"`
- L85 `SOURCE_SLOT_SKILL: String = "Skill %d"`
- L87 `KEY_ULT_PILL: String = "ui.unit_inspector.pill.ult"` — The Ultimate's slot badge, the third pill in the same rhythm as the hand's ODD and EVEN.
- L88 `SOURCE_ULT_PILL: String = "ULT"`
- L89 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L90 `SOURCE_THIS_TURN: String = "This turn"`
- L91 `KEY_READY: String = "ui.unit_inspector.ready"`
- L92 `SOURCE_READY: String = "Ready"`
- L93 `KEY_CLOSE: String = "ui.inventory.close"`
- L94 `SOURCE_CLOSE: String = "Close"`
- L95 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L96 `SOURCE_MERGED: String = "Merged"`
- L97 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L98 `SOURCE_NO_SKILL: String = "No description."`

Onready:
- L128 `_panel: PanelContainer`
- L129 `_column: VBoxContainer`
- L130 `_top_accent: Panel`
- L131 `_portrait: TextureRect`
- L132 `_name_label: Label`
- L133 `_close_button: Button`
- L134 `_vitals: UnitInspectorVitals`
- L135 `_statuses_margin: MarginContainer`
- L136 `_statuses_row: HFlowContainer`
- L137 `_skills_box: VBoxContainer`

State:
- L103 `_beak: DirectionalBeak`
- L105 `_card_catalog: CardIconCatalog`
- L106 `_status_catalog: StatusIconCatalog`
- L107 `_tooltip_catalog: TooltipIconCatalog`
- L109 `_allies: Array[Unit] = []`
- L110 `_enemies: Array[Unit] = []`
- L111 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L112 `_state: GameState`
- L113 `_intents: Array[EnemyIntent] = []`
- L114 `_kit: Array[Dictionary] = []`
- L115 `_slot_bodies: Dictionary[String, String] = {}`
- L116 `_slot_bonuses: Dictionary[String, String] = {}`
- L117 `_card_texts: Array[RichTextLabel] = []`
- L119 `_selected: Unit`
- L120 `_anchor_rect: Rect2 = Rect2()`
- L121 `_placed_right: bool = true`
- L122 `_fade_tween: Tween`
- L123 `_fitting: bool = false`

Public API:
- L161-166 `static styled_label(font_size: int, color: Color) -> Label` — A bare label the caller sizes and tints, never the theme, so a caption matches the card it sits in rather than the global default.
- L170-177 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L182-207 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L212-232 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L236-241 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L245-246 `is_open() -> bool` — True while the frame is on screen.
- L251-252 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L256-257 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L261-262 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L266-267 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L271-276 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L280-281 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L285-286 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L290-291 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L295-296 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L300-301 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L305-314 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L142-154 `_ready`
- L319-326 `_portrait_of`
- L329-334 `_render_all`
- L337-343 `_render_header`
- L346-358 `_render_statuses`
- L361-392 `_make_status_chip`
- L395-412 `_render_skills`
- L415-450 `_make_skill_row`
- L454-461 `_parity_tag`
- L464-467 `_slot_ink`
- L470-473 `_slot_pill`
- L476-479 `_ultimate_ready`
- L482-490 `_card_body`
- L493-496 `_intent_data`
- L499-500 `_intended_body`
- L503-504 `_card_subtitle`
- L507-519 `_card_bonus`
- L522-530 `_bonus_line`
- L534-548 `_intent_slot`
- L551-555 `_intent_for`
- L558-563 `_skill_header`
- L566-567 `_bonus_label`
- L570-576 `_strip_prefix`
- L579-582 `_status_title`
- L585-588 `_name_of`
- L592-605 `_unbracketed`
- L608-611 `_linked`
- L614-616 `_keywords_active`
- L619-620 `_body_color`
- L624-629 `_keyword_anchor`
- L632-635 `_plain`
- L638-639 `_ink`
- L642-659 `_fit_to_viewport`
- L662-666 `_frame_width`
- L670-689 `_placement`
- L693-696 `_side_x`
- L699-700 `_covers_anchor`
- L703-707 `_place_accent`
- L710-727 `_place_beak`
- L731-741 `_desired_height`
- L744-753 `_animate_in`
- L756-759 `_kill_fade_tween`
- L762-763 `_copy`
- L766-773 `_to_int`
- L778-782 `_on_detail_meta_clicked`
- L785-792 `_on_detail_meta_hover`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, HudTooltipOverlay, KeywordGlossary, KitProseFormatter, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/UnitInspectorSkillRow.gd, Scenes/HUD/UnitInspectorVitals.gd, Tools/SnapshotRunner.gd
Loads: —

