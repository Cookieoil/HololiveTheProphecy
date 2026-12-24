<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`891` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L866 `class DirectionalBeak extends ` (members are not indexed)

Signals:
- L19 `closed` — The frame closed itself (its close button).
- L21 `keyword_clicked(keyword_id: String, detail_rect: Rect2)` — A linked term inside a skill card was clicked; the rect is in canvas space.
- L23 `selection_changed` — The inspected unit changed, so a card docked beside the frame is stale.

Constants:
- L27 `SLOT_SKILL_1: String = "skill_1"`
- L28 `SLOT_SKILL_2: String = "skill_2"`
- L29 `SLOT_ULTIMATE: String = "ultimate"`
- L31 `PANEL_WIDTH: float = 368.0`
- L32 `PANEL_MAX_HEIGHT: float = 480.0`
- L33 `PANEL_MIN_HEIGHT: float = 96.0`
- L35 `TOP_BAR_CLEARANCE: float = 76.0` — The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
- L37 `HAND_BAR_CLEARANCE: float = 207.0` — The hand strip is 195 px tall, plus the 12 px screen margin under it.
- L38 `SCREEN_MARGIN: float = 12.0`
- L40 `FRAME_INSET: float` — The panel's own border and padding, added on top of the blocks it carries.
- L44 `RAIL_CLEARANCE: float = 88.0` — The Moxie orb rail sits on the screen edge and its ally orbs are clickable (the free Ultimate), so the frame stops short of it: inspecting a unit never disables…
- L47 `ANCHOR_GAP: float = 16.0` — Space between the unit's face and the frame. Wider than the beak, so the beak still lands in the gap rather than on the unit it points at.
- L48 `BEAK_WIDTH: float = 9.0`
- L49 `BEAK_HALF_HEIGHT: float = 9.0`
- L51 `BEAK_CORNER_MARGIN: float = 16.0` — The beak tip never reaches the frame's rounded corners.
- L52 `ROW_SEPARATION: int = 8`
- L53 `SECTION_SEPARATION: int = 10`
- L54 `FADE_TIME: float = 0.12`
- L56 `PORTRAIT_SIZE: float = 56.0`
- L57 `STATUS_ICON_SIZE: float = 16.0`
- L58 `TITLE_FONT_SIZE: int = 16`
- L59 `MUTED_FONT_SIZE: int = 12`
- L61 `BODY_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L62 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L64 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L65 `SOURCE_TITLE: String = "UNIT"`
- L66 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L67 `SOURCE_ULTIMATE: String = "Ultimate"`
- L68 `KEY_SLOT_SKILL: String = "ui.unit_inspector.slot.skill"`
- L69 `SOURCE_SLOT_SKILL: String = "Skill %d"`
- L71 `KEY_ULT_PILL: String = "ui.unit_inspector.pill.ult"` — The Ultimate's slot badge, the third pill in the same rhythm as the hand's ODD and EVEN.
- L72 `SOURCE_ULT_PILL: String = "ULT"`
- L73 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L74 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L75 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L76 `SOURCE_THIS_TURN: String = "This turn"`
- L77 `KEY_READY: String = "ui.unit_inspector.ready"`
- L78 `SOURCE_READY: String = "Ready"`
- L79 `KEY_CLOSE: String = "ui.inventory.close"`
- L80 `SOURCE_CLOSE: String = "Close"`
- L81 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L82 `SOURCE_MERGED: String = "Merged"`
- L83 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L84 `SOURCE_NO_SKILL: String = "No description."`

State:
- L89 `_panel: PanelContainer`
- L90 `_column: VBoxContainer`
- L91 `_top_accent: Panel`
- L92 `_beak: DirectionalBeak`
- L93 `_portrait_frame: PanelContainer`
- L94 `_portrait: TextureRect`
- L95 `_name_label: Label`
- L96 `_close_button: Button`
- L97 `_vitals: UnitInspectorVitals`
- L98 `_statuses_margin: MarginContainer`
- L99 `_statuses_row: HFlowContainer`
- L100 `_skills_box: VBoxContainer`
- L102 `_card_catalog: CardIconCatalog`
- L103 `_status_catalog: StatusIconCatalog`
- L104 `_tooltip_catalog: TooltipIconCatalog`
- L106 `_allies: Array[Unit] = []`
- L107 `_enemies: Array[Unit] = []`
- L108 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L109 `_state: GameState`
- L110 `_intents: Array[EnemyIntent] = []`
- L111 `_kit: Array[Dictionary] = []`
- L112 `_slot_bodies: Dictionary[String, String] = {}`
- L113 `_slot_bonuses: Dictionary[String, String] = {}`
- L114 `_card_texts: Array[RichTextLabel] = []`
- L116 `_selected: Unit`
- L117 `_anchor_rect: Rect2 = Rect2()`
- L118 `_placed_right: bool = true`
- L119 `_fade_tween: Tween`
- L120 `_fitting: bool = false`

Public API:
- L144-151 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L156-181 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L186-206 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L210-215 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L219-220 `is_open() -> bool` — True while the frame is on screen.
- L225-226 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L230-231 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L235-236 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L240-241 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L245-250 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L254-255 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L259-260 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L264-265 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L269-270 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L274-275 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L279-288 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L125-130 `_init`
- L133-138 `_ready`
- L293-318 `_build_layout`
- L321-374 `_build_header`
- L377-391 `_build_statuses`
- L394-400 `_build_skills`
- L403-408 `_render_all`
- L411-419 `_render_header`
- L422-434 `_render_statuses`
- L437-467 `_make_status_chip`
- L470-487 `_render_skills`
- L490-525 `_make_skill_row`
- L529-536 `_parity_tag`
- L539-542 `_slot_ink`
- L545-548 `_ultimate_ready`
- L551-559 `_card_body`
- L562-566 `_intended_body`
- L569-575 `_card_subtitle`
- L578-587 `_card_bonus`
- L590-598 `_bonus_line`
- L602-616 `_intent_slot`
- L619-623 `_intent_for`
- L626-631 `_skill_header`
- L634-641 `_bonus_label`
- L644-650 `_strip_prefix`
- L653-656 `_status_title`
- L659-662 `_name_of`
- L666-679 `_unbracketed`
- L682-685 `_linked`
- L688-690 `_keywords_active`
- L693-694 `_body_color`
- L697-698 `_detail_labels`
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

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Tools/SnapshotRunner.gd
Loads: —

