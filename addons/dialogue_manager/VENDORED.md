# Vendored: Dialogue Manager v4.2.0

Upstream: `nathanhoad/godot_dialogue_manager`, tag `v4.2.0` (MIT, see `LICENSE`), the
release tagged "for Godot 4.7". Only `addons/dialogue_manager` is tracked; the release
zip's `demo/` is not.

This folder is third-party code: the compile sweep, the anti-slop lint, the architecture
lint and the `Docs/` symbol index all skip `addons/`, and `Tools/review_diff.gd` skips it
too (`Tools/DiffReviewParser.gd`, `VENDORED_PREFIX`) so a vendoring diff cannot fail the
pre-push review over upstream style. `GDTest/VendoredPluginsSmokeTest.gd` is the proof
that the install works: it compiles an inline script through the live autoload and walks
a line out of it.

## State: unpatched

Unlike `addons/controller_icons/`, nothing here is edited, so an upgrade is a straight
replacement of the folder. The `.cs` wrappers upstream ships (`DialogueManager.cs`,
`DialogueLabel.cs`, the marker and actionable nodes) are inert in this project: it is
GDScript-only and CI sets `use-dotnet: false`.

## Known caveat: a shutdown-only leak report

A headless boot exits 0 but prints `8 ObjectDB instances were leaked at exit` and
`4 resources still in use at exit` (a normal `godot --quit` does the same). The cause is
`Engine.register_singleton("DialogueManager", self)` in `dialogue_manager.gd`: the
registry keeps a reference to the autoload node past `SceneTree` teardown, so the node
and its helpers are still alive when the engine checks. Verified by disabling that one
line, which silences the warning completely.

It is left as-is on purpose. Unregistering in `_exit_tree` does not help (measured), and
dropping the registration outright breaks the addon's own API - `DialogueResource.
get_next_dialogue_line()` and `example_balloon.gd` both resolve the manager through
`Engine.get_singleton("DialogueManager")`. Nothing is leaked while the game runs, no gate
fails, and the exit code is 0.

## Authoring watchout: this plugin edits `project.godot`

`plugin.gd:_update_localization()` appends every `.dialogue` file it finds to
`internationalization/locale/translations_pot_files` and calls `ProjectSettings.save()`,
so opening a dialogue file in the editor silently rewrites `project.godot`. This repo
generates its translations through its own pipeline (gate 8, `Tools/validate_localization.py`,
`Translating/<locale>.md`), so turn off `update_translation_templates_automatically` in
the plugin's settings, or wire `.dialogue` extraction into that pipeline deliberately
before authoring real dialogue.
