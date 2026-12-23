<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/StatusIconCatalog.gd` — `class_name StatusIconCatalog` extends `Resource`

`338` lines · [back to the map](../../../CODEBASE_MAP.md)

> Catalog for character buff/debuff status icons (separate from CardIconCatalog). Provides lookup and automatic inspection of Unit buff/debuff state. Two dictiona…

Sections: Constants · Exports · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L13 `PLACEHOLDER_ICON: Texture2D`
- L17 `SAMPLE_ICON_SVG: Texture2D` — Sample icons shipped with the project. icon.svg is 128x128 and icon2.png is 1000x1000; the UI badge scales both into the same square, so mismatched dimensions (…
- L18 `SAMPLE_ICON_PNG: Texture2D`
- L22 `DEBUFF_KEYWORDS: PackedStringArray = [` — Keyword heuristics: a status id containing one of these counts as a debuff even before it is registered in `debuff_icons`.
- L29 `CONTAINER_PROPS: Array[String] = [` — Status containers a unit may carry, scanned before any flat property: a dictionary of entries or a list of them.
- L36 `KNOWN_BUFF_PROPERTIES: Array[Dictionary] = [` — The known flat buff properties, each with the status id it maps to, the companion property holding its remaining charges (empty for none) and whether the value…

Exports:
- L53 `default_icon: Texture2D = PLACEHOLDER_ICON`
- L54 `buff_icons: Dictionary[String, Texture2D] = {}   # status_id (String) -> Texture2D`
- L55 `debuff_icons: Dictionary[String, Texture2D] = {} # status_id (String) -> Texture2D`

Public API:
- L65-69 `register_default_icons() -> void` — Adds the sample status mappings without overwriting authored entries.
- L73-81 `get_status_icon(status_id: String) -> Texture2D` — Never returns null: unknown ids (and empty slots) fall back to the default.
- L85-94 `is_debuff_id(status_id: String) -> bool` — Registered buff ids win over the keyword heuristics.
- L99-112 `extract_unit_statuses(unit: Object) -> Array[Dictionary]` — Extracts active buffs/debuffs from a Unit instance. Returns Array[Dictionary] with keys: { "id": String, "count": int, "is_debuff": bool, "icon": Texture2D }

Private:
- L59-60 `_init`
- L119-132 `_append_status`
- L135-156 `_collect_from_containers`
- L158-170 `_collect_from_known_properties`
- L173-183 `_variant_active`
- L186-193 `_variant_count`
- L196-207 `_charges_count`
- L209-225 `_collect_from_script_variables`
- L228-235 `_entry_is_debuff`
- L238-245 `_object_bool`
- L248-274 `_extract_count`
- L277-287 `_extract_scalar_int`
- L290-336 `_parse_status_object`

Uses: Unit
Used by: GDTest/StatusCatalogTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/TooltipIconCatalog.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

