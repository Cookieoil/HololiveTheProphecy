<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UiLayers.gd` — `class_name UiLayers` extends `RefCounted`

`42` lines · [back to the map](../../../CODEBASE_MAP.md)

> The battle scene's `CanvasLayer` bands, low to high, as one table. Every window mounts on a band named here instead of a literal, so z-order has one place to re…

Sections: Constants

Constants:
- L12 `STAGE_BACK: int = 0` — The stage's flat backdrop planes, behind the unit row.
- L14 `STAGE_FORE: int = 1` — The stage foreground planes, over the unit row and under the HUD.
- L16 `HUD: int = 2` — The main battle HUD: top bar, hand and entity overlay.
- L18 `MOXIE_RAILS: int = 3` — The Moxie orb rails on both screen edges.
- L20 `SKILL_TOOLTIP: int = 10` — The skill callout and its keyword tooltip stack.
- L22 `DEBUG_PALETTE: int = 20` — The F1 tester palette (`DebugLayer` in `BattleScene.tscn`).
- L24 `COMBAT_WINDOW: int = 24` — Player-opened combat windows: inventory, pause menu, pile viewer, unit inspector.
- L26 `SETTINGS: int = 25` — The options window.
- L28 `RESUME_OFFER: int = 26` — The launch-time resume-run offer.
- L30 `SETTINGS_DROPDOWN: int = 27` — A dropdown list raised above the options window that holds it.
- L32 `RESULT_CUTSCENE: int = 30` — The victory / defeat cutscene.
- L34 `CONSENT_GATE: int = 35` — The telemetry consent gate that owns the launch screen until answered.
- L36 `HUD_TOOLTIP: int = 38` — The board's one hover tooltip slab (`HudTooltipLayer` in `BattleScene.tscn`).
- L38 `COLORBLIND_FILTER: int = 40` — The full-screen colour-blind correction filter.
- L40 `CARD_DRAG_RETURN: int = 100` — A card dragged back to its hand slot, above every other layer.

Uses: —
Used by: GDTest/UiTokensTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/ConsentGateBinding.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/Cards/CardUI.gd, Scenes/HUD/ColorblindOverlay.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

