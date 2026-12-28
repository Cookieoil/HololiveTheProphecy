class_name UiLayers
extends RefCounted
## The battle scene's `CanvasLayer` bands, low to high, as one table.
##
## Every window mounts on a band named here instead of a literal, so z-order has one
## place to read and change. The scene-owned layers (`HUD` 2, `DebugLayer` 20, `SettingsLayer` 25,
## `ResultLayer` 30, `HudTooltipLayer` 38) live in `BattleScene.tscn`, `MOXIE_RAILS` /
## `SKILL_TOOLTIP` in `Scenes/HUD/BattleOverlayController.tscn` and `SETTINGS_DROPDOWN` in
## `Scenes/HUD/SettingsPopup.tscn`; those scenes must match these values.

#region Constants
## The stage's flat backdrop planes, behind the unit row.
const STAGE_BACK: int = 0
## The stage foreground planes, over the unit row and under the HUD.
const STAGE_FORE: int = 1
## The main battle HUD: top bar, hand and entity overlay.
const HUD: int = 2
## The Moxie orb rails on both screen edges.
const MOXIE_RAILS: int = 3
## The skill callout and its keyword tooltip stack.
const SKILL_TOOLTIP: int = 10
## The F1 tester palette (`DebugLayer` in `BattleScene.tscn`).
const DEBUG_PALETTE: int = 20
## Player-opened combat windows: inventory, pause menu, pile viewer, unit inspector.
const COMBAT_WINDOW: int = 24
## The options window.
const SETTINGS: int = 25
## The launch-time resume-run offer.
const RESUME_OFFER: int = 26
## A dropdown list raised above the options window that holds it.
const SETTINGS_DROPDOWN: int = 27
## The victory / defeat cutscene.
const RESULT_CUTSCENE: int = 30
## The telemetry consent gate that owns the launch screen until answered.
const CONSENT_GATE: int = 35
## The board's one hover tooltip slab (`HudTooltipLayer` in `BattleScene.tscn`).
const HUD_TOOLTIP: int = 38
## The full-screen colour-blind correction filter.
const COLORBLIND_FILTER: int = 40
## A card dragged back to its hand slot, above every other layer.
const CARD_DRAG_RETURN: int = 100
#endregion
