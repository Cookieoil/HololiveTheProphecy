# Vendored: Controller Icons v3.1.8

Upstream: `rsubtil/controller_icons`, tag `v3.1.8` (MIT). Release asset
`ControllerIcons-v3.1.8.zip`, SHA-256 `8cd188e837f845ca941d0a52226759ffcae4207626458a9343ceb8eb6c4b26f9`.
Only `addons/controller_icons` is tracked; the release zip's `demo/` is not.

This folder is third-party code: the compile sweep, the anti-slop lint, the
architecture lint, the `Docs/` symbol index and `Tools/review_diff.gd`
(`Tools/DiffReviewParser.gd`, `VENDORED_PREFIX`) all skip `addons/`.
`GDTest/VendoredPluginsSmokeTest.gd` is the proof that the install works: it loads the
settings resource below, checks both global class names still point at their own file, and
resolves a joypad path to a real imported texture.

## Local patch: the settings class is `ControllerIconSettings`

Upstream calls it `ControllerSettings`, which is also the game's own
`Core/Input/ControllerSettings.gd`. GDScript has no namespaces, so the project's
class won the global name and the addon failed to compile ("Could not find type
Devices under base ControllerSettings"). This copy renames the class, its file and
its `.uid` to `ControllerIconSettings`, and updates `ControllerIcons.gd`,
`Mapper.gd`, `objects/ControllerIconTexture.gd` and `settings.tres`
(`script_class` plus the ext_resource path) to match.

Re-apply on upgrade: rename `ControllerSettings.gd` and `ControllerSettings.gd.uid`,
then replace the remaining `ControllerSettings` tokens inside this folder — and
re-check for new `class_name` collisions with the project before enabling it.
