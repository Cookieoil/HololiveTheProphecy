<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`790` lines · [back to the map](../../../CODEBASE_MAP.md)

> The unit frame: one panel beside the unit it reads, every skill of the kit on screen. A frame rather than a page. The face, the HP rail, the Shield count and th…

Sections: Signals · Constants · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers
- L765 `class DirectionalBeak extends ` (members are not indexed)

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

Onready:
- L116 `_panel: PanelContainer`
- L117 `_column: VBoxContainer`
- L118 `_top_accent: Panel`
- L119 `_portrait: TextureRect`
- L120 `_name_label: Label`
- L121 `_close_button: Button`
- L122 `_vitals: UnitInspectorVitals`
- L123 `_statuses_margin: MarginContainer`
- L124 `_statuses_row: HFlowContainer`
- L125 `_skills_box: VBoxContainer`

State:
- L91 `_beak: DirectionalBeak`
- L93 `_card_catalog: CardIconCatalog`
- L94 `_status_catalog: StatusIconCatalog`
- L95 `_tooltip_catalog: TooltipIconCatalog`
- L97 `_allies: Array[Unit] = []`
- L98 `_enemies: Array[Unit] = []`
- L99 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L100 `_state: GameState`
- L101 `_intents: Array[EnemyIntent] = []`
- L102 `_kit: Array[Dictionary] = []`
- L103 `_slot_bodies: Dictionary[String, String] = {}`
- L104 `_slot_bonuses: Dictionary[String, String] = {}`
- L105 `_card_texts: Array[RichTextLabel] = []`
- L107 `_selected: Unit`
- L108 `_anchor_rect: Rect2 = Rect2()`
- L109 `_placed_right: bool = true`
- L110 `_fade_tween: Tween`
- L111 `_fitting: bool = false`

Public API:
- L152-159 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L164-189 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Opens on `target`, beside the rect the board reports for it and never over it. An empty anchor falls back to the docked right edge, which is what a resize or a…
- L194-214 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent], anchor_rect: Rect2 = Rect2()) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L218-223 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L227-228 `is_open() -> bool` — True while the frame is on screen.
- L233-234 `docked_right() -> bool` — True while the frame sits right of the unit it reads, so a card chained off the frame knows which side is free. An unanchored frame reports the docked right edg…
- L238-239 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L243-244 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L248-249 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L253-258 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L262-263 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L267-268 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L272-273 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L277-278 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L282-283 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L287-296 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L130-146 `_ready`
- L301-306 `_render_all`
- L309-315 `_render_header`
- L318-330 `_render_statuses`
- L333-363 `_make_status_chip`
- L366-383 `_render_skills`
- L386-423 `_make_skill_row`
- L427-434 `_parity_tag`
- L437-440 `_slot_ink`
- L443-446 `_ultimate_ready`
- L449-457 `_card_body`
- L460-463 `_intent_data`
- L466-467 `_intended_body`
- L470-471 `_card_subtitle`
- L474-486 `_card_bonus`
- L489-497 `_bonus_line`
- L501-515 `_intent_slot`
- L518-522 `_intent_for`
- L525-530 `_skill_header`
- L533-534 `_bonus_label`
- L537-543 `_strip_prefix`
- L546-549 `_status_title`
- L552-555 `_name_of`
- L559-572 `_unbracketed`
- L575-578 `_linked`
- L581-583 `_keywords_active`
- L586-587 `_body_color`
- L591-596 `_keyword_anchor`
- L599-602 `_plain`
- L605-606 `_ink`
- L609-626 `_fit_to_viewport`
- L629-633 `_frame_width`
- L637-656 `_placement`
- L660-663 `_side_x`
- L666-667 `_covers_anchor`
- L670-674 `_place_accent`
- L677-694 `_place_beak`
- L698-708 `_desired_height`
- L711-720 `_animate_in`
- L723-726 `_kill_fade_tween`
- L729-730 `_copy`
- L733-740 `_to_int`
- L745-749 `_on_detail_meta_clicked`
- L752-759 `_on_detail_meta_hover`

Uses: AccessibilityProfile, CardFace, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, KitProseFormatter, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorSkillRow, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Tools/SnapshotRunner.gd
Loads: —

