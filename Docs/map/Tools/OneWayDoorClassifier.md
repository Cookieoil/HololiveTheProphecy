<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/OneWayDoorClassifier.gd` — `class_name OneWayDoorClassifier` extends `RefCounted`

`147` lines · [back to the map](../../CODEBASE_MAP.md)

> Reversibility classification behind Tools/review_diff.gd: is a change a *one-way door* (it acts outside the repo, so a revert does not undo it) or a *two-way do…

Sections: Constants · Public Methods · Private Methods

Constants:
- L14 `ONE_WAY_DOOR: String = "one_way"`
- L15 `TWO_WAY_DOOR: String = "two_way"`
- L16 `FEATURES_PATH: String = "Data/json/features.json"`
- L17 `ENABLED_KEY: String = "\"enabled\""`
- L20 `MIGRATIONS_PREFIX: String = "Server/supabase/migrations/"` — The live database migrations: an additive one rolls back with the commit, but a destructive statement does not, because the data it removed is already gone.
- L23 `DESTRUCTIVE_SQL_PATTERN: String` — Destructive SQL: the statements a revert cannot undo. Matched on added lines only, and case-insensitively - real migrations write `drop table` in lower case as…
- L25 `DEPLOY_WORKFLOW_PREFIX: String = ".github/workflows/deploy_"` — Workflows that deploy to a live service on merge: the deploy runs before any revert.
- L27 `EXTERNAL_SURFACE_PREFIXES: Array[String]` — The external surface real clients talk to: the edge Worker and the Edge Functions.
- L30 `EXTERNAL_SURFACE_NON_SHIPPED: Array[String] = [".test.ts", "_test.ts", "README.md"]` — Files under an external surface that a client never runs: a test or a doc edit does not change what is deployed, so it is not a door.

Public API:
- L36-43 `static classify(files: Array[Dictionary]) -> Dictionary` — Classifies a change. Returns `{tier, reasons}` where `tier` is ONE_WAY_DOOR or TWO_WAY_DOOR and each reason is `{path, detail}` naming the door and where it cam…

Private:
- L48-60 `_reasons`
- L65-74 `_is_destructive_migration`
- L77-84 `_is_external_surface`
- L91-110 `_removes_feature_flag`
- L115-122 `_flag_name`
- L125-129 `_matches`
- L134-138 `_sql_code_part`
- L141-145 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewFormatter.gd, Tools/DiffReviewParser.gd
Loads: —

