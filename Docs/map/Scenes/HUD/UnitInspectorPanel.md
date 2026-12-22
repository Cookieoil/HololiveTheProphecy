<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.gd` — `class_name UnitInspectorPanel` extends `Control`

`786` lines · [back to the map](../../../CODEBASE_MAP.md)

> The docked unit frame: one panel, one fixed anchor, every skill of the kit on screen. A frame rather than a page. The portrait, the HP bar, the shield pill and…

Sections: Signals · Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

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
- L33 `PANEL_MIN_HEIGHT: float = 240.0`
- L35 `TOP_BAR_CLEARANCE: float = 76.0` — The top bar is 64 px tall (BattleScene.tscn), plus the same 12 px the frame keeps off an edge.
- L37 `HAND_BAR_CLEARANCE: float = 207.0` — The hand strip is 195 px tall, plus the 12 px screen margin under it.
- L38 `SCREEN_MARGIN: float = 12.0`
- L40 `FRAME_INSET: float` — The panel's own border and padding, added on top of the blocks it carries.
- L44 `RAIL_CLEARANCE: float = 88.0` — The Moxie orb rail sits on the screen edge and its ally orbs are clickable (the free Ultimate), so the frame stops short of it: inspecting a unit never disables…
- L45 `ROW_SEPARATION: int = 8`
- L46 `SECTION_SEPARATION: int = 10`
- L47 `FADE_TIME: float = 0.12`
- L49 `PORTRAIT_SIZE: float = 44.0`
- L50 `FACTION_RULE_WIDTH: float = 4.0`
- L51 `STATUS_ICON_SIZE: float = 16.0`
- L52 `TITLE_FONT_SIZE: int = 15`
- L53 `BODY_FONT_SIZE: int = 13`
- L54 `MUTED_FONT_SIZE: int = 12`
- L56 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L57 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L59 `KEY_TITLE: String = "ui.unit_inspector.title"`
- L60 `SOURCE_TITLE: String = "UNIT"`
- L61 `KEY_ULTIMATE: String = "ui.unit_inspector.slot.ultimate"`
- L62 `SOURCE_ULTIMATE: String = "Ultimate"`
- L63 `KEY_BONUS_THRESHOLD: String = "ui.unit_inspector.bonus.threshold"`
- L64 `SOURCE_BONUS_THRESHOLD: String = "Roll %d+"`
- L65 `KEY_THIS_TURN: String = "ui.unit_inspector.this_turn"`
- L66 `SOURCE_THIS_TURN: String = "This turn"`
- L67 `KEY_ALLIES: String = "ui.inventory.scope.allies"`
- L68 `SOURCE_ALLIES: String = "Allies"`
- L69 `KEY_ENEMIES: String = "ui.inventory.scope.enemies"`
- L70 `SOURCE_ENEMIES: String = "Enemies"`
- L71 `KEY_CLOSE: String = "ui.inventory.close"`
- L72 `SOURCE_CLOSE: String = "Close"`
- L73 `KEY_SKILL_HEADER: String = "ui.skill.header"`
- L74 `SOURCE_SKILL_HEADER: String = "Skill %d (%s)"`
- L75 `KEY_ODD: String = "ui.skill.parity.odd"`
- L76 `SOURCE_ODD: String = "Odd"`
- L77 `KEY_EVEN: String = "ui.skill.parity.even"`
- L78 `SOURCE_EVEN: String = "Even"`
- L79 `KEY_MERGED: String = "ui.skill.merge.merged"`
- L80 `SOURCE_MERGED: String = "Merged"`
- L81 `KEY_NO_SKILL: String = "ui.skill.no_description"`
- L82 `SOURCE_NO_SKILL: String = "No description."`

State:
- L87 `_panel: PanelContainer`
- L88 `_column: VBoxContainer`
- L89 `_faction_rule: ColorRect`
- L90 `_portrait_frame: PanelContainer`
- L91 `_portrait: TextureRect`
- L92 `_name_label: Label`
- L93 `_side_label: Label`
- L94 `_close_button: Button`
- L95 `_vitals: UnitInspectorVitals`
- L96 `_statuses_row: HFlowContainer`
- L97 `_skills_box: VBoxContainer`
- L99 `_card_catalog: CardIconCatalog`
- L100 `_status_catalog: StatusIconCatalog`
- L101 `_tooltip_catalog: TooltipIconCatalog`
- L103 `_allies: Array[Unit] = []`
- L104 `_enemies: Array[Unit] = []`
- L105 `_portraits: Dictionary[Unit, Texture2D] = {}`
- L106 `_state: GameState`
- L107 `_intents: Array[EnemyIntent] = []`
- L108 `_kit: Array[Dictionary] = []`
- L109 `_slot_bodies: Dictionary[String, String] = {}`
- L110 `_slot_bonuses: Dictionary[String, String] = {}`
- L111 `_card_texts: Array[RichTextLabel] = []`
- L113 `_selected: Unit`
- L114 `_fade_tween: Tween`
- L115 `_fitting: bool = false`

Public API:
- L139-146 `set_catalogs(card_catalog: CardIconCatalog, status_catalog: StatusIconCatalog, tooltip_catalog: TooltipIconCatalog) -> void` — Hands the panel the three catalogs its badges and inline icons resolve through.
- L150-173 `open_for(target: Unit, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Opens on `target` at the one anchor the frame ever uses.
- L178-196 `refresh(allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D], state: GameState, intents: Array[EnemyIntent]) -> void` — Redraws every block from the latest board. A unit that died closes the frame rather than switching itself to a neighbour, so the board's own highlight is never…
- L200-205 `close_panel() -> void` — Hides the frame and tells its owner, so whatever opened it can catch up.
- L209-210 `is_open() -> bool` — True while the frame is on screen.
- L214-215 `docked_right() -> bool` — The frame is anchored right and never moves, so a docked card always opens on its left.
- L219-220 `selected_unit() -> Unit` — The unit whose readouts and kit are on screen.
- L224-225 `intent_slot() -> String` — The slot a rolled intent names this turn, or "" for an ally or an unresolved enemy.
- L229-230 `frame_rect() -> Rect2` — The frame's own rect in canvas space: the one region a click belongs to the frame.
- L234-239 `panel_edge_rect() -> Rect2` — The frame widened to its own edge, so a card docked beside it clears the border.
- L243-244 `rendered_slots() -> PackedStringArray` — The skill slots the frame is showing, in the shipped kit order.
- L248-249 `skill_body(slot: String) -> String` — The prose one rendered card carries, so a proof can read what a player reads.
- L253-254 `skill_bonus(slot: String) -> String` — The bonus line one rendered card carries, already stripped of its own label.
- L258-259 `shield_visible() -> bool` — True while the shield pill is on screen, which is only worth a pill above zero.
- L263-264 `statuses_visible() -> bool` — True while the frame is listing at least one status.
- L268-276 `refresh_accessibility() -> void` — Repaints the chrome and the prose from the accessibility profile.

Private:
- L120-125 `_init`
- L128-133 `_ready`
- L281-295 `_build_layout`
- L298-355 `_build_header`
- L358-365 `_build_statuses`
- L368-375 `_build_skills`
- L378-383 `_render_all`
- L386-396 `_render_header`
- L399-409 `_render_statuses`
- L412-442 `_make_status_chip`
- L445-458 `_render_skills`
- L462-528 `_make_skill_card`
- L531-543 `_make_body`
- L546-554 `_card_body`
- L557-561 `_intended_body`
- L564-570 `_card_subtitle`
- L573-582 `_card_bonus`
- L585-593 `_bonus_line`
- L597-611 `_intent_slot`
- L614-618 `_intent_for`
- L621-626 `_skill_header`
- L629-636 `_bonus_label`
- L639-645 `_strip_prefix`
- L648-651 `_status_title`
- L654-657 `_name_of`
- L661-674 `_unbracketed`
- L677-680 `_linked`
- L683-685 `_keywords_active`
- L688-689 `_body_color`
- L692-693 `_detail_labels`
- L696-699 `_plain`
- L702-703 `_ink`
- L706-721 `_fit_to_viewport`
- L725-742 `_desired_height`
- L745-754 `_animate_in`
- L757-760 `_kill_fade_tween`
- L763-764 `_copy`
- L767-774 `_to_int`
- L779-783 `_on_detail_meta_clicked`

Uses: AccessibilityProfile, CardIconCatalog, EnemyIntent, FeatureFlags, GameState, KeywordGlossary, SkillPreviewFormatter, StatusIconCatalog, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome, UnitInspectorVitals, UnitStatusStrip, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd
Loads: —

