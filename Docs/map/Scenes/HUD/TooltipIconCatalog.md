<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/TooltipIconCatalog.gd` — `class_name TooltipIconCatalog` extends `Resource`

`362` lines · [back to the map](../../../CODEBASE_MAP.md)

> Inline icon registry for tooltip descriptions (SkillTooltipPopup bodies). Two authoring styles are supported, mirroring Legend of Runeterra (icon + colored keyw…

Sections: Constants · Exports · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `DEFAULT_ICON_SIZE: int = 16` — Inline icon size tuned for the 13px body / 14px bold tooltip font.
- L21 `COLOR_BUFF: Color = Color("#6EE7B7")` — Buff (emerald) / debuff (amethyst) keyword highlight defaults.
- L22 `COLOR_DEBUFF: Color = Color("#C084FC")`
- L24 `SAMPLE_BUFF_ICON: Texture2D` — Sample art shipped with the project (same textures StatusIcons.tres uses).
- L25 `SAMPLE_DEBUFF_ICON: Texture2D`
- L28 `BBC_TAG_NAMES: PackedStringArray = [` — Tags the tooltip actually emits. Anything else inside brackets is treated as plain text, so a stray "[Value]" can never swallow a keyword behind it.
- L34 `TOKEN_PATTERN: String` — Explicit token palette: {icon:id} / {kw:id} / {icon_only:id}.
- L40 `BOUNDED_PATTERN: String` — The two shapes a prose keyword is matched in. A spaced script is bounded by a letter or digit on each side, which is what `\b` does for English and what keeps "…
- L41 `UNBOUNDED_PATTERN: String = "(%s)"`
- L42 `TAG_OPEN: String = "img"`
- L43 `TAG_CLOSE: String = "[/img]"`

Exports:
- L47 `default_icon_size: int = DEFAULT_ICON_SIZE`
- L48 `entries: Array[TooltipIconEntry] = []`
- L52 `fallback_category_catalog: CardIconCatalog = null` — Optional bridge: card categories ("damage", "shield", ...) missing from `entries` reuse this catalog's textures as ICON_ONLY glyphs, so art is authored once.
- L55 `fallback_status_catalog: StatusIconCatalog = null` — Optional bridge: statuses added to StatusIcons.tres but not here still get a left icon (ICON_AND_KEYWORD) with a buff/debuff default color.

Public API:
- L65-67 `register_default_entries() -> void` — Adds the sample status rules without overwriting authored entries.
- L72-82 `find_entry(id_key: String) -> TooltipIconEntry` — Lookup by id, display name or alias, then by the optional fallback catalogs. Returns null when nothing can render the keyword.
- L86-87 `has_entry(id_key: String) -> bool` — true when `id_key` can be rendered (authored entry or fallback).
- L92-97 `format_description(text: String, icon_size: int = 0) -> String` — Converts a skill description into tooltip-ready BBCode. `icon_size` <= 0 falls back to `default_icon_size`.

Private:
- L59-60 `_init`
- L101-113 `_add_default_entry`
- L116-120 `_find_authored_entry`
- L123-139 `_build_status_fallback_entry`
- L142-154 `_build_category_fallback_entry`
- L157-187 `_resolve_explicit_tokens`
- L190-234 `_apply_keyword_links`
- L237-255 `_link_plain_run`
- L258-266 `_entry_for_match`
- L269-274 `_lookup_index`
- L277-285 `_build_keyword_index`
- L288-305 `_build_keyword_pattern`
- L308-312 `_has_unspaced_script`
- L315-321 `_is_unspaced_codepoint`
- L324-325 `_is_longer_key`
- L328-332 `_escape_regex`
- L335-353 `_bbcode_tag_name`
- L356-360 `_collapse_repeated_spaces`

Uses: CardIconCatalog, StatusIconCatalog, TooltipIconEntry, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/TooltipIconCatalogTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/KeywordTooltipStack.gd, Scenes/HUD/UnitInspectorChrome.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

