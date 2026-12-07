<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/OneWayDoorClassifier.gd` — `class_name OneWayDoorClassifier` extends `RefCounted`

`122` lines · [back to the map](../../CODEBASE_MAP.md)

> Reversibility classification behind Tools/review_diff.gd: is a change a *one-way door* (it acts outside the repo, so a revert does not undo it) or a *two-way do…

Sections: Constants · Public Methods · Private Methods

Constants:
- L14 `ONE_WAY_DOOR: String = "one_way"`
- L15 `TWO_WAY_DOOR: String = "two_way"`
- L16 `FEATURES_PATH: String = "Data/json/features.json"`
- L17 `ENABLED_KEY: String = "\"enabled\""`
- L20 `MIGRATIONS_PREFIX: String = "Server/supabase/migrations/"` — The live database migrations: an additive one rolls back with the commit, but a destructive statement does not, because the data it removed is already gone.
- L22 `DESTRUCTIVE_SQL_PATTERN: String` — Destructive SQL: the statements a revert cannot undo. Matched on added lines only.
- L24 `DEPLOY_WORKFLOW_PREFIX: String = ".github/workflows/deploy_"` — Workflows that deploy to a live service on merge: the deploy runs before any revert.
- L26 `EXTERNAL_SURFACE_PREFIXES: Array[String]` — The external surface real clients talk to: the edge Worker and the Edge Functions.

Public API:
- L32-39 `static classify(files: Array[Dictionary]) -> Dictionary` — Classifies a change. Returns `{tier, reasons}` where `tier` is ONE_WAY_DOOR or TWO_WAY_DOOR and each reason is `{path, detail}` naming the door and where it cam…

Private:
- L44-56 `_reasons`
- L61-70 `_is_destructive_migration`
- L73-77 `_is_external_surface`
- L83-97 `_removes_feature_flag`
- L100-104 `_matches`
- L109-113 `_sql_code_part`
- L116-120 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewFormatter.gd, Tools/DiffReviewParser.gd
Loads: —

