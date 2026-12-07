# Codebase Map — Hololive: The Prophecy

<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd from the first-party sources. -->

```powershell
godot --headless --path . --script res://Tools/gen_code_index.gd       # regenerate
godot --headless --path . --script res://Tools/check_navigation.gd  # staleness gate
```

## How to use this map (overview here, details in their own page)

- **Detail:** section 1 lists every game script and section 2 every test - `class_name`, size, role, and a link to a page with the API and line numbers (sections 4's scenes get their node tree).
- **Find a symbol:** `rg -n '^get_effective_value\t' Docs/symbols.tsv` returns `path:start-end`; drop the `^name\t` anchor to search loosely.
- **Impact of a change:** the `Uses` / `Used by` lines on a script's page, and the emit/listen table in section 3.
- **Balancing:** section 5 lists each JSON file's shape, entry count and keys, so the file rarely has to be opened.
- **Measure it:** `check_navigation.gd -- --benchmark` prints what each recipe above costs to read.

## 1. Game scripts at a glance (162)

| Script | class_name | lines | role |
| --- | --- | --- | --- |
| [`Core/Accessibility/AccessibilityProfile.gd`](map/Core/Accessibility/AccessibilityProfile.md) | `AccessibilityProfile` | 83 | The accessibility preferences currently in force, published… |
| [`Core/Accessibility/AccessibilitySettings.gd`](map/Core/Accessibility/AccessibilitySettings.md) | `AccessibilitySettings` | 242 | The player's accessibility preferences: colour-blind correct… |
| [`Core/Audio/AudioCue.gd`](map/Core/Audio/AudioCue.md) | `AudioCue` | 53 | One playable sound: the stream variants, the bus it belongs… |
| [`Core/Audio/AudioSettings.gd`](map/Core/Audio/AudioSettings.md) | `AudioSettings` | 250 | The player's mixer settings, plus the maths that turns them… |
| [`Core/Audio/SoundBank.gd`](map/Core/Audio/SoundBank.md) | `SoundBank` | 50 | Semantic catalogue of every sound the game can play, keyed b… |
| [`Core/Card.gd`](map/Core/Card.md) | `Card` | 92 | One card in a deck. An instance is created and destroyed as… |
| [`Core/DataLoader.gd`](map/Core/DataLoader.md) | `DataLoader` | 572 | Runtime loader for the game data JSON files in res://Data/js… |
| [`Core/DiceRoller.gd`](map/Core/DiceRoller.md) | `DiceRoller` | 16 | Static utility for dice rolls. Every roll takes the run's ge… |
| [`Core/EnemyIntent.gd`](map/Core/EnemyIntent.md) | `EnemyIntent` | 60 | Pre-rolled intent for one enemy this turn. Created at step 1… |
| [`Core/FeatureFlags.gd`](map/Core/FeatureFlags.md) | `FeatureFlags` | 328 | Registry and deterministic evaluator for staged feature flag… |
| [`Core/GameState.gd`](map/Core/GameState.md) | `GameState` | 881 | Pure game state. No nodes, no signals, no rendering. All mut… |
| [`Core/GameUI.gd`](map/Core/GameUI.md) | `GameUI` | 103 | Abstract UI interface the GameManager talks to. Implemented… |
| [`Core/Gameplay/BattleSpeedProfile.gd`](map/Core/Gameplay/BattleSpeedProfile.md) | `BattleSpeedProfile` | 71 | How fast the battle plays, published as static state so a le… |
| [`Core/Gameplay/GameplaySettings.gd`](map/Core/Gameplay/GameplaySettings.md) | `GameplaySettings` | 172 | The player's gameplay preferences, starting with Battle Spee… |
| [`Core/Graphics/DisplayModePlan.gd`](map/Core/Graphics/DisplayModePlan.md) | `DisplayModePlan` | 196 | The window one display record asks for, worked out against t… |
| [`Core/Graphics/FontOversampling.gd`](map/Core/Graphics/FontOversampling.md) | `FontOversampling` | 61 | How much denser than the window a glyph atlas has to be rast… |
| [`Core/Graphics/GraphicsSettings.gd`](map/Core/Graphics/GraphicsSettings.md) | `GraphicsSettings` | 390 | The player's display preferences: fullscreen, monitor, resol… |
| [`Core/Hooks/CombatModifier.gd`](map/Core/Hooks/CombatModifier.md) | `CombatModifier` | 104 | Base class for anything that changes how a combat number res… |
| [`Core/Hooks/HookEvent.gd`](map/Core/Hooks/HookEvent.md) | `HookEvent` | 138 | Something that just happened, on its way to every modifier t… |
| [`Core/Hooks/HookPipeline.gd`](map/Core/Hooks/HookPipeline.md) | `HookPipeline` | 97 | The one place a combat number is modified and a combat event… |
| [`Core/Hooks/InventoryLoadout.gd`](map/Core/Hooks/InventoryLoadout.md) | `InventoryLoadout` | 59 | Turns the items sitting in a run's bag into the modifiers th… |
| [`Core/Hooks/ItemModifier.gd`](map/Core/Hooks/ItemModifier.md) | `ItemModifier` | 122 | One item sitting in the squad's bag, presented as a pipeline… |
| [`Core/Hooks/ModifierKeys.gd`](map/Core/Hooks/ModifierKeys.md) | `ModifierKeys` | 96 | The keys a *definition* uses to change a combat number, and… |
| [`Core/Hooks/ModifierQuery.gd`](map/Core/Hooks/ModifierQuery.md) | `ModifierQuery` | 121 | One combat number on its way through the modifier pipeline.… |
| [`Core/Hooks/StatusModifierAdapter.gd`](map/Core/Hooks/StatusModifierAdapter.md) | `StatusModifierAdapter` | 118 | One unit's active statuses, presented as pipeline modifiers.… |
| [`Core/Hooks/UnitValueModifier.gd`](map/Core/Hooks/UnitValueModifier.md) | `UnitValueModifier` | 36 | One unit's `value_modifier` field, presented as a pipeline m… |
| [`Core/Input/ControllerSettings.gd`](map/Core/Input/ControllerSettings.md) | `ControllerSettings` | 421 | The player's gamepad bindings, plus the switch that turns ga… |
| [`Core/Input/HotkeySettings.gd`](map/Core/Input/HotkeySettings.md) | `HotkeySettings` | 518 | The player's keyboard bindings, plus the quick-cast rules th… |
| [`Core/Input/SteamInputDetector.gd`](map/Core/Input/SteamInputDetector.md) | `SteamInputDetector` | 327 | Answers one question: does Steam Input own this player's con… |
| [`Core/Inventory/CompiledItemEffect.gd`](map/Core/Inventory/CompiledItemEffect.md) | `CompiledItemEffect` | 59 | One bag item folded into what it actually does: the numbers… |
| [`Core/Inventory/GridInventory.gd`](map/Core/Inventory/GridInventory.md) | `GridInventory` | 461 | The squad's shared bag: a fixed grid every placed item sits… |
| [`Core/Inventory/InventorySockets.gd`](map/Core/Inventory/InventorySockets.md) | `InventorySockets` | 93 | The two calls the bag window needs to move a stone between t… |
| [`Core/Inventory/ItemDefinition.gd`](map/Core/Inventory/ItemDefinition.md) | `ItemDefinition` | 263 | One entry of `res://Data/json/items.json`: what an item is c… |
| [`Core/Inventory/ItemShape.gd`](map/Core/Inventory/ItemShape.md) | `ItemShape` | 121 | The cells of the inventory grid an item occupies, as offsets… |
| [`Core/Inventory/PlacedItem.gd`](map/Core/Inventory/PlacedItem.md) | `PlacedItem` | 108 | One item instance the bag owns: which definition it is, wher… |
| [`Core/Inventory/StoneEffect.gd`](map/Core/Inventory/StoneEffect.md) | `StoneEffect` | 431 | The vocabulary a completed item and a stone share, and the c… |
| [`Core/Inventory/StoneRunner.gd`](map/Core/Inventory/StoneRunner.md) | `StoneRunner` | 212 | Runs a compiled item effect when something happens on the bo… |
| [`Core/Inventory/StoneText.gd`](map/Core/Inventory/StoneText.md) | `StoneText` | 313 | Turns a compiled item effect into the sentence the inventory… |
| [`Core/Localization/FontFallbackPlan.gd`](map/Core/Localization/FontFallbackPlan.md) | `FontFallbackPlan` | 257 | The scripts the interface has to draw, and the font layers t… |
| [`Core/Localization/LanguageSettings.gd`](map/Core/Localization/LanguageSettings.md) | `LanguageSettings` | 215 | The player's interface language and the sample copy the Gene… |
| [`Core/Localization/TranslationLoader.gd`](map/Core/Localization/TranslationLoader.md) | `TranslationLoader` | 188 | Registers the catalogs in `Data/Localization/` with Godot's… |
| [`Core/PileSummary.gd`](map/Core/PileSummary.md) | `PileSummary` | 152 | Read-only views of the cards a battle is holding, for the pi… |
| [`Core/RunRng.gd`](map/Core/RunRng.md) | `RunRng` | 71 | Named, deterministic random streams: one generator per purpo… |
| [`Core/Save/RunCheckpoint.gd`](map/Core/Save/RunCheckpoint.md) | `RunCheckpoint` | 66 | Binds one run to the checkpoint file it is kept in: it captu… |
| [`Core/Save/RunSaveSerializer.gd`](map/Core/Save/RunSaveSerializer.md) | `RunSaveSerializer` | 724 | Turns one run into a plain dictionary and a plain dictionary… |
| [`Core/Save/RunSaveStore.gd`](map/Core/Save/RunSaveStore.md) | `RunSaveStore` | 176 | Crash-safe storage for the run checkpoint: one JSON file und… |
| [`Core/Telemetry/HttpBatchSink.gd`](map/Core/Telemetry/HttpBatchSink.md) | `HttpBatchSink` | 51 | Stage 2 telemetry sink: the same crash-safe, per-event spool… |
| [`Core/Telemetry/JsonlFileSink.gd`](map/Core/Telemetry/JsonlFileSink.md) | `JsonlFileSink` | 128 | Stage 1 telemetry sink: appends one JSON object per line to… |
| [`Core/Telemetry/TelemetryConsent.gd`](map/Core/Telemetry/TelemetryConsent.md) | `TelemetryConsent` | 197 | Explicit opt-in gate for gameplay telemetry. The player is a… |
| [`Core/Telemetry/TelemetryDecision.gd`](map/Core/Telemetry/TelemetryDecision.md) | `TelemetryDecision` | 213 | Pure shapers for one recorded decision: what the player coul… |
| [`Core/Telemetry/TelemetrySchema.gd`](map/Core/Telemetry/TelemetrySchema.md) | `TelemetrySchema` | 310 | Pure serialisers that turn live game objects into the plain… |
| [`Core/Telemetry/TelemetrySink.gd`](map/Core/Telemetry/TelemetrySink.md) | `TelemetrySink` | 30 | Abstract destination for telemetry events. The recorder neve… |
| [`Core/Unit.gd`](map/Core/Unit.md) | `Unit` | 396 | Runtime instance of a unit on the board. Mutable HP/Shield s… |
| [`Core/UnitData.gd`](map/Core/UnitData.md) | `UnitData` | 17 | Template definition for a unit type. |
| [`Data/gameDatabase.gd`](map/Data/gameDatabase.md) | `GameDatabase` | 40 | Skill definitions keyed by skill_id (effects embedded). |
| [`Managers/AudioManager.gd`](map/Managers/AudioManager.md) | `AudioManager` | 376 | The one node that owns sound: it applies the player's mixer… |
| [`Managers/ColorUtils.gd`](map/Managers/ColorUtils.md) | `ColorUtils` | 36 | Color definitions for BBCode |
| [`Managers/DebugCommandRunner.gd`](map/Managers/DebugCommandRunner.md) | `DebugCommandRunner` | 398 | Tester-only mutations behind the in-game Debug menu (Scenes/… |
| [`Managers/EventBus.gd`](map/Managers/EventBus.md) | — | 30 | This is used as a global signal bus. Add as an Autoload. Use… |
| [`Managers/GameManager.gd`](map/Managers/GameManager.md) | `GameManager` | 901 | Orchestrates the full game loop. Holds GameState + GameUI re… |
| [`Managers/SkillContextFactory.gd`](map/Managers/SkillContextFactory.md) | `SkillContextFactory` | 125 | Builds the SkillContext a skill resolves against, with the a… |
| [`Managers/TelemetryManager.gd`](map/Managers/TelemetryManager.md) | `TelemetryManager` | 850 | Records every decision a player makes, for game design and b… |
| [`Managers/TelemetryUploader.gd`](map/Managers/TelemetryUploader.md) | `TelemetryUploader` | 652 | Drains the telemetry outbox to the metric server, in the bac… |
| [`Scenes/BattleScene/BattleControllerInput.gd`](map/Scenes/BattleScene/BattleControllerInput.md) | `BattleControllerInput` | 536 | Turns a gamepad press into a battle decision, and keeps the… |
| [`Scenes/BattleScene/BattleHotkeyController.gd`](map/Scenes/BattleScene/BattleHotkeyController.md) | `BattleHotkeyController` | 340 | Turns a key press into a battle decision, and keeps the keyb… |
| [`Scenes/BattleScene/BattleScene.gd`](map/Scenes/BattleScene/BattleScene.md) | `BattleScene` | 892 | extends GameUI, 2 signal(s), 18 export(s), 66 function(s) |
| [`Scenes/BattleScene/ConsentGateBinding.gd`](map/Scenes/BattleScene/ConsentGateBinding.md) | `ConsentGateBinding` | 88 | The launch-time telemetry disclosure, and the outbox uploade… |
| [`Scenes/BattleScene/ControllerOptionBinding.gd`](map/Scenes/BattleScene/ControllerOptionBinding.md) | `ControllerOptionBinding` | 144 | Owns the controller half of the options window: the Controll… |
| [`Scenes/BattleScene/DisplayOptionBinding.gd`](map/Scenes/BattleScene/DisplayOptionBinding.md) | `DisplayOptionBinding` | 694 | Owns the display and accessibility halves of the options win… |
| [`Scenes/BattleScene/DisplayScaleKeeper.gd`](map/Scenes/BattleScene/DisplayScaleKeeper.md) | `DisplayScaleKeeper` | 99 | Notices the player moving the game window to another monitor… |
| [`Scenes/BattleScene/DisplayWindowBackend.gd`](map/Scenes/BattleScene/DisplayWindowBackend.md) | `DisplayWindowBackend` | 244 | Every window call one display change makes, in the one order… |
| [`Scenes/BattleScene/GeneralOptionBinding.gd`](map/Scenes/BattleScene/GeneralOptionBinding.md) | `GeneralOptionBinding` | 240 | Owns the General page of the options window: the LanguageSet… |
| [`Scenes/BattleScene/InventoryBinding.gd`](map/Scenes/BattleScene/InventoryBinding.md) | `InventoryBinding` | 236 | Opens the shared inventory from a top-bar icon button. The b… |
| [`Scenes/BattleScene/PauseMenuBinding.gd`](map/Scenes/BattleScene/PauseMenuBinding.md) | `PauseMenuBinding` | 140 | The pause menu behind the top bar's Settings icon and the Es… |
| [`Scenes/BattleScene/PileViewerBinding.gd`](map/Scenes/BattleScene/PileViewerBinding.md) | `PileViewerBinding` | 295 | Opens the Deck / Discard pile viewer from the two top-bar st… |
| [`Scenes/BattleScene/RunSaveBinding.gd`](map/Scenes/BattleScene/RunSaveBinding.md) | `RunSaveBinding` | 161 | Offers a stored run at launch, and keeps the run checkpoint… |
| [`Scenes/BattleUnit/SpinePortrait.gd`](map/Scenes/BattleUnit/SpinePortrait.md) | `SpinePortrait` | 663 | A unit's Spine portrait, plus the queue that plays its actio… |
| [`Scenes/BattleUnit/StatusIconCatalog.gd`](map/Scenes/BattleUnit/StatusIconCatalog.md) | `StatusIconCatalog` | 345 | Catalog for character buff/debuff status icons (separate fro… |
| [`Scenes/BattleUnit/UnitHealthBar.gd`](map/Scenes/BattleUnit/UnitHealthBar.md) | `UnitHealthBar` | 560 | Owns the HP / shield bar of one `UnitUI`: the display lag be… |
| [`Scenes/BattleUnit/UnitStatusStrip.gd`](map/Scenes/BattleUnit/UnitStatusStrip.md) | `UnitStatusStrip` | 199 | Owns the status badge strip of one `UnitUI`: which statuses… |
| [`Scenes/BattleUnit/UnitUI.gd`](map/Scenes/BattleUnit/UnitUI.md) | `UnitUI` | 899 | extends PanelContainer, 6 signal(s), 12 export(s), 58 functi… |
| [`Scenes/Cards/CardAnimator.gd`](map/Scenes/Cards/CardAnimator.md) | `CardAnimator` | 580 | Owns the fake-3D deal flight and the two-card merge choreogr… |
| [`Scenes/Cards/CardDrag.gd`](map/Scenes/Cards/CardDrag.md) | `CardDrag` | 12 | Payload for all card drag operations. Consumed by: CardUI (m… |
| [`Scenes/Cards/CardFace.gd`](map/Scenes/Cards/CardFace.md) | `CardFace` | 213 | The drawn half of a card: one frame, one value line, one sta… |
| [`Scenes/Cards/CardIconCatalog.gd`](map/Scenes/Cards/CardIconCatalog.md) | `CardIconCatalog` | 14 | Central skill-type icon registry for cards / skill previews.… |
| [`Scenes/Cards/CardSurfaceRig.gd`](map/Scenes/Cards/CardSurfaceRig.md) | `CardSurfaceRig` | 135 | The offscreen half of a fake-3D card: a SubViewport holding… |
| [`Scenes/Cards/CardUI.gd`](map/Scenes/Cards/CardUI.md) | `CardUI` | 757 | Visual representation of one Card in hand. Drag source (play… |
| [`Scenes/Cards/ForgePlate.gd`](map/Scenes/Cards/ForgePlate.md) | `ForgePlate` | 113 | One of the two cards in a merge, drawn as a real fake-3D qua… |
| [`Scenes/Cards/HandBar.gd`](map/Scenes/Cards/HandBar.md) | `HandBar` | 441 | Bottom-edge hand of cards. View-only: it animates, GameManag… |
| [`Scenes/HUD/AccessibilityTabView.gd`](map/Scenes/HUD/AccessibilityTabView.md) | `AccessibilityTabView` | 246 | The Accessibility page of the options window: colour-blind c… |
| [`Scenes/HUD/AllyKitHitTest.gd`](map/Scenes/HUD/AllyKitHitTest.md) | `AllyKitHitTest` | 28 | Which ally a click landed on, and whether that click is real… |
| [`Scenes/HUD/BattleOverlayController.gd`](map/Scenes/HUD/BattleOverlayController.md) | `BattleOverlayController` | 901 | Builds E1–E3 on the left, A1–A3 on the right, manages the to… |
| [`Scenes/HUD/BattleResultOverlay.gd`](map/Scenes/HUD/BattleResultOverlay.md) | `BattleResultOverlay` | 381 | End-of-battle cutscene, staged like a big-budget result scre… |
| [`Scenes/HUD/BattleResultPrompt.gd`](map/Scenes/HUD/BattleResultPrompt.md) | `BattleResultPrompt` | 179 | The end screen's action prompt, drawn the way big-budget men… |
| [`Scenes/HUD/CanvasDropdown.gd`](map/Scenes/HUD/CanvasDropdown.md) | `CanvasDropdown` | 394 | A drop-down that draws its list on the board's own canvas in… |
| [`Scenes/HUD/ColorblindOverlay.gd`](map/Scenes/HUD/ColorblindOverlay.md) | `ColorblindOverlay` | 72 | Full-screen colour-blind correction, drawn above every other… |
| [`Scenes/HUD/ControllerTabView.gd`](map/Scenes/HUD/ControllerTabView.md) | `ControllerTabView` | 452 | The Controller page of the options window: the on/off switch… |
| [`Scenes/HUD/DebugMenuPopup.gd`](map/Scenes/HUD/DebugMenuPopup.md) | `DebugMenuPopup` | 842 | Tester-only tool palette for the battle scene. Every button… |
| [`Scenes/HUD/DisplayRevertDialog.gd`](map/Scenes/HUD/DisplayRevertDialog.md) | `DisplayRevertDialog` | 306 | Confirms a display-mode change before keeping it. Fullscreen… |
| [`Scenes/HUD/FoldSection.gd`](map/Scenes/HUD/FoldSection.md) | `FoldSection` | 142 | A headed section a player can fold away: the band is the cli… |
| [`Scenes/HUD/GeneralTabView.gd`](map/Scenes/HUD/GeneralTabView.md) | `GeneralTabView` | 314 | The General page of the options window: the interface langua… |
| [`Scenes/HUD/GraphicsTabView.gd`](map/Scenes/HUD/GraphicsTabView.md) | `GraphicsTabView` | 417 | The Graphics page of the options window: fullscreen, monitor… |
| [`Scenes/HUD/HotkeysTabView.gd`](map/Scenes/HUD/HotkeysTabView.md) | `HotkeysTabView` | 533 | The Hotkeys page of the options window: one keycap per actio… |
| [`Scenes/HUD/HudOptionsChrome.gd`](map/Scenes/HUD/HudOptionsChrome.md) | `HudOptionsChrome` | 208 | The chrome the options surfaces share: the heading band abov… |
| [`Scenes/HUD/HudTooltip.gd`](map/Scenes/HUD/HudTooltip.md) | `HudTooltip` | 90 | Marks a top-bar widget (or the Debug button) as one that des… |
| [`Scenes/HUD/HudTooltipOverlay.gd`](map/Scenes/HUD/HudTooltipOverlay.md) | `HudTooltipOverlay` | 237 | Draws every hover tooltip in the game on the board's own can… |
| [`Scenes/HUD/InventoryBenchView.gd`](map/Scenes/HUD/InventoryBenchView.md) | `InventoryBenchView` | 275 | The crafting bench: one card per recipe, the ones the bag al… |
| [`Scenes/HUD/InventoryBonusView.gd`](map/Scenes/HUD/InventoryBonusView.md) | `InventoryBonusView` | 81 | The squad bonus: what the items placed in the bag add to eve… |
| [`Scenes/HUD/InventoryChrome.gd`](map/Scenes/HUD/InventoryChrome.md) | `InventoryChrome` | 61 | The boxes the shared inventory draws its surfaces with: the… |
| [`Scenes/HUD/InventoryGridCanvas.gd`](map/Scenes/HUD/InventoryGridCanvas.md) | `InventoryGridCanvas` | 464 | The drawn half of the shared inventory: one cell per grid sq… |
| [`Scenes/HUD/InventoryHeldPreview.gd`](map/Scenes/HUD/InventoryHeldPreview.md) | `InventoryHeldPreview` | 318 | The piece a player is carrying, drawn under the pointer inst… |
| [`Scenes/HUD/InventoryInspector.gd`](map/Scenes/HUD/InventoryInspector.md) | `InventoryInspector` | 386 | The panel that explains one item: the item's own art and its… |
| [`Scenes/HUD/InventoryItemVisuals.gd`](map/Scenes/HUD/InventoryItemVisuals.md) | `InventoryItemVisuals` | 273 | The small factories the shared inventory draws its items wit… |
| [`Scenes/HUD/InventoryPopup.gd`](map/Scenes/HUD/InventoryPopup.md) | `InventoryPopup` | 893 | The shared inventory window: the grid the squad is packing,… |
| [`Scenes/HUD/InventoryStashView.gd`](map/Scenes/HUD/InventoryStashView.md) | `InventoryStashView` | 287 | The stash tray: the items the bag has no room for yet, where… |
| [`Scenes/HUD/ItemShapeIcon.gd`](map/Scenes/HUD/ItemShapeIcon.md) | `ItemShapeIcon` | 85 | A polyomino silhouette at a fixed cell size: the footprint a… |
| [`Scenes/HUD/KeywordTooltipStack.gd`](map/Scenes/HUD/KeywordTooltipStack.md) | `KeywordTooltipStack` | 372 | The glossary cards chained beside an open skill callout. One… |
| [`Scenes/HUD/MoxieOrbUI.gd`](map/Scenes/HUD/MoxieOrbUI.md) | `MoxieOrbUI` | 602 | extends Control, 3 signal(s), 1 export(s), 30 function(s) |
| [`Scenes/HUD/OutlineGlow.gd`](map/Scenes/HUD/OutlineGlow.md) | `OutlineGlow` | 262 | outer light border with scrolling sub-surface energy texture… |
| [`Scenes/HUD/PauseMenuOverlay.gd`](map/Scenes/HUD/PauseMenuOverlay.md) | `PauseMenuOverlay` | 353 | The pause menu: the short stack of actions a player reaches… |
| [`Scenes/HUD/PileViewerPopup.gd`](map/Scenes/HUD/PileViewerPopup.md) | `PileViewerPopup` | 781 | The Deck / Discard pile viewer, opened from the two top-bar… |
| [`Scenes/HUD/ResumeRunPrompt.gd`](map/Scenes/HUD/ResumeRunPrompt.md) | `ResumeRunPrompt` | 196 | The launch-time offer to continue the run the player was in.… |
| [`Scenes/HUD/SettingsPopup.gd`](map/Scenes/HUD/SettingsPopup.md) | `SettingsPopup` | 863 | The options window, opened from the top bar's Settings icon.… |
| [`Scenes/HUD/SettingsRowChrome.gd`](map/Scenes/HUD/SettingsRowChrome.md) | `SettingsRowChrome` | 339 | Shared row chrome for the record-backed options pages. Graph… |
| [`Scenes/HUD/SkillTooltipPopup.gd`](map/Scenes/HUD/SkillTooltipPopup.md) | `SkillTooltipPopup` | 430 | A term the player pointed at inside the body, so its card ca… |
| [`Scenes/HUD/SoundTabView.gd`](map/Scenes/HUD/SoundTabView.md) | `SoundTabView` | 312 | The Sound page of the options window: one row per audio bus,… |
| [`Scenes/HUD/TelemetryConsentPopup.gd`](map/Scenes/HUD/TelemetryConsentPopup.md) | `TelemetryConsentPopup` | 334 | First-launch disclosure for gameplay telemetry: a full-scree… |
| [`Scenes/HUD/TooltipIconCatalog.gd`](map/Scenes/HUD/TooltipIconCatalog.md) | `TooltipIconCatalog` | 375 | Inline icon registry for tooltip descriptions (SkillTooltipP… |
| [`Scenes/HUD/TooltipIconEntry.gd`](map/Scenes/HUD/TooltipIconEntry.md) | `TooltipIconEntry` | 129 | One tooltip keyword/icon rule, consumed by TooltipIconCatalo… |
| [`Scenes/HUD/TooltipInspectionState.gd`](map/Scenes/HUD/TooltipInspectionState.md) | `TooltipInspectionState` | 262 | What an open skill callout is doing, and when it belongs off… |
| [`Skills/EffectBlock.gd`](map/Skills/EffectBlock.md) | `EffectBlock` | 662 | The universal data skill effect component Use configureble r… |
| [`Skills/KeywordGlossary.gd`](map/Skills/KeywordGlossary.md) | `KeywordGlossary` | 459 | The keyword cards a skill callout chains into. One table nam… |
| [`Skills/SkillContext.gd`](map/Skills/SkillContext.md) | `SkillContext` | 66 | Runtime context passed to every EffectBlock.execute(). Three… |
| [`Skills/SkillData.gd`](map/Skills/SkillData.md) | `SkillData` | 71 | Defines one skill slot (Skill 1 or Skill 2) on a unit Holds… |
| [`Skills/SkillEffect.gd`](map/Skills/SkillEffect.md) | `SkillEffect` | 17 | Abstract base for all skill effect components. Subclasses ov… |
| [`Skills/SkillPreviewFormatter.gd`](map/Skills/SkillPreviewFormatter.md) | `SkillPreviewFormatter` | 535 | extends RefCounted, 24 function(s) |
| [`Tools/BattleSimulator.gd`](map/Tools/BattleSimulator.md) | `BattleSimulator` | 365 | Drives a whole battle headlessly through the GameUI contract… |
| [`Tools/CodeIndexParser.gd`](map/Tools/CodeIndexParser.md) | `CodeIndexParser` | 872 | Pure parsing layer behind Tools/gen_code_index.gd. Every fun… |
| [`Tools/DiffReviewFormatter.gd`](map/Tools/DiffReviewFormatter.md) | `DiffReviewFormatter` | 216 | Rendering layer behind Tools/review_diff.gd. Turns the plain… |
| [`Tools/DiffReviewParser.gd`](map/Tools/DiffReviewParser.md) | `DiffReviewParser` | 860 | Pure review layer behind Tools/review_diff.gd. Every functio… |
| [`Tools/FontProbe.gd`](map/Tools/FontProbe.md) | — | 478 | Measures how sharp the project's UI text is at each canvas s… |
| [`Tools/GameDataValidator.gd`](map/Tools/GameDataValidator.md) | `GameDataValidator` | 885 | Pure schema and semantic rules for the game data in res://Da… |
| [`Tools/ItemRules.gd`](map/Tools/ItemRules.md) | `ItemRules` | 686 | The data gate's inventory chapter: the rules `res://Data/jso… |
| [`Tools/PlaytestActions.gd`](map/Tools/PlaytestActions.md) | `PlaytestActions` | 290 | Pure parser for a playtest action script: a list of things a… |
| [`Tools/PlaytestRunner.gd`](map/Tools/PlaytestRunner.md) | — | 901 | Opens the real battle scene and plays it with real mouse and… |
| [`Tools/ReportsDir.gd`](map/Tools/ReportsDir.md) | `ReportsDir` | 76 | Prepares the throwaway `reports/` directory a capturing tool… |
| [`Tools/SnapshotRunner.gd`](map/Tools/SnapshotRunner.md) | — | 623 | Renders the canonical battle screens to PNGs for the "align… |
| [`Tools/TriageParser.gd`](map/Tools/TriageParser.md) | `TriageParser` | 477 | Pure task-intake layer behind Tools/triage.gd: "forward pres… |
| [`Tools/UiInteractionDriver.gd`](map/Tools/UiInteractionDriver.md) | `UiInteractionDriver` | 528 | Drives a live UI with real pointer and keyboard events and r… |
| [`Tools/ValidationReporter.gd`](map/Tools/ValidationReporter.md) | `ValidationReporter` | 225 | GitHub Actions reporting for the game-data validator: workfl… |
| [`Tools/check_navigation.gd`](map/Tools/check_navigation.md) | — | 779 | Test harness for the generated navigation set in Docs/. Two… |
| [`Tools/check_scripts.gd`](map/Tools/check_scripts.md) | — | 82 | Headless compile gate: loads every project GDScript outside… |
| [`Tools/check_spine_runtime.gd`](map/Tools/check_spine_runtime.md) | — | 139 | Headless link and compatibility gate for the spine-godot GDE… |
| [`Tools/dataBuilder.gd`](map/Tools/dataBuilder.md) | `DataBuilder` | 830 | Converts the bulk-entry workbook (res://Data/xlsx/game_data.… |
| [`Tools/export_xlsx_to_json.gd`](map/Tools/export_xlsx_to_json.md) | — | 35 | Headless Excel -> JSON exporter for the game data pipeline.… |
| [`Tools/gen_code_index.gd`](map/Tools/gen_code_index.md) | — | 801 | Headless symbol-index generator for this repository. Parses… |
| [`Tools/gen_ui_theme.gd`](map/Tools/gen_ui_theme.md) | — | 148 | Writes `res://Scenes/HUD/UiTheme.tres`: the project theme, w… |
| [`Tools/review_diff.gd`](map/Tools/review_diff.md) | — | 155 | Second-pass reviewer for a branch: summarises the diff and f… |
| [`Tools/simulate_runs.gd`](map/Tools/simulate_runs.md) | — | 172 | Replays a run seed headlessly, or sweeps a range of seeds, a… |
| [`Tools/triage.gd`](map/Tools/triage.md) | — | 212 | Forward pressure: turns evidence into agent-ready task issue… |
| [`Tools/validate_gameData.gd`](map/Tools/validate_gameData.md) | `GameDataValidatorRunner` | 385 | Headless, offline validator for the whole game-data pipeline… |
| [`Tools/xlsx_reader.gd`](map/Tools/xlsx_reader.md) | `XlsxReader` | 173 | Reads an .xlsx workbook (a zip of XML parts) into { sheet_na… |

## 2. Tests at a glance (90)

| Script | class_name | lines | role |
| --- | --- | --- | --- |
| [`GDTest/AccessibilityPlaytestTest.gd`](map/GDTest/AccessibilityPlaytestTest.md) | `AccessibilityPlaytestTest` | 189 | Locks the three accessibility switches through the only rout… |
| [`GDTest/AccessibilityProfileCoverageTest.gd`](map/GDTest/AccessibilityProfileCoverageTest.md) | `AccessibilityProfileCoverageTest` | 230 | Locks the reach of Core/Accessibility/AccessibilityProfile.g… |
| [`GDTest/AccessibilitySettingsTest.gd`](map/GDTest/AccessibilitySettingsTest.md) | `AccessibilitySettingsTest` | 213 | Locks the accessibility record and the static profile a leaf… |
| [`GDTest/AgentReferenceLibraryTest.gd`](map/GDTest/AgentReferenceLibraryTest.md) | `AgentReferenceLibraryTest` | 156 | Locks the agent reference library: `GLOSSARY.md` and the `.a… |
| [`GDTest/AllyKitHitTestTest.gd`](map/GDTest/AllyKitHitTestTest.md) | `AllyKitHitTestTest` | 55 | Locks down which board click opens an ally's kit: the unit u… |
| [`GDTest/AllyKitTest.gd`](map/GDTest/AllyKitTest.md) | `AllyKitTest` | 285 | Tests for the MOBA-style pure-skill rework of all ally kits.… |
| [`GDTest/AudioSystemTest.gd`](map/GDTest/AudioSystemTest.md) | `AudioSystemTest` | 770 | Locks the audio system end to end: - the settings model: def… |
| [`GDTest/BattleControllerPlaytestTest.gd`](map/GDTest/BattleControllerPlaytestTest.md) | `BattleControllerPlaytestTest` | 258 | Locks the player's own pad route through the battle scene: m… |
| [`GDTest/BattleEndTest.gd`](map/GDTest/BattleEndTest.md) | `BattleEndTest` | 687 | Locks the end of a battle: - a unit that dies never keeps Mo… |
| [`GDTest/BattleOverlayControllerTest.gd`](map/GDTest/BattleOverlayControllerTest.md) | `BattleOverlayControllerTest` | 143 | Locks how the overlay finds the scene it belongs to. `Battle… |
| [`GDTest/BattleScenePlaytestTest.gd`](map/GDTest/BattleScenePlaytestTest.md) | `BattleScenePlaytestTest` | 901 | Locks the player's own route through the battle scene: mount… |
| [`GDTest/CanvasDropdownPlaytestTest.gd`](map/GDTest/CanvasDropdownPlaytestTest.md) | `CanvasDropdownPlaytestTest` | 216 | Locks the drop-down that is drawn on the board instead of in… |
| [`GDTest/CardDrawAnimationTest.gd`](map/GDTest/CardDrawAnimationTest.md) | `CardDrawAnimationTest` | 409 | Locks in the fake-3D card draw: - every CardUI owns its own… |
| [`GDTest/CardFlashPolicyTest.gd`](map/GDTest/CardFlashPolicyTest.md) | `CardFlashPolicyTest` | 105 | Locks in *who caused it* when the game reveals hand cards it… |
| [`GDTest/CardMergeAnimationTest.gd`](map/GDTest/CardMergeAnimationTest.md) | `CardMergeAnimationTest` | 691 | Locks in the merge: the card the player was carrying is pick… |
| [`GDTest/CardTest.gd`](map/GDTest/CardTest.md) | `CardTest` | 25 | This is the GDUnit test for Card class |
| [`GDTest/CardUITest.gd`](map/GDTest/CardUITest.md) | `CardUITest` | 117 | Tests for CardUI's runtime card feedback: the delayed value-… |
| [`GDTest/CodeIndexTest.gd`](map/GDTest/CodeIndexTest.md) | `CodeIndexTest` | 393 | Fixture tests for Tools/CodeIndexParser.gd, the pure parsing… |
| [`GDTest/ColorUtilsTest.gd`](map/GDTest/ColorUtilsTest.md) | `ColorUtilsTest` | 23 | Locks the colour helper down as a `class_name` static utilit… |
| [`GDTest/ColorblindOverlayTest.gd`](map/GDTest/ColorblindOverlayTest.md) | `ColorblindOverlayTest` | 71 | Locks the full-screen correction layer's off/on contract: th… |
| [`GDTest/ControllerSettingsTest.gd`](map/GDTest/ControllerSettingsTest.md) | `ControllerSettingsTest` | 191 | Locks the gamepad-bindings model (Core/Input/ControllerSetti… |
| [`GDTest/DataLoaderTest.gd`](map/GDTest/DataLoaderTest.md) | `DataLoaderTest` | 240 | Locks how DataLoader turns config.json into the runtime conf… |
| [`GDTest/DebugCommandRunnerTest.gd`](map/GDTest/DebugCommandRunnerTest.md) | `DebugCommandRunnerTest` | 149 | Locks the seams of Managers/DebugCommandRunner.gd that the t… |
| [`GDTest/DebugFlagsTest.gd`](map/GDTest/DebugFlagsTest.md) | `DebugFlagsTest` | 84 | Locks the debug palette's Flags tab (Scenes/HUD/DebugMenuPop… |
| [`GDTest/DebugMenuTest.gd`](map/GDTest/DebugMenuTest.md) | `DebugMenuTest` | 888 | Locks the tester debug tools (Debug button -> DebugMenuPopup… |
| [`GDTest/DeterminismTest.gd`](map/GDTest/DeterminismTest.md) | `DeterminismTest` | 418 | Locks the property the whole telemetry story rests on: a bat… |
| [`GDTest/DiffReviewCommentTest.gd`](map/GDTest/DiffReviewCommentTest.md) | `DiffReviewCommentTest` | 114 | Fixture tests for the comment-hygiene rule in Tools/DiffRevi… |
| [`GDTest/DiffReviewTest.gd`](map/GDTest/DiffReviewTest.md) | `DiffReviewTest` | 848 | Fixture tests for the review layer behind Tools/review_diff.… |
| [`GDTest/DisplayDebugPlaytestTest.gd`](map/GDTest/DisplayDebugPlaytestTest.md) | `DisplayDebugPlaytestTest` | 294 | Locks the tester's own route to a vertical-monitor reproduct… |
| [`GDTest/DisplayModePlanTest.gd`](map/GDTest/DisplayModePlanTest.md) | `DisplayModePlanTest` | 268 | Locks the translation from a display record to a window on a… |
| [`GDTest/DisplayOptionBindingTest.gd`](map/GDTest/DisplayOptionBindingTest.md) | `DisplayOptionBindingTest` | 654 | Locks the display binding: both records are saved together,… |
| [`GDTest/DisplayRevertPlaytestTest.gd`](map/GDTest/DisplayRevertPlaytestTest.md) | `DisplayRevertPlaytestTest` | 306 | Locks the display-change countdown and the revert behind it.… |
| [`GDTest/DisplayScaleKeeperTest.gd`](map/GDTest/DisplayScaleKeeperTest.md) | `DisplayScaleKeeperTest` | 93 | Locks the node that notices the player moving the window bet… |
| [`GDTest/EffectBlockMessageTest.gd`](map/GDTest/EffectBlockMessageTest.md) | `EffectBlockMessageTest` | 117 | Locks the colours of the battle-log lines EffectBlock writes… |
| [`GDTest/EnemySkillBalanceTest.gd`](map/GDTest/EnemySkillBalanceTest.md) | `EnemySkillBalanceTest` | 266 | Locks the enemy-skill balance pass: - an enemy threshold mat… |
| [`GDTest/EnemyTurnOverlapTest.gd`](map/GDTest/EnemyTurnOverlapTest.md) | `EnemyTurnOverlapTest` | 229 | Locks the enemy-turn overlap ("fast mode" pacing): - consecu… |
| [`GDTest/EnemyUltAuraTest.gd`](map/GDTest/EnemyUltAuraTest.md) | `EnemyUltAuraTest` | 134 | Locks in the enemy Ultimate warning lifecycle. The crimson c… |
| [`GDTest/EventBusContractTest.gd`](map/GDTest/EventBusContractTest.md) | `EventBusContractTest` | 110 | Locks the global bus to signals something actually reads: ev… |
| [`GDTest/FeatureFlagsTest.gd`](map/GDTest/FeatureFlagsTest.md) | `FeatureFlagsTest` | 321 | Locks the feature-flag registry (Core/FeatureFlags.gd): dete… |
| [`GDTest/FontOversamplingTest.gd`](map/GDTest/FontOversamplingTest.md) | `FontOversamplingTest` | 51 | Locks the atlas density policy on the scales this game reall… |
| [`GDTest/GameDataValidatorTest.gd`](map/GDTest/GameDataValidatorTest.md) | `GameDataValidatorTest` | 774 | Locks every rule the game-data gate enforces (Tools/validate… |
| [`GDTest/GameStateMergeTest.gd`](map/GDTest/GameStateMergeTest.md) | `GameStateMergeTest` | 85 | Locks in where a merged card lands in hand: it takes the slo… |
| [`GDTest/GameplaySettingsTest.gd`](map/GDTest/GameplaySettingsTest.md) | `GameplaySettingsTest` | 207 | Locks the gameplay record and the pace it publishes: Core/Ga… |
| [`GDTest/GeneralTabPlaytestTest.gd`](map/GDTest/GeneralTabPlaytestTest.md) | `GeneralTabPlaytestTest` | 493 | Locks the General page the way a player reaches it: the wind… |
| [`GDTest/GraphicsSettingsTest.gd`](map/GDTest/GraphicsSettingsTest.md) | `GraphicsSettingsTest` | 282 | Locks the display record: the shipped defaults, the resoluti… |
| [`GDTest/GridInventoryTest.gd`](map/GDTest/GridInventoryTest.md) | `GridInventoryTest` | 264 | Locks the shared bag in `Core/Inventory/`: the footprints a… |
| [`GDTest/HookPipelineParityTest.gd`](map/GDTest/HookPipelineParityTest.md) | `HookPipelineParityTest` | 64 | Locks the promise the hook pipeline ships on: with nothing i… |
| [`GDTest/HookPipelineTest.gd`](map/GDTest/HookPipelineTest.md) | `HookPipelineTest` | 468 | Locks the modifier pipeline in `Core/Hooks/`: the number it… |
| [`GDTest/HotkeySettingsTest.gd`](map/GDTest/HotkeySettingsTest.md) | `HotkeySettingsTest` | 289 | Locks the keyboard-bindings model (Core/Input/HotkeySettings… |
| [`GDTest/HudTooltipOverlayPlaytestTest.gd`](map/GDTest/HudTooltipOverlayPlaytestTest.md) | `HudTooltipOverlayPlaytestTest` | 365 | Locks where a hovered top-bar widget's tooltip is drawn, thr… |
| [`GDTest/HudTooltipTest.gd`](map/GDTest/HudTooltipTest.md) | `HudTooltipTest` | 628 | Locks the top-bar hover tooltips (HudTooltip) and the slab t… |
| [`GDTest/InventoryPlaytestTest.gd`](map/GDTest/InventoryPlaytestTest.md) | `InventoryPlaytestTest` | 858 | Locks the player's own route through the shared bag: mount t… |
| [`GDTest/InventoryWindowPlaytestTest.gd`](map/GDTest/InventoryWindowPlaytestTest.md) | `InventoryWindowPlaytestTest` | 717 | Locks the bag window's own furniture through real input: the… |
| [`GDTest/ItemRulesTest.gd`](map/GDTest/ItemRulesTest.md) | `ItemRulesTest` | 449 | Locks every rule the game-data gate enforces on `items.json`… |
| [`GDTest/ItemSocketTest.gd`](map/GDTest/ItemSocketTest.md) | `ItemSocketTest` | 642 | Locks the compositional socket system in `Core/Inventory/`:… |
| [`GDTest/KeywordGlossaryTest.gd`](map/GDTest/KeywordGlossaryTest.md) | `KeywordGlossaryTest` | 380 | Locks the chained keyword extraction down: the cards a skill… |
| [`GDTest/KeywordInspectionTest.gd`](map/GDTest/KeywordInspectionTest.md) | `KeywordInspectionTest` | 213 | Locks the two surfaces a player points at, driven by real po… |
| [`GDTest/LanguageSettingsTest.gd`](map/GDTest/LanguageSettingsTest.md) | `LanguageSettingsTest` | 149 | Locks the language record: the ten shipped locales, the samp… |
| [`GDTest/MessageLogTest.gd`](map/GDTest/MessageLogTest.md) | `MessageLogTest` | 48 | Locks the battle message log: the game authors it in BBCode… |
| [`GDTest/PauseMenuPlaytestTest.gd`](map/GDTest/PauseMenuPlaytestTest.md) | `PauseMenuPlaytestTest` | 297 | Locks the player's own route through the pause menu: the top… |
| [`GDTest/PileSummaryTest.gd`](map/GDTest/PileSummaryTest.md) | `PileSummaryTest` | 128 | Locks the read-only views the pile viewer renders (Core/Pile… |
| [`GDTest/PileViewerPlaytestTest.gd`](map/GDTest/PileViewerPlaytestTest.md) | `PileViewerPlaytestTest` | 411 | Locks the player's own route into the Deck / Discard pile vi… |
| [`GDTest/PlaytestActionsTest.gd`](map/GDTest/PlaytestActionsTest.md) | `PlaytestActionsTest` | 132 | Locks the playtest action-script parser (Tools/PlaytestActio… |
| [`GDTest/ReportsDirTest.gd`](map/GDTest/ReportsDirTest.md) | `ReportsDirTest` | 97 | Locks the output-directory helper every capturing tool goes… |
| [`GDTest/RunRngTest.gd`](map/GDTest/RunRngTest.md) | `RunRngTest` | 225 | Locks the named-stream split (Core/RunRng.gd): a purpose's s… |
| [`GDTest/RunSaveCheckpointTest.gd`](map/GDTest/RunSaveCheckpointTest.md) | `RunSaveCheckpointTest` | 214 | Locks the seam between one run and the file it is kept in (`… |
| [`GDTest/RunSaveResumePlaytestTest.gd`](map/GDTest/RunSaveResumePlaytestTest.md) | `RunSaveResumePlaytestTest` | 301 | Locks the player's own route back into a stored run: the off… |
| [`GDTest/RunSaveSerializerTest.gd`](map/GDTest/RunSaveSerializerTest.md) | `RunSaveSerializerTest` | 510 | Locks the run snapshot (Core/Save/RunSaveSerializer.gd) agai… |
| [`GDTest/RunSaveStoreTest.gd`](map/GDTest/RunSaveStoreTest.md) | `RunSaveStoreTest` | 154 | Locks the crash-safe half of the run checkpoint (Core/Save/R… |
| [`GDTest/SettingsChromePlaytestTest.gd`](map/GDTest/SettingsChromePlaytestTest.md) | `SettingsChromePlaytestTest` | 149 | Locks the chrome the options window wears above and around i… |
| [`GDTest/SettingsViewportPlaytestTest.gd`](map/GDTest/SettingsViewportPlaytestTest.md) | `SettingsViewportPlaytestTest` | 201 | Holds the options window inside the screen the player is act… |
| [`GDTest/SkillContextFactoryTest.gd`](map/GDTest/SkillContextFactoryTest.md) | `SkillContextFactoryTest` | 351 | Locks Managers/SkillContextFactory.gd directly: the callable… |
| [`GDTest/StatusCatalogTest.gd`](map/GDTest/StatusCatalogTest.md) | `StatusCatalogTest` | 225 | Tests for the buff/debuff status system: Unit.statuses + Sta… |
| [`GDTest/SteamInputDetectorTest.gd`](map/GDTest/SteamInputDetectorTest.md) | `SteamInputDetectorTest` | 140 | Locks the Steam Input rules (Core/Input/SteamInputDetector.g… |
| [`GDTest/StoneTextTest.gd`](map/GDTest/StoneTextTest.md) | `StoneTextTest` | 271 | Locks the wording the inventory panel draws for a socketed i… |
| [`GDTest/TelemetryConsentTest.gd`](map/GDTest/TelemetryConsentTest.md) | `TelemetryConsentTest` | 358 | Locks the telemetry opt-in gate: - an unanswered consent is… |
| [`GDTest/TelemetryDecisionTest.gd`](map/GDTest/TelemetryDecisionTest.md) | `TelemetryDecisionTest` | 189 | Locks Core/Telemetry/TelemetryDecision.gd directly. GDTest/T… |
| [`GDTest/TelemetryFoundationTest.gd`](map/GDTest/TelemetryFoundationTest.md) | `TelemetryFoundationTest` | 57 | Locks the data foundation the telemetry system keys on: ever… |
| [`GDTest/TelemetryTest.gd`](map/GDTest/TelemetryTest.md) | `TelemetryTest` | 695 | Locks the gameplay recorder end to end: a real battle throug… |
| [`GDTest/TelemetryUploaderTest.gd`](map/GDTest/TelemetryUploaderTest.md) | `TelemetryUploaderTest` | 796 | Locks the uploader's delivery rules (Managers/TelemetryUploa… |
| [`GDTest/TooltipIconCatalogTest.gd`](map/GDTest/TooltipIconCatalogTest.md) | `TooltipIconCatalogTest` | 208 | Tests for the inline tooltip icon system (TooltipIconCatalog… |
| [`GDTest/TooltipInspectionPlaytestTest.gd`](map/GDTest/TooltipInspectionPlaytestTest.md) | `TooltipInspectionPlaytestTest` | 528 | Drives the player's own route through the shipped scene for… |
| [`GDTest/TooltipInspectionStateTest.gd`](map/GDTest/TooltipInspectionStateTest.md) | `TooltipInspectionStateTest` | 269 | Locks the tooltip's lifecycle down: when a hovered callout m… |
| [`GDTest/TranslationLoaderTest.gd`](map/GDTest/TranslationLoaderTest.md) | `TranslationLoaderTest` | 179 | Locks the runtime translation loader: the `.po` parser, the… |
| [`GDTest/TriageParserTest.gd`](map/GDTest/TriageParserTest.md) | `TriageParserTest` | 194 | Locks the task-intake rules (Tools/TriageParser.gd): every t… |
| [`GDTest/TurnLoopTest.gd`](map/GDTest/TurnLoopTest.md) | `TurnLoopTest` | 727 | Locks the turn machine in Managers/GameManager.gd: the eight… |
| [`GDTest/UiFontCoverageTest.gd`](map/GDTest/UiFontCoverageTest.md) | `UiFontCoverageTest` | 289 | Locks the interface's font chain: the project theme must dra… |
| [`GDTest/UiInteractionTest.gd`](map/GDTest/UiInteractionTest.md) | `UiInteractionTest` | 369 | Locks the real-input driver (Tools/UiInteractionDriver.gd):… |
| [`GDTest/UiSnapshotTest.gd`](map/GDTest/UiSnapshotTest.md) | `UiSnapshotTest` | 84 | Locks the seams the UI snapshot pipeline (Tools/snapshot_run… |
| [`GDTest/UnitHealthBarTest.gd`](map/GDTest/UnitHealthBarTest.md) | `UnitHealthBarTest` | 361 | Locks the HP / shield bar down before and after it moved out… |

## 3. Global signals (Managers/EventBus.gd)

| signal | args | emitted by | listened by |
| --- | --- | --- | --- |
| `turn_started` | turn_number: int | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/HUD/BattleOverlayController.gd |
| `wave_started` | wave_index: int | Managers/GameManager.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/BattleOverlayController.gd |
| `game_over` | victory: bool | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/BattleScene/ConsentGateBinding.gd, Scenes/HUD/BattleOverlayController.gd |
| `card_played` | card: Card, ally: Unit | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/Cards/HandBar.gd |
| `card_drawn` | card: Card | Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/Cards/HandBar.gd |
| `card_discarded` | card: Card | Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/Cards/HandBar.gd |
| `card_value_changed` | card: Card, old_value: int, new_value: int | GDTest/CardUITest.gd, Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | GDTest/DebugMenuTest.gd, Managers/TelemetryManager.gd, Scenes/Cards/CardUI.gd |
| `damage_dealt` | source: Unit, target: Unit, amount: int, hp_lost: int | Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `shield_gained` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `shield_reduced` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `unit_healed` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `unit_died` | target: Unit | Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `ultimate_cast` | caster: Unit, skill_name: String | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/HUD/BattleOverlayController.gd |

## 4. Scenes (8)

Node trees live on each scene's page.

| scene | root | nodes | script |
| --- | --- | --- | --- |
| [`Scenes/BattleScene/BattleScene.tscn`](map/Scenes/BattleScene/BattleScene.scene.md) | Main `Node` | 49 | `Scenes/BattleScene/BattleScene.gd` |
| [`Scenes/BattleUnit/UnitUI.tscn`](map/Scenes/BattleUnit/UnitUI.scene.md) | UnitUI `PanelContainer` | 19 | `Scenes/BattleUnit/UnitUI.gd` |
| [`Scenes/Cards/CardUI.tscn`](map/Scenes/Cards/CardUI.scene.md) | CardUI `PanelContainer` | 9 | `Scenes/Cards/CardUI.gd` |
| [`Tools/font_probe.tscn`](map/Tools/font_probe.scene.md) | FontProbe `Node` | 1 | `Tools/FontProbe.gd` |
| [`Tools/playtest_runner.tscn`](map/Tools/playtest_runner.scene.md) | PlaytestRunner `Node` | 1 | `Tools/PlaytestRunner.gd` |
| [`Tools/simulate_runs.tscn`](map/Tools/simulate_runs.scene.md) | SimulateRuns `Node` | 1 | `Tools/simulate_runs.gd` |
| [`Tools/snapshot_runner.tscn`](map/Tools/snapshot_runner.scene.md) | SnapshotRunner `Node` | 1 | `Tools/SnapshotRunner.gd` |
| [`Tools/validator.tscn`](map/Tools/validator.scene.md) | Validator `Node` | 1 | `Tools/validate_gameData.gd` |

## 5. Game data (Data/json)

| file | shape | entries | per-entry keys |
| --- | --- | --- | --- |
| `Data/json/allies.json` | object | 3 | display_name, is_enemy, max_hp, max_moxie, skill_1, skill_2, ultimate |
| `Data/json/config.json` | object | 11 | — |
| `Data/json/enemies.json` | object | 2 | display_name, is_enemy, max_hp, max_moxie, skill_1, skill_2, ultimate |
| `Data/json/features.json` | object | 1 | battle_speed, canary, chained_keyword_tooltips, combat_hotkeys, controller_support, description, display_accessibility_settings, enabled, general_language_settings, grid_inventory, hook_pipeline, live_translations, named_rng_streams, pause_menu, pile_viewer, rollout_percent, run_save_resume, telemetry_gzip_upload |
| `Data/json/items.json` | object | 13 | action, amount, cap_percent, cost, damage_dealt_flat, damage_taken_flat, description, display_name, heal_flat, item_effect, op, percent, primary, recipe, scale, scope, secondary, shape, shield_flat, side, status_id, stone_effect, stone_slots, tier, (+2 more) |
| `Data/json/skills.json` | object | 15 | action, base_categories, card_count, card_mod_type, card_select_mode, condition, condition_threshold, description, display_name, effect_id, effects, fixed_amount, merged_categories, merged_description, merged_mode, negate_condition, order, status_id, store_resolved_value, target_count, target_mode, trigger, value_cap, value_divisor, (+3 more) |
| `Data/json/waves.json` | object | 1 | display_name_override, enemies, max_hp_override, unit_id, wave_index |

Top-level keys:
- `Data/json/allies.json`: buff, healer, striker
- `Data/json/config.json`: actions_per_turn, allies, decklist, dice_progression, hand_size, inventory_height, inventory_width, merges_per_turn, starting_items, starting_stash, wave_transition_mode
- `Data/json/enemies.json`: boss_enemy, normal_enemy
- `Data/json/features.json`: flags
- `Data/json/items.json`: banner, buckler, bulwark, choir, damage_stone, gloom_stone, hollow_idol, luck_stone, regen_stone, salve, warblade, warding_clasp, whetstone
- `Data/json/skills.json`: boss_enemy_1, boss_enemy_2, boss_enemy_ult, buff_1, buff_2, buff_ult, healer_1, healer_2, healer_ult, normal_enemy_1, normal_enemy_2, normal_enemy_ult, striker_1, striker_2, striker_ult
- `Data/json/waves.json`: waves

---

Indexed 252 script(s) (162 game, 90 test), 8 scene(s), 7 data file(s).
