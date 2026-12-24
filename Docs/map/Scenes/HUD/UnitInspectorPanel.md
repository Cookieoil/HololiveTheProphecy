<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`901` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L876 `class DirectionalBeak extends ` (members are not indexed)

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
- L48 `RAIL_CLEARANCE: float = 88.0` — The Moxie orb rail sits on the screen edge and its ally orbs are clickable (the free Ultimate), so the frame stops short of it: inspecting a unit never disables…
- L51 `ANCHOR_GAP: float = 16.0` — Space between the unit's face and the frame. Wider than the beak, so the beak still lands in the gap rather than on the unit it points at.
- L52 `BEAK_WIDTH: float = 9.0`
- L53 `BEAK_HALF_HEIGHT: float = 9.0`
- L55 `BEAK_CORNER_MARGIN: float = 16.0` — The beak tip never reaches the frame's rounded corners.
- L56 `ROW_SEPARATION: int = 8`
- L57 `SECTION_SEPARATION: int = 10`
- L58 `FADE_TIME: float = 0.12`
- L60 `PORTRAIT_SIZE: float = 56.0`
- L61 `STATUS_ICON_SIZE: float = 16.0`
- L62 `TITLE_FONT_SIZE: int = 16`
- L63 `MUTED_FONT_SIZE: int = 12`
- L65 `BODY_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L66 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L68 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L69 `SOURCE_TITLE: String = "UNIT"`
- L70 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L71 `SOURCE_ULTIMATE: String = "Ultimate"`
- L72 `KEY_SLOT_SKILL: String = "ui.unit_inspector.slot.skill"`
- L73 `SOURCE_SLOT_SKILL: String = "Skill %d"`
- L75 `KEY_ULT_PILL: String = "ui.unit_inspector.pill.ult"` — The Ultimate's slot badge, the third pill in the same rhythm as the hand's ODD and EVEN.
- L76 `SOURCE_ULT_PILL: String = "ULT"`
- L77 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L78 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L79 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L80 `SOURCE_THIS_TURN: String = "This turn"`
- L81 `KEY_READY: String = "ui.unit_inspector.ready"`
- L82 `SOURCE_READY: String = "Ready"`
- L83 `KEY_CLOSE: String = "ui.inventory.close"`
- L84 `SOURCE_CLOSE: String = "Close"`
- L85 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L86 `SOURCE_MERGED: String = "Merged"`
- L87 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L88 `SOURCE_NO_SKILL: String = "No description."`

State:
- L93 `_panel: PanelContainer`
- L94 `_column: VBoxContainer`
- L95 `_top_accent: Panel`
- L96 `_beak: DirectionalBeak`
- L97 `_portrait_frame: PanelContainer`
- L98 `_portrait: TextureRect`
- L99 `_name_label: Label`
- L100 `_close_button: Button`
- L101 `_vitals: UnitInspectorVitals`
- L102 `_statuses_margin: MarginContainer`
- L103 `_statuses_row: HFlowContainer`
- L104 `_skills_box: VBoxContainer`
- L106 `_card_catalog: CardIconCatalog`
- L107 `_status_catalog: StatusIconCatalog`
- L108 `_tooltip_catalog: TooltipIconCatalog`
- L110 `_allies: Array[Unit] = []`
- L111 `_enemies: Array[Unit] = []`
- L112 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L113 `_state: GameState`
- L114 `_intents: Array[EnemyIntent] = []`
- L115 `_kit: Array[Dictionary] = []`
- L116 `_slot_bodies: Dictionary[String, String] = {}`
- L117 `_slot_bonuses: Dictionary[String, String] = {}`
- L118 `_card_texts: Array[RichTextLabel] = []`
- L120 `_selected: Unit`
- L121 `_anchor_rect: Rect2 = Rect2()`
- L122 `_placed_right: bool = true`
- L123 `_fade_tween: Tween`
- L124 `_fitting: bool = false`

Public API:
- L148-155 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L160-185 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L190-210 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L214-219 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L223-224 `is_open() -> bool` — True while the frame is on screen.
- L229-230 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L234-235 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L239-240 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L244-245 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L249-254 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L258-259 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L263-264 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L268-269 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L273-274 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L278-279 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L283-292 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L129-134 `_init`
- L137-142 `_ready`
- L297-322 `_build_layout`
- L325-378 `_build_header`
- L381-395 `_build_statuses`
- L398-404 `_build_skills`
- L407-412 `_render_all`
- L415-423 `_render_header`
- L426-438 `_render_statuses`
- L441-471 `_make_status_chip`
- L474-491 `_render_skills`
- L494-531 `_make_skill_row`
- L535-542 `_parity_tag`
- L545-548 `_slot_ink`
- L551-554 `_ultimate_ready`
- L557-565 `_card_body`
- L568-571 `_intent_data`
- L574-575 `_intended_body`
- L578-579 `_card_subtitle`
- L582-591 `_card_bonus`
- L594-602 `_bonus_line`
- L606-620 `_intent_slot`
- L623-627 `_intent_for`
- L630-635 `_skill_header`
- L638-645 `_bonus_label`
- L648-654 `_strip_prefix`
- L657-660 `_status_title`
- L663-666 `_name_of`
- L670-683 `_unbracketed`
- L686-689 `_linked`
- L692-694 `_keywords_active`
- L697-698 `_body_color`
- L702-707 `_keyword_anchor`
- L710-713 `_plain`
- L716-717 `_ink`
- L720-737 `_fit_to_viewport`
- L740-744 `_frame_width`
- L748-767 `_placement`
- L771-774 `_side_x`
- L777-778 `_covers_anchor`
- L781-785 `_place_accent`
- L788-805 `_place_beak`
- L809-819 `_desired_height`
- L822-831 `_animate_in`
- L834-837 `_kill_fade_tween`
- L840-841 `_copy`
- L844-851 `_to_int`
- L856-860 `_on_detail_meta_clicked`
- L863-870 `_on_detail_meta_hover`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Tools/SnapshotRunner.gd
Loads: —

