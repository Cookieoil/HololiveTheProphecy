<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/TooltipIconEntry.gd` — `class_name TooltipIconEntry` extends `Resource`

`129` lines · [back to the map](../../../CODEBASE_MAP.md)

> One tooltip keyword/icon rule, consumed by TooltipIconCatalog. DisplayMode decides how the keyword is drawn inside a RichTextLabel: ICON_AND_KEYWORD -> [icon] K…

Sections: Enums · Exports · Public Methods · Private Methods
- L14-18 `enum DisplayMode` = ICON_AND_KEYWORD, followed by the colored keyword. ICON_ONLY, the keyword word is dropped. KEYWORD_ONLY

Exports:
- L23 `id: String = ""` — Canonical id ("gloom", "regeneration", "damage"). Case insensitive.
- L25 `display_name: String = ""` — Keyword printed next to the icon. Empty = reuse the matched text.
- L27 `icon: Texture2D = null` — Texture shown inline. Null (or path-less) textures degrade to colored text.
- L28 `display_mode: DisplayMode = DisplayMode.ICON_AND_KEYWORD`
- L29 `use_custom_color: bool = true`
- L30 `keyword_color: Color = Color("#FBBF24")`
- L31 `bold_keyword: bool = false`
- L33 `match_plain_keyword: bool = true` — true = also auto-link plain whole-word mentions in prose (no {icon:...} tag).
- L35 `aliases: PackedStringArray = PackedStringArray()` — Extra word forms that resolve/link to this entry ("Shields", "glooms").
- L37 `icon_size_override: int = 0` — 0 = use TooltipIconCatalog.default_icon_size.

Public API:
- L42-53 `matches_key(key: String) -> bool` — true when `key` (normalized by the caller) names this entry, its label or an alias.
- L57-61 `get_label() -> String` — Text used for the keyword slot of the rendered BBCode.
- L65-77 `get_keyword_keys() -> PackedStringArray` — Lowercase words this entry should auto-link in plain prose.
- L81-82 `build_inline(matched_text: String, icon_size: int = 0) -> String` — Renders `matched_text` using this entry's authored DisplayMode.
- L87-100 `build_inline_with_mode(matched_text: String, icon_size: int, mode: DisplayMode) -> String` — Renders `matched_text`, overriding the authored DisplayMode. Used by the explicit `{icon:id}` / `{kw:id}` / `{icon_only:id}` tokens.
- L106-115 `build_icon_tag(icon_size: int = 0) -> String` — `[img=WxH,valign=center]path[/img]`, or "" when no usable texture is set. Matching width/height keeps the 128x128 SVG and the 1000x1000 PNG at the exact same in…

Private:
- L119-127 `_style_keyword`

Uses: —
Used by: GDTest/TooltipIconCatalogTest.gd, Scenes/HUD/KeywordTooltipStack.gd, Scenes/HUD/TooltipIconCatalog.gd, Scenes/HUD/UnitInspectorChrome.gd, Skills/KeywordGlossary.gd
Loads: —

