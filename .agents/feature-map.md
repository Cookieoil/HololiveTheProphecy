# Feature map — the game as a player meets it

`Docs/CODEBASE_MAP.md` maps the code; this maps the *product*. Read it when you are told
"fix the left sidebar", "the settings slider is stuck", or "the merge feels wrong" and you
need to know which screen, which playtest targets and which proof already exist — without
grepping the tree. It is the translation layer between a player's words and a node.

Each row answers four questions: what the player sees, the target names a playtest script
uses (`Tools/PlaytestActions.gd`), the scripts that own the behaviour, and the proof that
already exists. When you touch a row, run its scenario (`Tools/scenarios/`) or add one, and
lock the gesture in a `GDTest/` case that pushes real input (`Tools/UiInteractionDriver.gd`).
A row with no scenario is a gap: write the scenario before you trust the change.

The runbook for pixels and input is [`runbooks/ui-proof.md`](runbooks/ui-proof.md).

## Screens and interactions

| Area (player's words) | Player does | Playtest targets | Owning scripts | Existing proof |
| --- | --- | --- | --- | --- |
| Top bar & turn leaves | clicks Settings or Debug in the bar, then one of the two plates stacked at the bottom right of the hand - Convert (one action for one merge, off once no action is left) over End Turn; watches the bar, the hand and the Moxie rails fade in with the first turn instead of appearing on the launch frame | `#SettingsButton`, `#DebugButton`, `#ConvertButton`, `#EndTurnButton` | `Scenes/BattleScene/BattleScene.gd`, `Scenes/BattleScene/HudIntroFade.gd`, `Scenes/HUD/ConvertButton.gd`, `Scenes/HUD/EndTurnButton.gd`, `Scenes/HUD/HudOptionsChrome.gd` | `Tools/scenarios/02_card_drag_and_end_turn.txt`, `GDTest/ConvertButtonTest.gd`, `GDTest/EndTurnButtonTest.gd`, `GDTest/HudIntroFadeTest.gd`, `GDTest/BattleScenePlaytestTest.gd` |
| Card hand | hovers, drags, cancels a drag, merges two cards | `card:N` (e.g. `card:0`), `@x,y` for a board drop point | `Scenes/Cards/CardUI.gd`, `Scenes/Cards/HandBar.gd`, `Scenes/Cards/CardAnimator.gd` | `Tools/scenarios/02_card_drag_and_end_turn.txt`, `GDTest/CardMergeAnimationTest.gd`, `GDTest/CardDrawAnimationTest.gd` |
| Options window | opens Settings, drags its header, switches tabs (General, Hotkeys, Graphics, Sound), scrubs a slider, mutes a bus, rebinds a key, previews a language, cancels | `#SettingsButton`, `field:SettingsPopup:header`, `tab SettingsPopup:<Tab>`, `slider:<Bus>`, `mute:<Bus>`, `keycap:<action>`, `quickcast:<target>`, `field:SettingsPopup:cancel_button` | `Scenes/HUD/SettingsPopup.gd`, `Scenes/HUD/*TabView.gd`, `Scenes/HUD/SettingsRowChrome.gd` | `Tools/scenarios/01_settings_window.txt`, `Tools/scenarios/04_hotkeys_tab_and_cast.txt`, `Tools/scenarios/04_language_preview.txt`, `GDTest/SettingsChromePlaytestTest.gd` |
| Display change & revert | changes fullscreen / resolution / graphics options and answers the keep-it countdown | `#SettingsButton` then the Graphics tab, the revert dialog's buttons | `Scenes/BattleScene/DisplayOptionBinding.gd`, `Scenes/HUD/DisplayRevertDialog.gd` | `Tools/scenarios/04_display_revert.txt`, `Tools/scenarios/05_graphics_page.txt`, `GDTest/DisplayRevertPlaytestTest.gd`, `GDTest/DisplayDebugPlaytestTest.gd` |
| Tester palette (dev) | presses F1 / clicks Debug, moves the panel, clicks a tab (Units, Screen), resets the window | `key F1`, `#DebugButton`, `field:DebugMenuPopup:header`, `tab DebugMenuPopup:<Tab>` | `Scenes/HUD/DebugMenuPopup.gd`, `Managers/DebugCommandRunner.gd` | `Tools/scenarios/03_debug_palette.txt`, `Tools/scenarios/04_display_monitor.txt`, `GDTest/DebugMenuTest.gd` |
| Allies, enemies & Moxie | clicks an ally to open its kit, hovers an enemy's intent, watches an orb charge | `ally:N`, `enemy:N`, `orb:ally:N` | `Scenes/BattleUnit/UnitUI.gd`, `Scenes/HUD/MoxieOrbUI.gd`, `Scenes/HUD/BattleOverlayController.gd` | `Tools/scenarios/07_ally_kit.txt`, `GDTest/AllyKitHitTestTest.gd`, `GDTest/BattleScenePlaytestTest.gd` |
| Skill callout & keywords | hovers a skill to open its card, points at a keyword to chain the glossary | the skill and keyword controls on the board | `Scenes/HUD/SkillTooltipPopup.gd`, `Scenes/HUD/KeywordTooltipStack.gd`, `Scenes/HUD/TooltipInspectionState.gd` | `GDTest/KeywordInspectionTest.gd`, `GDTest/TooltipInspectionPlaytestTest.gd` |
| Deck / Discard piles | opens a pile from the top bar, sorts it, closes it | `#DeckStat`, `#DiscardStat`, the sort buttons (`#SortValue`, `#SortRecent`) | `Scenes/HUD/PileViewerPopup.gd`, `Scenes/BattleScene/PileViewerBinding.gd` | `Tools/scenarios/06_pile_viewer.txt`, `GDTest/PileViewerPlaytestTest.gd` |
| Shared inventory | opens the bag from the top bar, drags/rotates an item onto the grid, stashes it, switches the tray's Items / Stones pile, opens the Craft and Bonus drawers, locks an item in the viewer | `key I`, the grid cells and tiles, `#StashWell`, `#SidebarCraft`, `#SidebarBonus`, `#StashTabStones`, `#InspectorUnlockButton` | `Scenes/HUD/InventoryPopup.gd`, `Scenes/BattleScene/InventoryBinding.gd`, `Scenes/HUD/InventoryGridCanvas.gd`, `Scenes/HUD/InventorySidebar.gd`, `Scenes/HUD/InventoryStashView.gd`, `Scenes/HUD/InventoryInspector.gd`, `Scenes/HUD/InventoryTooltipBuilder.gd`, `Scenes/HUD/InventoryChrome.gd`, `Scenes/HUD/InventoryScreenFit.gd`, `Scenes/HUD/InventoryPopup.tscn` | `Tools/scenarios/08_inventory.txt`, `GDTest/InventoryPlaytestTest.gd`, `GDTest/InventoryWindowPlaytestTest.gd`, `GDTest/InventoryDragPlaytestTest.gd`, `GDTest/InventoryInspectorPlaytestTest.gd`, `GDTest/InventoryViewportPlaytestTest.gd`, `GDTest/InventoryGuardPlaytestTest.gd`, `GDTest/InventoryModalPlaytestTest.gd`, `GDTest/InventoryScreenFitTest.gd`, `GDTest/InventoryTooltipWrapTest.gd`, `GDTest/InventoryStyleTest.gd` |
| Consent gate | answers the first-launch telemetry disclosure | the disclosure's accept / decline buttons | `Scenes/HUD/TelemetryConsentPopup.gd`, `Core/Telemetry/TelemetryConsent.gd` | `GDTest/TelemetryConsentTest.gd`, the default `playtest_runner` run |
| Victory / defeat cutscene | ends the battle | `#EndTurnButton` until the result overlay appears | `Scenes/HUD/BattleResultOverlay.gd`, `Scenes/HUD/BattleResultPrompt.gd` | the victory screen in `snapshot_runner`, `GDTest/BattleEndTest.gd` |
| Battle backdrop & camera | watches the parallax street behind the board; a unit that acts leans the camera in and closes a cinema frame that steps the combat chrome back, a hit the target really feels (a quarter of its bar, or the blow that ends it) shakes the picture, an Ultimate punches in deeper, and an enemy phase holds the planes toward the enemy row until the player's own phase releases them - the pointer is never read, so aiming at the board cannot slide it - drawn as a still backdrop for now: `battle_parallax_stage` ships the street at 100% and `battle_stage_motion` parks every cut, shake, lean and drift in `Data/json/features.json` until the Spine2D portraits land | none: the stage is not clickable by design, and its chrome fade only writes alpha, so the row is listed to be found, not aimed at | `Scenes/BattleScene/BattleStage.gd`, `Scenes/BattleScene/CinematicChrome.gd`, `Scenes/BattleScene/StageBinding.gd`, `Core/Stage/BattleCameraRig.gd`, `Core/Stage/ImpactPolicy.gd`, `Shaders/StageAtmosphere.gdshader` | `GDTest/StageCameraRigTest.gd`, `GDTest/BattleStagePlaytestTest.gd`, `GDTest/ImpactPolicyTest.gd`, `GDTest/CinematicChromeTest.gd`, `02_battle_turn_start.png` in `snapshot_runner` |

## Using a row

1. Find the row by the player's words, not the class name.
2. Run the existing scenario if there is one:
   `godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/<NN>_<name>.txt`
3. If none covers the gesture, copy a script from `Tools/scenarios/`, aim at the targets in
   the row, and keep it — a scenario nobody saved is a check nobody reruns.
4. Lock the behaviour in a `GDTest/` case through the driver (never `pressed.emit()`), so a
   future regression fails a gate instead of needing a person to remember the click.
