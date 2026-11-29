<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_scripts.gd` extends `SceneTree`

`82` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless compile gate: loads every project GDScript outside the excluded folders, so a type error, a stale `class_name` or a bad annotation fails CI instead of…

Sections: Constants · Lifecycle Methods · Private Methods

Constants:
- L13 `EXCLUDED_DIRS: PackedStringArray = [` — Folders that are not part of the shipped game code (vendor, scratch, output).
- L19 `ROOT_DIR: String = "res://"`
- L20 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`

Private:
- L24-48 `_initialize`
- L52-67 `_collect_scripts`
- L70-74 `_is_excluded`
- L77-80 `_repo_path`

Uses: —
Used by: —
Loads: res://.godot/, res://reports/, res://Trash/, res://

