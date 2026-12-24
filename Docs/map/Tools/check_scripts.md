<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_scripts.gd` extends `SceneTree`

`100` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless compile gate: loads every project GDScript outside the excluded folders, so a type error, a stale `class_name` or a bad annotation fails CI instead of…

Sections: Constants · Lifecycle Methods · Private Methods

Constants:
- L18 `EXCLUDED_DIRS: PackedStringArray = [` — Folders that are not part of the shipped game code (vendor, scratch, output).
- L25 `ROOT_DIR: String = "res://"`
- L26 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`

Private:
- L30-53 `_initialize`
- L57-67 `_requested_scripts`
- L70-85 `_collect_scripts`
- L88-92 `_is_excluded`
- L95-98 `_repo_path`

Uses: —
Used by: —
Loads: res://.godot/, res://reports/, res://Trash/, res://Playground/, res://

