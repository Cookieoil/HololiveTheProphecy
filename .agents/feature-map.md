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
| Top bar & end turn | clicks Settings, Debug, End Turn | `#SettingsButton`, `#DebugButton`, `#EndTurnButton` | `Scenes/BattleScene/BattleScene.gd`, `Scenes/HUD/HudOptionsChrome.gd` | `Tools/scenarios/02_card_drag_and_end_turn.txt`, `GDTest/BattleScenePlaytestTest.gd` |
| Card hand | hovers, drags, cancels a drag, merges two cards | `card:N` (e.g. `card:0`), `@x,y` for a board drop point | `Scenes/Cards/CardUI.gd`, `Scenes/Cards/HandBar.gd`, `Scenes/Cards/CardAnimator.gd` | `Tools/scenarios/02_card_drag_and_end_turn.txt`, `GDTest/CardMergeAnimationTest.gd`, `GDTest/CardDrawAnimationTest.gd` |
| Options window | opens Settings, drags its header, switches tabs, scrubs a slider, mutes a bus, cancels | `#SettingsButton`, `field:SettingsPopup:header`, `tab SettingsPopup:<Tab>`, `slider:<Bus>`, `mute:<Bus>`, `field:SettingsPopup:cancel_button` | `Scenes/HUD/SettingsPopup.gd`, `Scenes/HUD/*TabView.gd`, `Scenes/HUD/SettingsRowChrome.gd` | `Tools/scenarios/01_settings_window.txt`, `GDTest/SettingsChromePlaytestTest.gd` |
| Display change & revert | changes fullscreen / resolution and answers the keep-it countdown | `#SettingsButton` then the Graphics tab, the revert dialog's buttons | `Scenes/BattleScene/DisplayOptionBinding.gd`, `Scenes/HUD/DisplayRevertDialog.gd` | `GDTest/DisplayRevertPlaytestTest.gd`, `GDTest/DisplayDebugPlaytestTest.gd` |
| Tester palette (dev) | presses F1 / clicks Debug, moves the panel, clicks a tab | `key F1`, `#DebugButton`, `field:DebugMenuPopup:header`, `tab DebugMenuPopup:<Tab>` | `Scenes/HUD/DebugMenuPopup.gd`, `Managers/DebugCommandRunner.gd` | `Tools/scenarios/03_debug_palette.txt`, `GDTest/DebugMenuTest.gd` |
| Allies, enemies & Moxie | clicks an ally to open its kit, hovers an enemy's intent, watches an orb charge | `ally:N`, `enemy:N`, `orb:ally:N` | `Scenes/BattleUnit/UnitUI.gd`, `Scenes/HUD/MoxieOrbUI.gd`, `Scenes/HUD/BattleOverlayController.gd` | `GDTest/AllyKitHitTestTest.gd`, `GDTest/BattleScenePlaytestTest.gd` |
| Skill callout & keywords | hovers a skill to open its card, points at a keyword to chain the glossary | the skill and keyword controls on the board | `Scenes/HUD/SkillTooltipPopup.gd`, `Scenes/HUD/KeywordTooltipStack.gd`, `Scenes/HUD/TooltipInspectionState.gd` | `GDTest/KeywordInspectionTest.gd`, `GDTest/TooltipInspectionPlaytestTest.gd` |
| Deck / Discard piles | opens a pile from the top bar | the two top-bar pile buttons | `Scenes/HUD/PileViewerPopup.gd`, `Scenes/BattleScene/PileViewerBinding.gd` | `GDTest/PileViewerPlaytestTest.gd` |
| Shared inventory | opens the bag from the top bar, drags an item onto the grid | the top-bar inventory icon | `Scenes/HUD/InventoryPopup.gd`, `Scenes/BattleScene/InventoryBinding.gd`, `Scenes/HUD/InventoryGridCanvas.gd` | `GDTest/InventoryPlaytestTest.gd` |
| Consent gate | answers the first-launch telemetry disclosure | the disclosure's accept / decline buttons | `Scenes/HUD/TelemetryConsentPopup.gd`, `Core/Telemetry/TelemetryConsent.gd` | `GDTest/TelemetryConsentTest.gd`, the default `playtest_runner` run |
| Victory / defeat cutscene | ends the battle | `#EndTurnButton` until the result overlay appears | `Scenes/HUD/BattleResultOverlay.gd`, `Scenes/HUD/BattleResultPrompt.gd` | the victory screen in `snapshot_runner`, `GDTest/BattleEndTest.gd` |

## Using a row

1. Find the row by the player's words, not the class name.
2. Run the existing scenario if there is one:
   `godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/<NN>_<name>.txt`
3. If none covers the gesture, copy a script from `Tools/scenarios/`, aim at the targets in
   the row, and keep it — a scenario nobody saved is a check nobody reruns.
4. Lock the behaviour in a `GDTest/` case through the driver (never `pressed.emit()`), so a
   future regression fails a gate instead of needing a person to remember the click.
