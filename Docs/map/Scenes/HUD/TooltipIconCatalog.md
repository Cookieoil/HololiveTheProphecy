<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/TooltipIconCatalog.gd` — `class_name TooltipIconCatalog` extends `Resource`

`328` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L35 `TAG_OPEN: String = "img"`
- L36 `TAG_CLOSE: String = "[/img]"`

Exports:
- L40 `default_icon_size: int = DEFAULT_ICON_SIZE`
- L41 `entries: Array[TooltipIconEntry] = []`
- L45 `fallback_category_catalog: CardIconCatalog = null` — Optional bridge: card categories ("damage", "shield", ...) missing from `entries` reuse this catalog's textures as ICON_ONLY glyphs, so art is authored once.
- L48 `fallback_status_catalog: StatusIconCatalog = null` — Optional bridge: statuses added to StatusIcons.tres but not here still get a left icon (ICON_AND_KEYWORD) with a buff/debuff default color.

Public API:
- L60-62 `register_default_entries() -> void` — Adds the sample status rules without overwriting authored entries.
- L67-77 `find_entry(id_key: String) -> TooltipIconEntry` — Lookup by id, display name or alias, then by the optional fallback catalogs. Returns null when nothing can render the keyword.
- L81-82 `has_entry(id_key: String) -> bool` — true when `id_key` can be rendered (authored entry or fallback).
- L87-92 `format_description(text: String, icon_size: int = 0) -> String` — Converts a skill description into tooltip-ready BBCode. `icon_size` <= 0 falls back to `default_icon_size`.

Private:
- L54-55 `_init`
- L96-108 `_add_default_entry`
- L111-115 `_find_authored_entry`
- L118-134 `_build_status_fallback_entry`
- L139-151 `_build_category_fallback_entry`
- L154-184 `_resolve_explicit_tokens`
- L188-233 `_apply_keyword_links`
- L236-254 `_link_plain_run`
- L257-262 `_lookup_index`
- L266-274 `_build_keyword_index`
- L277-285 `_build_keyword_pattern`
- L288-289 `_is_longer_key`
- L292-296 `_escape_regex`
- L300-318 `_bbcode_tag_name`
- L322-326 `_collapse_repeated_spaces`

Uses: CardIconCatalog, StatusIconCatalog, TooltipIconEntry, Unit
Used by: GDTest/AllyKitTest.gd, GDTest/TooltipIconCatalogTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/BattleOverlayController.gd, Skills/SkillPreviewFormatter.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

