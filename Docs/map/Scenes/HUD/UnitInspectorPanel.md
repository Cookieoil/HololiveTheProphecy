<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`897` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L872 `class DirectionalBeak extends ` (members are not indexed)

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
- L77 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L78 `SOURCE_THIS_TURN: String = "This turn"`
- L79 `KEY_READY: String = "ui.unit_inspector.ready"`
- L80 `SOURCE_READY: String = "Ready"`
- L81 `KEY_CLOSE: String = "ui.inventory.close"`
- L82 `SOURCE_CLOSE: String = "Close"`
- L83 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L84 `SOURCE_MERGED: String = "Merged"`
- L85 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L86 `SOURCE_NO_SKILL: String = "No description."`

State:
- L91 `_panel: PanelContainer`
- L92 `_column: VBoxContainer`
- L93 `_top_accent: Panel`
- L94 `_beak: DirectionalBeak`
- L95 `_portrait_frame: PanelContainer`
- L96 `_portrait: TextureRect`
- L97 `_name_label: Label`
- L98 `_close_button: Button`
- L99 `_vitals: UnitInspectorVitals`
- L100 `_statuses_margin: MarginContainer`
- L101 `_statuses_row: HFlowContainer`
- L102 `_skills_box: VBoxContainer`
- L104 `_card_catalog: CardIconCatalog`
- L105 `_status_catalog: StatusIconCatalog`
- L106 `_tooltip_catalog: TooltipIconCatalog`
- L108 `_allies: Array[Unit] = []`
- L109 `_enemies: Array[Unit] = []`
- L110 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L111 `_state: GameState`
- L112 `_intents: Array[EnemyIntent] = []`
- L113 `_kit: Array[Dictionary] = []`
- L114 `_slot_bodies: Dictionary[String, String] = {}`
- L115 `_slot_bonuses: Dictionary[String, String] = {}`
- L116 `_card_texts: Array[RichTextLabel] = []`
- L118 `_selected: Unit`
- L119 `_anchor_rect: Rect2 = Rect2()`
- L120 `_placed_right: bool = true`
- L121 `_fade_tween: Tween`
- L122 `_fitting: bool = false`

Public API:
- L146-153 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L158-183 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L188-208 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L212-217 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L221-222 `is_open() -> bool` — True while the frame is on screen.
- L227-228 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L232-233 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L237-238 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L242-243 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L247-252 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L256-257 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L261-262 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L266-267 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L271-272 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L276-277 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L281-290 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L127-132 `_init`
- L135-140 `_ready`
- L295-320 `_build_layout`
- L323-376 `_build_header`
- L379-393 `_build_statuses`
- L396-402 `_build_skills`
- L405-410 `_render_all`
- L413-421 `_render_header`
- L424-436 `_render_statuses`
- L439-470 `_make_status_chip`
- L473-490 `_render_skills`
- L493-530 `_make_skill_row`
- L534-541 `_parity_tag`
- L544-547 `_slot_ink`
- L550-553 `_ultimate_ready`
- L556-564 `_card_body`
- L567-570 `_intent_data`
- L573-574 `_intended_body`
- L577-578 `_card_subtitle`
- L581-593 `_card_bonus`
- L596-604 `_bonus_line`
- L608-622 `_intent_slot`
- L625-629 `_intent_for`
- L632-637 `_skill_header`
- L640-641 `_bonus_label`
- L644-650 `_strip_prefix`
- L653-656 `_status_title`
- L659-662 `_name_of`
- L666-679 `_unbracketed`
- L682-685 `_linked`
- L688-690 `_keywords_active`
- L693-694 `_body_color`
- L698-703 `_keyword_anchor`
- L706-709 `_plain`
- L712-713 `_ink`
- L716-733 `_fit_to_viewport`
- L736-740 `_frame_width`
- L744-763 `_placement`
- L767-770 `_side_x`
- L773-774 `_covers_anchor`
- L777-781 `_place_accent`
- L784-801 `_place_beak`
- L805-815 `_desired_height`
- L818-827 `_animate_in`
- L830-833 `_kill_fade_tween`
- L836-837 `_copy`
- L840-847 `_to_int`
- L852-856 `_on_detail_meta_clicked`
- L859-866 `_on_detail_meta_hover`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, HudTooltipOverlay, KeywordGlossary, KitProseFormatter, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Tools/SnapshotRunner.gd
Loads: —

