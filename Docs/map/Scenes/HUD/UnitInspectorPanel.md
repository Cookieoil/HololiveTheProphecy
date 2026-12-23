<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`862` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L837 `class DirectionalBeak extends ` (members are not indexed)

Signals:
- L19 `closed` — The frame closed itself (its close button).
- L21 `keyword_clicked(keyword_id: String, detail_rect: Rect2)` — A linked term inside a skill card was clicked; the rect is in canvas space.
- L23 `selection_changed` — The inspected unit changed, so a card docked beside the frame is stale.

Constants:
- L27 `SLOT_SKILL_1: String = "skill_1"`
- L28 `SLOT_SKILL_2: String = "skill_2"`
- L29 `SLOT_ULTIMATE: String = "ultimate"`
- L31 `PANEL_WIDTH: float = 392.0`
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
- L53 `SECTION_SEPARATION: int = 12`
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
- L70 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L71 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L72 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L73 `SOURCE_THIS_TURN: String = "This turn"`
- L74 `KEY_READY: String = "ui.unit_inspector.ready"`
- L75 `SOURCE_READY: String = "Ready"`
- L76 `KEY_CLOSE: String = "ui.inventory.close"`
- L77 `SOURCE_CLOSE: String = "Close"`
- L78 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L79 `SOURCE_MERGED: String = "Merged"`
- L80 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L81 `SOURCE_NO_SKILL: String = "No description."`

State:
- L86 `_panel: PanelContainer`
- L87 `_column: VBoxContainer`
- L88 `_top_accent: Panel`
- L89 `_beak: DirectionalBeak`
- L90 `_portrait_frame: PanelContainer`
- L91 `_portrait: TextureRect`
- L92 `_name_label: Label`
- L93 `_close_button: Button`
- L94 `_vitals: UnitInspectorVitals`
- L95 `_statuses_row: HFlowContainer`
- L96 `_skills_box: VBoxContainer`
- L98 `_card_catalog: CardIconCatalog`
- L99 `_status_catalog: StatusIconCatalog`
- L100 `_tooltip_catalog: TooltipIconCatalog`
- L102 `_allies: Array[Unit] = []`
- L103 `_enemies: Array[Unit] = []`
- L104 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L105 `_state: GameState`
- L106 `_intents: Array[EnemyIntent] = []`
- L107 `_kit: Array[Dictionary] = []`
- L108 `_slot_bodies: Dictionary[String, String] = {}`
- L109 `_slot_bonuses: Dictionary[String, String] = {}`
- L110 `_card_texts: Array[RichTextLabel] = []`
- L112 `_selected: Unit`
- L113 `_anchor_rect: Rect2 = Rect2()`
- L114 `_placed_right: bool = true`
- L115 `_fade_tween: Tween`
- L116 `_fitting: bool = false`

Public API:
- L140-147 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L152-177 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L182-202 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L206-211 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L215-216 `is_open() -> bool` — True while the frame is on screen.
- L221-222 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L226-227 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L231-232 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L236-237 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L241-246 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L250-251 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L255-256 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L260-261 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L265-266 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L270-271 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L275-283 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L121-126 `_init`
- L129-134 `_ready`
- L288-313 `_build_layout`
- L316-363 `_build_header`
- L366-373 `_build_statuses`
- L376-383 `_build_skills`
- L386-391 `_render_all`
- L394-402 `_render_header`
- L405-415 `_render_statuses`
- L418-448 `_make_status_chip`
- L451-469 `_render_skills`
- L472-506 `_make_skill_row`
- L510-515 `_parity_tag`
- L518-521 `_slot_ink`
- L524-527 `_ultimate_ready`
- L530-538 `_card_body`
- L541-545 `_intended_body`
- L548-554 `_card_subtitle`
- L557-566 `_card_bonus`
- L569-577 `_bonus_line`
- L581-595 `_intent_slot`
- L598-602 `_intent_for`
- L605-610 `_skill_header`
- L613-620 `_bonus_label`
- L623-629 `_strip_prefix`
- L632-635 `_status_title`
- L638-641 `_name_of`
- L645-658 `_unbracketed`
- L661-664 `_linked`
- L667-669 `_keywords_active`
- L672-673 `_body_color`
- L676-677 `_detail_labels`
- L680-683 `_plain`
- L686-687 `_ink`
- L690-707 `_fit_to_viewport`
- L711-730 `_placement`
- L734-737 `_side_x`
- L740-741 `_covers_anchor`
- L744-748 `_place_accent`
- L752-769 `_place_beak`
- L773-790 `_desired_height`
- L793-802 `_animate_in`
- L805-808 `_kill_fade_tween`
- L811-812 `_copy`
- L815-822 `_to_int`
- L827-831 `_on_detail_meta_clicked`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd
Loads: —

