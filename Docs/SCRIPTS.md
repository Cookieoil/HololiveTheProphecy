<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd from the first-party sources. -->
# Scripts & tests — Hololive: The Prophecy

[back to the codebase map](CODEBASE_MAP.md)

## Game scripts at a glance (204)

| Script | class_name | lines | role |
| --- | --- | --- | --- |
| [`Core/Accessibility/AccessibilityProfile.gd`](map/Core/Accessibility/AccessibilityProfile.md) | `AccessibilityProfile` | 83 | The accessibility preferences currently in force, published… |
| [`Core/Accessibility/AccessibilitySettings.gd`](map/Core/Accessibility/AccessibilitySettings.md) | `AccessibilitySettings` | 233 | The player's accessibility preferences: colour-blind correct… |
| [`Core/Audio/AudioCue.gd`](map/Core/Audio/AudioCue.md) | `AudioCue` | 53 | One playable sound: the stream variants, the bus it belongs… |
| [`Core/Audio/AudioSettings.gd`](map/Core/Audio/AudioSettings.md) | `AudioSettings` | 226 | The player's mixer settings, plus the maths that turns them… |
| [`Core/Audio/SoundBank.gd`](map/Core/Audio/SoundBank.md) | `SoundBank` | 50 | Semantic catalogue of every sound the game can play, keyed b… |
| [`Core/Card.gd`](map/Core/Card.md) | `Card` | 91 | One card in a deck. An instance is created and destroyed as… |
| [`Core/DataLoader.gd`](map/Core/DataLoader.md) | `DataLoader` | 551 | Runtime loader for the game data JSON files in res://Data/js… |
| [`Core/DiceRoller.gd`](map/Core/DiceRoller.md) | `DiceRoller` | 16 | Static utility for dice rolls. Every roll takes the run's ge… |
| [`Core/EnemyIntent.gd`](map/Core/EnemyIntent.md) | `EnemyIntent` | 58 | Pre-rolled intent for one enemy this turn. Created when the… |
| [`Core/FeatureFlags.gd`](map/Core/FeatureFlags.md) | `FeatureFlags` | 321 | Registry and deterministic evaluator for staged feature flag… |
| [`Core/GameState.gd`](map/Core/GameState.md) | `GameState` | 799 | Pure game state. No nodes, no signals, no rendering. All mut… |
| [`Core/GameUI.gd`](map/Core/GameUI.md) | `GameUI` | 117 | Abstract UI interface the GameManager talks to. Implemented… |
| [`Core/Gameplay/BattleSpeedProfile.gd`](map/Core/Gameplay/BattleSpeedProfile.md) | `BattleSpeedProfile` | 59 | How fast the battle plays, published as static state so a le… |
| [`Core/Gameplay/GameplaySettings.gd`](map/Core/Gameplay/GameplaySettings.md) | `GameplaySettings` | 160 | The player's gameplay preferences, starting with Battle Spee… |
| [`Core/Gameplay/TooltipProfile.gd`](map/Core/Gameplay/TooltipProfile.md) | `TooltipProfile` | 60 | The tooltip comfort in force, published as static state so t… |
| [`Core/Gameplay/TooltipSettings.gd`](map/Core/Gameplay/TooltipSettings.md) | `TooltipSettings` | 170 | The player's tooltip comfort preferences: how long a pointer… |
| [`Core/Graphics/DisplayModePlan.gd`](map/Core/Graphics/DisplayModePlan.md) | `DisplayModePlan` | 180 | The window one display record asks for, worked out against t… |
| [`Core/Graphics/FontOversampling.gd`](map/Core/Graphics/FontOversampling.md) | `FontOversampling` | 51 | How much denser than the window a glyph atlas is rasterised… |
| [`Core/Graphics/GraphicsSettings.gd`](map/Core/Graphics/GraphicsSettings.md) | `GraphicsSettings` | 368 | The player's display preferences: fullscreen, monitor, resol… |
| [`Core/Hooks/CombatModifier.gd`](map/Core/Hooks/CombatModifier.md) | `CombatModifier` | 104 | Base class for anything that changes how a combat number res… |
| [`Core/Hooks/HookEvent.gd`](map/Core/Hooks/HookEvent.md) | `HookEvent` | 138 | Something that just happened, on its way to every modifier t… |
| [`Core/Hooks/HookPipeline.gd`](map/Core/Hooks/HookPipeline.md) | `HookPipeline` | 97 | The one place a combat number is modified and a combat event… |
| [`Core/Hooks/InventoryLoadout.gd`](map/Core/Hooks/InventoryLoadout.md) | `InventoryLoadout` | 57 | Turns the items sitting in a run's bag into the modifiers th… |
| [`Core/Hooks/ItemModifier.gd`](map/Core/Hooks/ItemModifier.md) | `ItemModifier` | 108 | One item sitting in the squad's bag, presented as a pipeline… |
| [`Core/Hooks/ModifierKeys.gd`](map/Core/Hooks/ModifierKeys.md) | `ModifierKeys` | 96 | The keys a *definition* uses to change a combat number, and… |
| [`Core/Hooks/ModifierQuery.gd`](map/Core/Hooks/ModifierQuery.md) | `ModifierQuery` | 121 | One combat number on its way through the modifier pipeline.… |
| [`Core/Hooks/StatusModifierAdapter.gd`](map/Core/Hooks/StatusModifierAdapter.md) | `StatusModifierAdapter` | 110 | One unit's active statuses, presented as pipeline modifiers.… |
| [`Core/Hooks/UnitValueModifier.gd`](map/Core/Hooks/UnitValueModifier.md) | `UnitValueModifier` | 36 | One unit's `value_modifier` field, presented as a pipeline m… |
| [`Core/Input/ControllerSettings.gd`](map/Core/Input/ControllerSettings.md) | `ControllerSettings` | 394 | The player's gamepad bindings, plus the switch that turns ga… |
| [`Core/Input/HotkeySettings.gd`](map/Core/Input/HotkeySettings.md) | `HotkeySettings` | 488 | The player's keyboard bindings, plus the quick-cast rules th… |
| [`Core/Input/SteamInputDetector.gd`](map/Core/Input/SteamInputDetector.md) | `SteamInputDetector` | 304 | Answers one question: does Steam Input own this player's con… |
| [`Core/Inventory/CompiledItemEffect.gd`](map/Core/Inventory/CompiledItemEffect.md) | `CompiledItemEffect` | 72 | One bag item folded into what it actually does: the numbers… |
| [`Core/Inventory/GridInventory.gd`](map/Core/Inventory/GridInventory.md) | `GridInventory` | 455 | The squad's shared bag: a fixed grid every placed item sits… |
| [`Core/Inventory/InventorySockets.gd`](map/Core/Inventory/InventorySockets.md) | `InventorySockets` | 117 | The two calls the bag window needs to move a stone between t… |
| [`Core/Inventory/ItemDefinition.gd`](map/Core/Inventory/ItemDefinition.md) | `ItemDefinition` | 256 | One entry of `res://Data/json/items.json`: what an item is c… |
| [`Core/Inventory/ItemShape.gd`](map/Core/Inventory/ItemShape.md) | `ItemShape` | 121 | The cells of the inventory grid an item occupies, as offsets… |
| [`Core/Inventory/PlacedItem.gd`](map/Core/Inventory/PlacedItem.md) | `PlacedItem` | 108 | One item instance the bag owns: which definition it is, wher… |
| [`Core/Inventory/StoneEffect.gd`](map/Core/Inventory/StoneEffect.md) | `StoneEffect` | 417 | The vocabulary a completed item and a stone share, and the c… |
| [`Core/Inventory/StoneRunner.gd`](map/Core/Inventory/StoneRunner.md) | `StoneRunner` | 205 | Runs a compiled item effect when something happens on the bo… |
| [`Core/Inventory/StoneText.gd`](map/Core/Inventory/StoneText.md) | `StoneText` | 308 | Turns a compiled item effect into the sentence the inventory… |
| [`Core/JsonCoerce.gd`](map/Core/JsonCoerce.md) | `JsonCoerce` | 73 | Typed JSON coercion helpers shared by loaders, save serializ… |
| [`Core/Localization/FontFallbackPlan.gd`](map/Core/Localization/FontFallbackPlan.md) | `FontFallbackPlan` | 241 | The scripts the interface has to draw, and the font layers t… |
| [`Core/Localization/LanguageSettings.gd`](map/Core/Localization/LanguageSettings.md) | `LanguageSettings` | 206 | The player's interface language and the sample copy the Gene… |
| [`Core/Localization/TranslationLoader.gd`](map/Core/Localization/TranslationLoader.md) | `TranslationLoader` | 180 | Registers the catalogs in `Data/Localization/` with Godot's… |
| [`Core/PileSummary.gd`](map/Core/PileSummary.md) | `PileSummary` | 144 | Read-only views of the cards a battle is holding, for the pi… |
| [`Core/RunRng.gd`](map/Core/RunRng.md) | `RunRng` | 71 | Named, deterministic random streams: one generator per purpo… |
| [`Core/Save/RunCheckpoint.gd`](map/Core/Save/RunCheckpoint.md) | `RunCheckpoint` | 66 | Binds one run to the checkpoint file it is kept in: it captu… |
| [`Core/Save/RunSaveSerializer.gd`](map/Core/Save/RunSaveSerializer.md) | `RunSaveSerializer` | 664 | Turns one run into a plain dictionary and a plain dictionary… |
| [`Core/Save/RunSaveStore.gd`](map/Core/Save/RunSaveStore.md) | `RunSaveStore` | 172 | Crash-safe storage for the run checkpoint: one JSON file und… |
| [`Core/SettingsStorage.gd`](map/Core/SettingsStorage.md) | `SettingsStorage` | 24 | File IO shared by schema-versioned settings records. |
| [`Core/Stage/BattleCameraRig.gd`](map/Core/Stage/BattleCameraRig.md) | `BattleCameraRig` | 612 | The camera behind the multi-plane battle stage: one resting… |
| [`Core/Stage/CameraChoreography.gd`](map/Core/Stage/CameraChoreography.md) | `CameraChoreography` | 267 | The camera's script: which move each kind of skill earns, an… |
| [`Core/Stage/CameraCue.gd`](map/Core/Stage/CameraCue.md) | `CameraCue` | 73 | One beat of a camera shot, written the way a director thinks… |
| [`Core/Stage/CameraKeyframe.gd`](map/Core/Stage/CameraKeyframe.md) | `CameraKeyframe` | 60 | One resolved pose a camera shot travels to: where the pictur… |
| [`Core/Stage/ImpactPolicy.gd`](map/Core/Stage/ImpactPolicy.md) | `ImpactPolicy` | 53 | How hard a landed hit shakes the picture: the share of a tar… |
| [`Core/Stage/StageLayerDef.gd`](map/Core/Stage/StageLayerDef.md) | `StageLayerDef` | 82 | One plane of the battle stage: a texture, how strongly it se… |
| [`Core/Stage/StageTheme.gd`](map/Core/Stage/StageTheme.md) | `StageTheme` | 60 | The set of parallax planes a battle stage is built from, plu… |
| [`Core/StatusRegistry.gd`](map/Core/StatusRegistry.md) | `StatusRegistry` | 243 | The mechanical definition of every status, read from res://D… |
| [`Core/Telemetry/HttpBatchSink.gd`](map/Core/Telemetry/HttpBatchSink.md) | `HttpBatchSink` | 49 | Stage 2 telemetry sink: the same crash-safe, per-event spool… |
| [`Core/Telemetry/JsonlFileSink.gd`](map/Core/Telemetry/JsonlFileSink.md) | `JsonlFileSink` | 125 | Stage 1 telemetry sink: appends one JSON object per line to… |
| [`Core/Telemetry/TelemetryConsent.gd`](map/Core/Telemetry/TelemetryConsent.md) | `TelemetryConsent` | 183 | Explicit opt-in gate for gameplay telemetry. The player is a… |
| [`Core/Telemetry/TelemetryDecision.gd`](map/Core/Telemetry/TelemetryDecision.md) | `TelemetryDecision` | 212 | Pure shapers for one recorded decision: what the player coul… |
| [`Core/Telemetry/TelemetrySchema.gd`](map/Core/Telemetry/TelemetrySchema.md) | `TelemetrySchema` | 298 | Pure serialisers that turn live game objects into the plain… |
| [`Core/Telemetry/TelemetrySink.gd`](map/Core/Telemetry/TelemetrySink.md) | `TelemetrySink` | 30 | Abstract destination for telemetry events. The recorder neve… |
| [`Core/Unit.gd`](map/Core/Unit.md) | `Unit` | 355 | Runtime instance of a unit on the board. Mutable HP/Shield s… |
| [`Core/UnitData.gd`](map/Core/UnitData.md) | `UnitData` | 20 | Template definition for a unit type. |
| [`Data/gameDatabase.gd`](map/Data/gameDatabase.md) | `GameDatabase` | 43 | Skill definitions keyed by skill_id (effects embedded). |
| [`Managers/AudioManager.gd`](map/Managers/AudioManager.md) | `AudioManager` | 414 | The one node that owns sound: it applies the player's mixer… |
| [`Managers/ColorUtils.gd`](map/Managers/ColorUtils.md) | `ColorUtils` | 36 | Color definitions for BBCode |
| [`Managers/DebugCommandRunner.gd`](map/Managers/DebugCommandRunner.md) | `DebugCommandRunner` | 370 | Tester-only mutations behind the in-game Debug menu (Scenes/… |
| [`Managers/EventBus.gd`](map/Managers/EventBus.md) | — | 30 | This is used as a global signal bus. Add as an Autoload. Use… |
| [`Managers/GameManager.gd`](map/Managers/GameManager.md) | `GameManager` | 780 | Orchestrates the full game loop. Holds GameState + GameUI re… |
| [`Managers/SkillContextFactory.gd`](map/Managers/SkillContextFactory.md) | `SkillContextFactory` | 115 | Builds the SkillContext a skill resolves against, with the a… |
| [`Managers/TelemetryManager.gd`](map/Managers/TelemetryManager.md) | `TelemetryManager` | 845 | Records every decision a player makes, for game design and b… |
| [`Managers/TelemetryUploader.gd`](map/Managers/TelemetryUploader.md) | `TelemetryUploader` | 681 | Drains the telemetry outbox to the metric server, in the bac… |
| [`Scenes/BattleScene/BattleControllerInput.gd`](map/Scenes/BattleScene/BattleControllerInput.md) | `BattleControllerInput` | 519 | Turns a gamepad press into a battle decision, and keeps the… |
| [`Scenes/BattleScene/BattleHotkeyController.gd`](map/Scenes/BattleScene/BattleHotkeyController.md) | `BattleHotkeyController` | 328 | Turns a key press into a battle decision, and keeps the keyb… |
| [`Scenes/BattleScene/BattleScene.gd`](map/Scenes/BattleScene/BattleScene.md) | `BattleScene` | 901 | extends GameUI, 2 signal(s), 18 export(s), 69 function(s) |
| [`Scenes/BattleScene/BattleStage.gd`](map/Scenes/BattleScene/BattleStage.md) | `BattleStage` | 666 | The multi-plane backdrop behind the battle: a far sky, the t… |
| [`Scenes/BattleScene/CinematicChrome.gd`](map/Scenes/BattleScene/CinematicChrome.md) | `CinematicChrome` | 90 | The scene's combat chrome - the top bar, the card hand, the… |
| [`Scenes/BattleScene/ConsentGateBinding.gd`](map/Scenes/BattleScene/ConsentGateBinding.md) | `ConsentGateBinding` | 88 | The launch-time telemetry disclosure, and the outbox uploade… |
| [`Scenes/BattleScene/ControllerOptionBinding.gd`](map/Scenes/BattleScene/ControllerOptionBinding.md) | `ControllerOptionBinding` | 144 | Owns the controller half of the options window: the Controll… |
| [`Scenes/BattleScene/DisplayOptionBinding.gd`](map/Scenes/BattleScene/DisplayOptionBinding.md) | `DisplayOptionBinding` | 627 | Owns the display and accessibility halves of the options win… |
| [`Scenes/BattleScene/DisplayScaleKeeper.gd`](map/Scenes/BattleScene/DisplayScaleKeeper.md) | `DisplayScaleKeeper` | 92 | Notices the player moving the game window to another monitor… |
| [`Scenes/BattleScene/DisplayWindowBackend.gd`](map/Scenes/BattleScene/DisplayWindowBackend.md) | `DisplayWindowBackend` | 236 | Every window call one display change makes, in the one order… |
| [`Scenes/BattleScene/GeneralOptionBinding.gd`](map/Scenes/BattleScene/GeneralOptionBinding.md) | `GeneralOptionBinding` | 288 | Owns the General page of the options window: the LanguageSet… |
| [`Scenes/BattleScene/HudIntroFade.gd`](map/Scenes/BattleScene/HudIntroFade.md) | `HudIntroFade` | 104 | The battle chrome arriving with the run instead of blinking… |
| [`Scenes/BattleScene/InventoryBinding.gd`](map/Scenes/BattleScene/InventoryBinding.md) | `InventoryBinding` | 252 | Opens the shared inventory from a top-bar icon button. The b… |
| [`Scenes/BattleScene/PauseMenuBinding.gd`](map/Scenes/BattleScene/PauseMenuBinding.md) | `PauseMenuBinding` | 144 | The pause menu behind the top bar's Settings icon and the Es… |
| [`Scenes/BattleScene/PileViewerBinding.gd`](map/Scenes/BattleScene/PileViewerBinding.md) | `PileViewerBinding` | 267 | Opens the Deck / Discard pile viewer from the two top-bar st… |
| [`Scenes/BattleScene/RunSaveBinding.gd`](map/Scenes/BattleScene/RunSaveBinding.md) | `RunSaveBinding` | 160 | Offers a stored run at launch, and keeps the run checkpoint… |
| [`Scenes/BattleScene/StageBinding.gd`](map/Scenes/BattleScene/StageBinding.md) | `StageBinding` | 234 | Owns the multi-plane battle backdrop for one battle: creates… |
| [`Scenes/BattleScene/UnitInspectorBinding.gd`](map/Scenes/BattleScene/UnitInspectorBinding.md) | `UnitInspectorBinding` | 390 | Owns the unit inspector: its layer, the panel, the sibling g… |
| [`Scenes/BattleUnit/FloatingCombatText.gd`](map/Scenes/BattleUnit/FloatingCombatText.md) | `FloatingCombatText` | 297 | Owns the signed numbers that pop off one `UnitUI` when its H… |
| [`Scenes/BattleUnit/HealthBarTicks.gd`](map/Scenes/BattleUnit/HealthBarTicks.md) | `HealthBarTicks` | 83 | The hanging-tick ruler of a `UnitHealthBar`: League's decade… |
| [`Scenes/BattleUnit/SpinePortrait.gd`](map/Scenes/BattleUnit/SpinePortrait.md) | `SpinePortrait` | 736 | A unit's Spine portrait, plus the queue that plays its actio… |
| [`Scenes/BattleUnit/StatusIconCatalog.gd`](map/Scenes/BattleUnit/StatusIconCatalog.md) | `StatusIconCatalog` | 338 | Catalog for character buff/debuff status icons (separate fro… |
| [`Scenes/BattleUnit/UnitHealthBar.gd`](map/Scenes/BattleUnit/UnitHealthBar.md) | `UnitHealthBar` | 874 | Owns the HP / shield bar of one `UnitUI`: the display lag be… |
| [`Scenes/BattleUnit/UnitHpReadout.gd`](map/Scenes/BattleUnit/UnitHpReadout.md) | `UnitHpReadout` | 98 | Owns the numeric HP / shield line above one `UnitUI`'s bar:… |
| [`Scenes/BattleUnit/UnitStatusStrip.gd`](map/Scenes/BattleUnit/UnitStatusStrip.md) | `UnitStatusStrip` | 254 | Owns the status badge strip of one `UnitUI`: which statuses… |
| [`Scenes/BattleUnit/UnitUI.gd`](map/Scenes/BattleUnit/UnitUI.md) | `UnitUI` | 855 | extends PanelContainer, 6 signal(s), 13 export(s), 57 functi… |
| [`Scenes/Cards/CardAnimator.gd`](map/Scenes/Cards/CardAnimator.md) | `CardAnimator` | 676 | Owns the fake-3D deal flight and the two-card merge choreogr… |
| [`Scenes/Cards/CardDrag.gd`](map/Scenes/Cards/CardDrag.md) | `CardDrag` | 12 | Payload for all card drag operations. Consumed by: CardUI (m… |
| [`Scenes/Cards/CardDrawMotion.gd`](map/Scenes/Cards/CardDrawMotion.md) | `CardDrawMotion` | 338 | The card deal's motion and its light, as pure functions of t… |
| [`Scenes/Cards/CardFace.gd`](map/Scenes/Cards/CardFace.md) | `CardFace` | 210 | The drawn half of a card: one frame, one value line, one sta… |
| [`Scenes/Cards/CardIconCatalog.gd`](map/Scenes/Cards/CardIconCatalog.md) | `CardIconCatalog` | 14 | Central skill-type icon registry for cards / skill previews.… |
| [`Scenes/Cards/CardMergeMotion.gd`](map/Scenes/Cards/CardMergeMotion.md) | `CardMergeMotion` | 136 | The two-card merge's choreography and its light, as pure fun… |
| [`Scenes/Cards/CardSurfaceRig.gd`](map/Scenes/Cards/CardSurfaceRig.md) | `CardSurfaceRig` | 141 | The offscreen half of a fake-3D card: a SubViewport holding… |
| [`Scenes/Cards/CardUI.gd`](map/Scenes/Cards/CardUI.md) | `CardUI` | 694 | Visual representation of one Card in hand. Drag source (play… |
| [`Scenes/Cards/ForgePlate.gd`](map/Scenes/Cards/ForgePlate.md) | `ForgePlate` | 107 | One of the two cards in a merge, drawn as a real fake-3D qua… |
| [`Scenes/Cards/HandBar.gd`](map/Scenes/Cards/HandBar.md) | `HandBar` | 421 | Bottom-edge hand of cards. View-only: it animates, GameManag… |
| [`Scenes/HUD/AccessibilityTabView.gd`](map/Scenes/HUD/AccessibilityTabView.md) | `AccessibilityTabView` | 243 | The Accessibility page of the options window: colour-blind c… |
| [`Scenes/HUD/AllyKitHitTest.gd`](map/Scenes/HUD/AllyKitHitTest.md) | `AllyKitHitTest` | 81 | Which ally a click landed on, and whether that click is real… |
| [`Scenes/HUD/BattleOverlayController.gd`](map/Scenes/HUD/BattleOverlayController.md) | `BattleOverlayController` | 808 | Builds E1–E3 on the left, A1–A3 on the right, manages the to… |
| [`Scenes/HUD/BattleResultOverlay.gd`](map/Scenes/HUD/BattleResultOverlay.md) | `BattleResultOverlay` | 352 | End-of-battle cutscene, staged like a big-budget result scre… |
| [`Scenes/HUD/BattleResultPrompt.gd`](map/Scenes/HUD/BattleResultPrompt.md) | `BattleResultPrompt` | 177 | The end screen's action prompt, drawn the way big-budget men… |
| [`Scenes/HUD/CanvasDropdown.gd`](map/Scenes/HUD/CanvasDropdown.md) | `CanvasDropdown` | 374 | A drop-down that draws its list on the board's own canvas in… |
| [`Scenes/HUD/ColorblindOverlay.gd`](map/Scenes/HUD/ColorblindOverlay.md) | `ColorblindOverlay` | 70 | Full-screen colour-blind correction, drawn above every other… |
| [`Scenes/HUD/ControllerTabView.gd`](map/Scenes/HUD/ControllerTabView.md) | `ControllerTabView` | 440 | The Controller page of the options window: the on/off switch… |
| [`Scenes/HUD/ConvertButton.gd`](map/Scenes/HUD/ConvertButton.md) | `ConvertButton` | 199 | The turn's second leaf control: one action traded for one me… |
| [`Scenes/HUD/DebugMenuPopup.gd`](map/Scenes/HUD/DebugMenuPopup.md) | `DebugMenuPopup` | 802 | Tester-only tool palette for the battle scene. Every button… |
| [`Scenes/HUD/DisplayRevertDialog.gd`](map/Scenes/HUD/DisplayRevertDialog.md) | `DisplayRevertDialog` | 297 | Confirms a display-mode change before keeping it. Fullscreen… |
| [`Scenes/HUD/EndTurnButton.gd`](map/Scenes/HUD/EndTurnButton.md) | `EndTurnButton` | 217 | The turn's own control: a slim bar in the bottom right corne… |
| [`Scenes/HUD/GeneralTabView.gd`](map/Scenes/HUD/GeneralTabView.md) | `GeneralTabView` | 365 | The General page of the options window: interface language a… |
| [`Scenes/HUD/GraphicsTabView.gd`](map/Scenes/HUD/GraphicsTabView.md) | `GraphicsTabView` | 403 | The Graphics page of the options window: fullscreen, monitor… |
| [`Scenes/HUD/HotkeysTabView.gd`](map/Scenes/HUD/HotkeysTabView.md) | `HotkeysTabView` | 524 | The Hotkeys page of the options window: one keycap per actio… |
| [`Scenes/HUD/HoverPopCurve.gd`](map/Scenes/HUD/HoverPopCurve.md) | `HoverPopCurve` | 91 | The one hover pop the Moxie orb and the clickable top-bar it… |
| [`Scenes/HUD/HudTooltip.gd`](map/Scenes/HUD/HudTooltip.md) | `HudTooltip` | 136 | Marks a top-bar widget (or the Debug button) as one that des… |
| [`Scenes/HUD/HudTooltipOverlay.gd`](map/Scenes/HUD/HudTooltipOverlay.md) | `HudTooltipOverlay` | 373 | Draws every hover tooltip in the game on the board's own can… |
| [`Scenes/HUD/HudValues.gd`](map/Scenes/HUD/HudValues.md) | `HudValues` | 33 | Shared HUD helpers for percent conversion and fade-in tweens… |
| [`Scenes/HUD/InventoryBenchView.gd`](map/Scenes/HUD/InventoryBenchView.md) | `InventoryBenchView` | 260 | The crafting bench: one card per recipe, the ones the bag al… |
| [`Scenes/HUD/InventoryBonusView.gd`](map/Scenes/HUD/InventoryBonusView.md) | `InventoryBonusView` | 81 | The squad bonus: what the items placed in the bag add to eve… |
| [`Scenes/HUD/InventoryGridCanvas.gd`](map/Scenes/HUD/InventoryGridCanvas.md) | `InventoryGridCanvas` | 569 | The drawn half of the shared inventory: one cell per grid sq… |
| [`Scenes/HUD/InventoryHeldPreview.gd`](map/Scenes/HUD/InventoryHeldPreview.md) | `InventoryHeldPreview` | 247 | The piece a player is carrying, drawn under the pointer inst… |
| [`Scenes/HUD/InventoryInspector.gd`](map/Scenes/HUD/InventoryInspector.md) | `InventoryInspector` | 498 | The panel that explains one item: the item's own art and its… |
| [`Scenes/HUD/InventoryItemVisuals.gd`](map/Scenes/HUD/InventoryItemVisuals.md) | `InventoryItemVisuals` | 286 | The small factories the shared inventory draws its items wit… |
| [`Scenes/HUD/InventoryPopup.gd`](map/Scenes/HUD/InventoryPopup.md) | `InventoryPopup` | 858 | The shared inventory window: the grid the squad is packing,… |
| [`Scenes/HUD/InventoryScreenFit.gd`](map/Scenes/HUD/InventoryScreenFit.md) | `InventoryScreenFit` | 122 | The bag window's layout metrics and screen fit: the spacing… |
| [`Scenes/HUD/InventorySidebar.gd`](map/Scenes/HUD/InventorySidebar.md) | `InventorySidebar` | 236 | The bag window's left rail: Crafting and Squad Bonus folded… |
| [`Scenes/HUD/InventoryStashView.gd`](map/Scenes/HUD/InventoryStashView.md) | `InventoryStashView` | 424 | The stash tray: the items the bag has no room for yet, where… |
| [`Scenes/HUD/InventoryTooltipBuilder.gd`](map/Scenes/HUD/InventoryTooltipBuilder.md) | `InventoryTooltipBuilder` | 193 | The rich card the hover slab draws for one item - a placed t… |
| [`Scenes/HUD/ItemShapeIcon.gd`](map/Scenes/HUD/ItemShapeIcon.md) | `ItemShapeIcon` | 141 | A polyomino silhouette at a fixed cell size: the footprint a… |
| [`Scenes/HUD/KeywordTooltipStack.gd`](map/Scenes/HUD/KeywordTooltipStack.md) | `KeywordTooltipStack` | 378 | The glossary cards chained beside an open skill callout. One… |
| [`Scenes/HUD/MoxieOrbUI.gd`](map/Scenes/HUD/MoxieOrbUI.md) | `MoxieOrbUI` | 664 | extends Control, 3 signal(s), 1 export(s), 33 function(s) |
| [`Scenes/HUD/OutlineGlow.gd`](map/Scenes/HUD/OutlineGlow.md) | `OutlineGlow` | 261 | outer light border with scrolling sub-surface energy texture… |
| [`Scenes/HUD/PauseMenuOverlay.gd`](map/Scenes/HUD/PauseMenuOverlay.md) | `PauseMenuOverlay` | 145 | The pause menu: the short stack of actions a player reaches… |
| [`Scenes/HUD/PileViewerPopup.gd`](map/Scenes/HUD/PileViewerPopup.md) | `PileViewerPopup` | 606 | The Deck / Discard pile viewer, opened from the two top-bar… |
| [`Scenes/HUD/ResumeRunPrompt.gd`](map/Scenes/HUD/ResumeRunPrompt.md) | `ResumeRunPrompt` | 208 | The launch-time offer to continue the run the player was in.… |
| [`Scenes/HUD/SettingsPopup.gd`](map/Scenes/HUD/SettingsPopup.md) | `SettingsPopup` | 772 | The options window, opened from the top bar's Settings icon.… |
| [`Scenes/HUD/SettingsRowChrome.gd`](map/Scenes/HUD/SettingsRowChrome.md) | `SettingsRowChrome` | 361 | Shared row layout for the record-backed options pages. Graph… |
| [`Scenes/HUD/SkillTooltipPopup.gd`](map/Scenes/HUD/SkillTooltipPopup.md) | `SkillTooltipPopup` | 413 | A term the player pointed at inside the body, so its card ca… |
| [`Scenes/HUD/SoundTabView.gd`](map/Scenes/HUD/SoundTabView.md) | `SoundTabView` | 288 | The Sound page of the options window: one row per audio bus,… |
| [`Scenes/HUD/TelemetryConsentPopup.gd`](map/Scenes/HUD/TelemetryConsentPopup.md) | `TelemetryConsentPopup` | 327 | First-launch disclosure for gameplay telemetry: a full-scree… |
| [`Scenes/HUD/TooltipIconCatalog.gd`](map/Scenes/HUD/TooltipIconCatalog.md) | `TooltipIconCatalog` | 362 | Inline icon registry for tooltip descriptions (SkillTooltipP… |
| [`Scenes/HUD/TooltipIconEntry.gd`](map/Scenes/HUD/TooltipIconEntry.md) | `TooltipIconEntry` | 129 | One tooltip keyword/icon rule, consumed by TooltipIconCatalo… |
| [`Scenes/HUD/TooltipInspectionState.gd`](map/Scenes/HUD/TooltipInspectionState.md) | `TooltipInspectionState` | 258 | What an open skill callout is doing, and when it belongs off… |
| [`Scenes/HUD/UiLayers.gd`](map/Scenes/HUD/UiLayers.md) | `UiLayers` | 43 | The battle scene's `CanvasLayer` bands, low to high, as one… |
| [`Scenes/HUD/UiPalette.gd`](map/Scenes/HUD/UiPalette.md) | `UiPalette` | 51 | The one table of colour tokens shared by the battle HUD, the… |
| [`Scenes/HUD/UnitInspectorPanel.gd`](map/Scenes/HUD/UnitInspectorPanel.md) | `UnitInspectorPanel` | 823 | The unit frame: one panel beside the unit it reads, every sk… |
| [`Scenes/HUD/UnitInspectorSkillRow.gd`](map/Scenes/HUD/UnitInspectorSkillRow.md) | `UnitInspectorSkillRow` | 137 | One skill of the kit as a hairline-separated row rather than… |
| [`Scenes/HUD/UnitInspectorVitals.gd`](map/Scenes/HUD/UnitInspectorVitals.md) | `UnitInspectorVitals` | 314 | The HP / Shield / Moxie block of the unit frame. One slim HP… |
| [`Scenes/HUD/UnitPortraitResolver.gd`](map/Scenes/HUD/UnitPortraitResolver.md) | `UnitPortraitResolver` | 120 | Finds the portrait a Moxie orb (or a rail badge) shows for o… |
| [`Skills/EffectBlock.gd`](map/Skills/EffectBlock.md) | `EffectBlock` | 647 | The universal data skill effect component Use configureble r… |
| [`Skills/KeywordGlossary.gd`](map/Skills/KeywordGlossary.md) | `KeywordGlossary` | 469 | The keyword cards a skill callout chains into. One table nam… |
| [`Skills/KitProseFormatter.gd`](map/Skills/KitProseFormatter.md) | `KitProseFormatter` | 191 | Rewrites an authored skill description into the prose a kit… |
| [`Skills/SkillContext.gd`](map/Skills/SkillContext.md) | `SkillContext` | 80 | Runtime context passed to every EffectBlock.execute(). Three… |
| [`Skills/SkillData.gd`](map/Skills/SkillData.md) | `SkillData` | 72 | Defines one skill slot (Skill 1 or Skill 2) on a unit Holds… |
| [`Skills/SkillEffect.gd`](map/Skills/SkillEffect.md) | `SkillEffect` | 17 | Abstract base for all skill effect components. Subclasses ov… |
| [`Skills/SkillPreviewFormatter.gd`](map/Skills/SkillPreviewFormatter.md) | `SkillPreviewFormatter` | 573 | extends RefCounted, 27 function(s) |
| [`Tools/BattleSimulator.gd`](map/Tools/BattleSimulator.md) | `BattleSimulator` | 449 | Drives a whole battle headlessly through the GameUI contract… |
| [`Tools/CodeIndexParser.gd`](map/Tools/CodeIndexParser.md) | `CodeIndexParser` | 846 | Pure parsing layer behind Tools/gen_code_index.gd. Every fun… |
| [`Tools/DiffReviewFormatter.gd`](map/Tools/DiffReviewFormatter.md) | `DiffReviewFormatter` | 379 | Rendering layer behind Tools/review_diff.gd. Turns the plain… |
| [`Tools/DiffReviewParser.gd`](map/Tools/DiffReviewParser.md) | `DiffReviewParser` | 863 | Pure review layer behind Tools/review_diff.gd. Every functio… |
| [`Tools/FontProbe.gd`](map/Tools/FontProbe.md) | — | 474 | Measures how sharp the project's UI text is at each canvas s… |
| [`Tools/GameDataValidator.gd`](map/Tools/GameDataValidator.md) | `GameDataValidator` | 898 | Pure schema and semantic rules for the game data in res://Da… |
| [`Tools/ItemRules.gd`](map/Tools/ItemRules.md) | `ItemRules` | 674 | The data gate's inventory chapter: the rules `res://Data/jso… |
| [`Tools/OneWayDoorClassifier.gd`](map/Tools/OneWayDoorClassifier.md) | `OneWayDoorClassifier` | 136 | Reversibility classification behind Tools/review_diff.gd: is… |
| [`Tools/PlaytestActions.gd`](map/Tools/PlaytestActions.md) | `PlaytestActions` | 394 | Pure parser for a playtest action script: a list of things a… |
| [`Tools/PlaytestFlags.gd`](map/Tools/PlaytestFlags.md) | `PlaytestFlags` | 95 | Merges a runner's `--flag name=true\|false` arguments into a… |
| [`Tools/PlaytestMetrics.gd`](map/Tools/PlaytestMetrics.md) | `PlaytestMetrics` | 33 | Runtime budget sampling shared by the UI playtest runner. |
| [`Tools/PlaytestRecorder.gd`](map/Tools/PlaytestRecorder.md) | `PlaytestRecorder` | 304 | Samples one `record` step: a trace row per frame per watched… |
| [`Tools/PlaytestRunner.gd`](map/Tools/PlaytestRunner.md) | — | 892 | Opens the real battle scene and drives it with real mouse/ke… |
| [`Tools/PlaytestTooltips.gd`](map/Tools/PlaytestTooltips.md) | `PlaytestTooltips` | 51 | Reads the hover slab the board draws, for the playtest steps… |
| [`Tools/ReportsDir.gd`](map/Tools/ReportsDir.md) | `ReportsDir` | 73 | Prepares the throwaway `reports/` directory a capturing tool… |
| [`Tools/ShallowSliceRule.gd`](map/Tools/ShallowSliceRule.md) | `ShallowSliceRule` | 205 | Shallow-slicing rule behind Tools/review_diff.gd: a brand-ne… |
| [`Tools/SnapshotRunner.gd`](map/Tools/SnapshotRunner.md) | — | 802 | Renders the canonical battle screens to PNGs for the "align… |
| [`Tools/TriageParser.gd`](map/Tools/TriageParser.md) | `TriageParser` | 465 | Pure task-intake layer behind Tools/triage.gd: "forward pres… |
| [`Tools/TrivialAssertionRule.gd`](map/Tools/TrivialAssertionRule.md) | `TrivialAssertionRule` | 211 | Presence-only test rule behind Tools/review_diff.gd: a newly… |
| [`Tools/UiInteractionDriver.gd`](map/Tools/UiInteractionDriver.md) | `UiInteractionDriver` | 544 | Drives a live UI with real pointer and keyboard events and r… |
| [`Tools/UiLayoutAudit.gd`](map/Tools/UiLayoutAudit.md) | `UiLayoutAudit` | 135 | Headless layout invariants for a screen at more than one vie… |
| [`Tools/ValidationReporter.gd`](map/Tools/ValidationReporter.md) | `ValidationReporter` | 225 | GitHub Actions reporting for the game-data validator: workfl… |
| [`Tools/WeakenedAssertionRule.gd`](map/Tools/WeakenedAssertionRule.md) | `WeakenedAssertionRule` | 182 | Assertion-strength rule behind Tools/review_diff.gd: a relax… |
| [`Tools/check_navigation.gd`](map/Tools/check_navigation.md) | — | 762 | Test harness for the generated navigation set in Docs/. Two… |
| [`Tools/check_scripts.gd`](map/Tools/check_scripts.md) | — | 100 | Headless compile gate: loads every project GDScript outside… |
| [`Tools/check_spine_runtime.gd`](map/Tools/check_spine_runtime.md) | — | 137 | Headless link and compatibility gate for the spine-godot GDE… |
| [`Tools/dataBuilder.gd`](map/Tools/dataBuilder.md) | `DataBuilder` | 794 | Converts the bulk-entry workbook (res://Data/xlsx/game_data.… |
| [`Tools/export_xlsx_to_json.gd`](map/Tools/export_xlsx_to_json.md) | — | 35 | Headless Excel -> JSON exporter for the game data pipeline.… |
| [`Tools/gen_code_index.gd`](map/Tools/gen_code_index.md) | — | 874 | Headless symbol-index generator for this repository. Parses… |
| [`Tools/gen_ui_theme.gd`](map/Tools/gen_ui_theme.md) | — | 138 | Writes `res://Scenes/HUD/UiTheme.tres`: the project theme, w… |
| [`Tools/review_diff.gd`](map/Tools/review_diff.md) | — | 148 | Second-pass reviewer for a branch: summarises the diff and f… |
| [`Tools/simulate_runs.gd`](map/Tools/simulate_runs.md) | — | 239 | Replays a run seed headlessly, or sweeps a range of seeds, a… |
| [`Tools/triage.gd`](map/Tools/triage.md) | — | 208 | Forward pressure: turns evidence into agent-ready task issue… |
| [`Tools/validate_gameData.gd`](map/Tools/validate_gameData.md) | `GameDataValidatorRunner` | 366 | Headless, offline validator for the whole game-data pipeline… |
| [`Tools/xlsx_reader.gd`](map/Tools/xlsx_reader.md) | `XlsxReader` | 172 | Reads an .xlsx workbook (a zip of XML parts) into { sheet_na… |

## Tests at a glance (144)

| Script | class_name | lines | role |
| --- | --- | --- | --- |
| [`GDTest/AccessibilityPlaytestTest.gd`](map/GDTest/AccessibilityPlaytestTest.md) | `AccessibilityPlaytestTest` | 185 | Locks the three accessibility switches through the only rout… |
| [`GDTest/AccessibilityProfileCoverageTest.gd`](map/GDTest/AccessibilityProfileCoverageTest.md) | `AccessibilityProfileCoverageTest` | 230 | Locks the reach of Core/Accessibility/AccessibilityProfile.g… |
| [`GDTest/AccessibilitySettingsTest.gd`](map/GDTest/AccessibilitySettingsTest.md) | `AccessibilitySettingsTest` | 213 | Locks the accessibility record and the static profile a leaf… |
| [`GDTest/AgentReferenceLibraryTest.gd`](map/GDTest/AgentReferenceLibraryTest.md) | `AgentReferenceLibraryTest` | 316 | Locks the agent reference library: `GLOSSARY.md` and the `.a… |
| [`GDTest/AllyKitHitTestTest.gd`](map/GDTest/AllyKitHitTestTest.md) | `AllyKitHitTestTest` | 167 | Locks down which board click opens an ally's kit: the unit u… |
| [`GDTest/AllyKitTest.gd`](map/GDTest/AllyKitTest.md) | `AllyKitTest` | 361 | Tests for the MOBA-style pure-skill rework of all ally kits.… |
| [`GDTest/AudioSystemTest.gd`](map/GDTest/AudioSystemTest.md) | `AudioSystemTest` | 803 | Locks the audio system end to end: - the settings model: def… |
| [`GDTest/BattleControllerPlaytestTest.gd`](map/GDTest/BattleControllerPlaytestTest.md) | `BattleControllerPlaytestTest` | 275 | Locks the player's own pad route through the battle scene: m… |
| [`GDTest/BattleEndTest.gd`](map/GDTest/BattleEndTest.md) | `BattleEndTest` | 693 | Locks the end of a battle: - a unit that dies never keeps Mo… |
| [`GDTest/BattleOverlayControllerTest.gd`](map/GDTest/BattleOverlayControllerTest.md) | `BattleOverlayControllerTest` | 171 | Locks how the overlay finds the scene it belongs to. `Battle… |
| [`GDTest/BattleScenePlaytestTest.gd`](map/GDTest/BattleScenePlaytestTest.md) | `BattleScenePlaytestTest` | 883 | Locks the player's own route through the battle scene: mount… |
| [`GDTest/BattleSceneSoakTest.gd`](map/GDTest/BattleSceneSoakTest.md) | `BattleSceneSoakTest` | 176 | Mounts and frees the shipped battle scene repeatedly and pro… |
| [`GDTest/BattleSceneStyleTest.gd`](map/GDTest/BattleSceneStyleTest.md) | `BattleSceneStyleTest` | 163 | Locks the battle scene's furniture to its scene and the shar… |
| [`GDTest/BattleStagePlaytestTest.gd`](map/GDTest/BattleStagePlaytestTest.md) | `BattleStagePlaytestTest` | 763 | Locks the two things the multi-plane backdrop must never cos… |
| [`GDTest/CameraChoreographyTest.gd`](map/GDTest/CameraChoreographyTest.md) | `CameraChoreographyTest` | 358 | Locks the camera grammar (Core/Stage/CameraChoreography.gd):… |
| [`GDTest/CanvasDropdownPlaytestTest.gd`](map/GDTest/CanvasDropdownPlaytestTest.md) | `CanvasDropdownPlaytestTest` | 211 | Locks the drop-down that is drawn on the board instead of in… |
| [`GDTest/CardDrawAnimationTest.gd`](map/GDTest/CardDrawAnimationTest.md) | `CardDrawAnimationTest` | 863 | Locks in the fake-3D card draw: - every CardUI owns its own… |
| [`GDTest/CardFlashPolicyTest.gd`](map/GDTest/CardFlashPolicyTest.md) | `CardFlashPolicyTest` | 105 | Locks in *who caused it* when the game reveals hand cards it… |
| [`GDTest/CardMergeAnimationTest.gd`](map/GDTest/CardMergeAnimationTest.md) | `CardMergeAnimationTest` | 648 | Locks in the merge: the card the player was carrying is pick… |
| [`GDTest/CardTest.gd`](map/GDTest/CardTest.md) | `CardTest` | 24 | This is the GDUnit test for Card class |
| [`GDTest/CardUITest.gd`](map/GDTest/CardUITest.md) | `CardUITest` | 111 | Tests for CardUI's runtime card feedback: the delayed value-… |
| [`GDTest/CinematicChromeTest.gd`](map/GDTest/CinematicChromeTest.md) | `CinematicChromeTest` | 112 | Locks the chrome that steps back while the cinema frame is c… |
| [`GDTest/CodeIndexTest.gd`](map/GDTest/CodeIndexTest.md) | `CodeIndexTest` | 384 | Fixture tests for Tools/CodeIndexParser.gd, the pure parsing… |
| [`GDTest/ColorUtilsTest.gd`](map/GDTest/ColorUtilsTest.md) | `ColorUtilsTest` | 23 | Locks the colour helper down as a `class_name` static utilit… |
| [`GDTest/ColorblindOverlayTest.gd`](map/GDTest/ColorblindOverlayTest.md) | `ColorblindOverlayTest` | 71 | Locks the full-screen correction layer's off/on contract: th… |
| [`GDTest/ControllerSettingsTest.gd`](map/GDTest/ControllerSettingsTest.md) | `ControllerSettingsTest` | 191 | Locks the gamepad-bindings model (Core/Input/ControllerSetti… |
| [`GDTest/ConvertButtonTest.gd`](map/GDTest/ConvertButtonTest.md) | `ConvertButtonTest` | 411 | Locks the Convert plate (`Scenes/HUD/ConvertButton.gd`): the… |
| [`GDTest/DataLoaderTest.gd`](map/GDTest/DataLoaderTest.md) | `DataLoaderTest` | 253 | Locks how DataLoader turns config.json into the runtime conf… |
| [`GDTest/DebugCommandRunnerTest.gd`](map/GDTest/DebugCommandRunnerTest.md) | `DebugCommandRunnerTest` | 148 | Locks the seams of Managers/DebugCommandRunner.gd that the t… |
| [`GDTest/DebugFlagsTest.gd`](map/GDTest/DebugFlagsTest.md) | `DebugFlagsTest` | 82 | Locks the debug palette's Flags tab (Scenes/HUD/DebugMenuPop… |
| [`GDTest/DebugMenuTest.gd`](map/GDTest/DebugMenuTest.md) | `DebugMenuTest` | 875 | Locks the tester debug tools (Debug button -> DebugMenuPopup… |
| [`GDTest/DeterminismTest.gd`](map/GDTest/DeterminismTest.md) | `DeterminismTest` | 485 | Locks the property the whole telemetry story rests on: a bat… |
| [`GDTest/DiffReviewAssertionTest.gd`](map/GDTest/DiffReviewAssertionTest.md) | `DiffReviewAssertionTest` | 242 | Fixture tests for the assertion-strength rule behind Tools/r… |
| [`GDTest/DiffReviewCommentTest.gd`](map/GDTest/DiffReviewCommentTest.md) | `DiffReviewCommentTest` | 117 | Fixture tests for the comment-hygiene rule in Tools/DiffRevi… |
| [`GDTest/DiffReviewOwnerSummaryTest.gd`](map/GDTest/DiffReviewOwnerSummaryTest.md) | `DiffReviewOwnerSummaryTest` | 221 | Fixture tests for the plain-English owner check Tools/DiffRe… |
| [`GDTest/DiffReviewScopeTest.gd`](map/GDTest/DiffReviewScopeTest.md) | `DiffReviewScopeTest` | 32 | Fixture tests for which paths the review rules may read a de… |
| [`GDTest/DiffReviewSliceTest.gd`](map/GDTest/DiffReviewSliceTest.md) | `DiffReviewSliceTest` | 228 | Fixture tests for the shallow-slicing rule behind Tools/revi… |
| [`GDTest/DiffReviewTautologyTest.gd`](map/GDTest/DiffReviewTautologyTest.md) | `DiffReviewTautologyTest` | 175 | Fixture tests for the presence-only test rule behind Tools/r… |
| [`GDTest/DiffReviewTest.gd`](map/GDTest/DiffReviewTest.md) | `DiffReviewTest` | 900 | Fixture tests for the review layer behind Tools/review_diff.… |
| [`GDTest/DisplayDebugPlaytestTest.gd`](map/GDTest/DisplayDebugPlaytestTest.md) | `DisplayDebugPlaytestTest` | 288 | Locks the tester's own route to a vertical-monitor reproduct… |
| [`GDTest/DisplayModePlanTest.gd`](map/GDTest/DisplayModePlanTest.md) | `DisplayModePlanTest` | 268 | Locks the translation from a display record to a window on a… |
| [`GDTest/DisplayOptionBindingTest.gd`](map/GDTest/DisplayOptionBindingTest.md) | `DisplayOptionBindingTest` | 674 | Locks the display binding: both records are saved together,… |
| [`GDTest/DisplayRevertPlaytestTest.gd`](map/GDTest/DisplayRevertPlaytestTest.md) | `DisplayRevertPlaytestTest` | 298 | Locks the display-change countdown and the revert behind it.… |
| [`GDTest/DisplayScaleKeeperTest.gd`](map/GDTest/DisplayScaleKeeperTest.md) | `DisplayScaleKeeperTest` | 93 | Locks the node that notices the player moving the window bet… |
| [`GDTest/EffectBlockMessageTest.gd`](map/GDTest/EffectBlockMessageTest.md) | `EffectBlockMessageTest` | 115 | Locks the colours of the battle-log lines EffectBlock writes… |
| [`GDTest/EndTurnButtonTest.gd`](map/GDTest/EndTurnButtonTest.md) | `EndTurnButtonTest` | 370 | Locks the End Turn plate (`Scenes/HUD/EndTurnButton.gd`): th… |
| [`GDTest/EnemySkillBalanceTest.gd`](map/GDTest/EnemySkillBalanceTest.md) | `EnemySkillBalanceTest` | 260 | Locks the enemy-skill balance pass: - an enemy threshold mat… |
| [`GDTest/EnemyTurnOverlapTest.gd`](map/GDTest/EnemyTurnOverlapTest.md) | `EnemyTurnOverlapTest` | 231 | Locks the enemy-turn overlap ("fast mode" pacing): - consecu… |
| [`GDTest/EnemyUltAuraTest.gd`](map/GDTest/EnemyUltAuraTest.md) | `EnemyUltAuraTest` | 131 | Locks in the enemy Ultimate warning lifecycle. The crimson c… |
| [`GDTest/EventBusContractTest.gd`](map/GDTest/EventBusContractTest.md) | `EventBusContractTest` | 107 | Locks the global bus to signals something actually reads: ev… |
| [`GDTest/FeatureFlagsTest.gd`](map/GDTest/FeatureFlagsTest.md) | `FeatureFlagsTest` | 336 | Locks the feature-flag registry (Core/FeatureFlags.gd): dete… |
| [`GDTest/FontOversamplingTest.gd`](map/GDTest/FontOversamplingTest.md) | `FontOversamplingTest` | 48 | Locks the atlas density policy on the scales this game reall… |
| [`GDTest/GameDataValidatorTest.gd`](map/GDTest/GameDataValidatorTest.md) | `GameDataValidatorTest` | 804 | Locks every rule the game-data gate enforces (Tools/validate… |
| [`GDTest/GameStateMergeTest.gd`](map/GDTest/GameStateMergeTest.md) | `GameStateMergeTest` | 79 | Locks in where a merged card lands in hand: it takes the slo… |
| [`GDTest/GameplaySettingsTest.gd`](map/GDTest/GameplaySettingsTest.md) | `GameplaySettingsTest` | 206 | Locks the gameplay record and the pace it publishes: Core/Ga… |
| [`GDTest/GeneralTabPlaytestTest.gd`](map/GDTest/GeneralTabPlaytestTest.md) | `GeneralTabPlaytestTest` | 480 | Locks the General page the way a player reaches it: the wind… |
| [`GDTest/GraphicsSettingsTest.gd`](map/GDTest/GraphicsSettingsTest.md) | `GraphicsSettingsTest` | 281 | Locks the display record: the shipped defaults, the resoluti… |
| [`GDTest/GridInventoryTest.gd`](map/GDTest/GridInventoryTest.md) | `GridInventoryTest` | 257 | Locks the shared bag in `Core/Inventory/`: the footprints a… |
| [`GDTest/HealthBarTicksTest.gd`](map/GDTest/HealthBarTicksTest.md) | `HealthBarTicksTest` | 85 | Pins the decade ruler on its own, so the maths needs no bar,… |
| [`GDTest/HookPipelineParityTest.gd`](map/GDTest/HookPipelineParityTest.md) | `HookPipelineParityTest` | 62 | Locks the promise the hook pipeline ships on: with nothing i… |
| [`GDTest/HookPipelineTest.gd`](map/GDTest/HookPipelineTest.md) | `HookPipelineTest` | 467 | Locks the modifier pipeline in `Core/Hooks/`: the number it… |
| [`GDTest/HotkeySettingsTest.gd`](map/GDTest/HotkeySettingsTest.md) | `HotkeySettingsTest` | 286 | Locks the keyboard-bindings model (Core/Input/HotkeySettings… |
| [`GDTest/HudIntroFadeTest.gd`](map/GDTest/HudIntroFadeTest.md) | `HudIntroFadeTest` | 95 | Locks the opening fade (Scenes/BattleScene/HudIntroFade.gd):… |
| [`GDTest/HudTabsStyleTest.gd`](map/GDTest/HudTabsStyleTest.md) | `HudTabsStyleTest` | 124 | Locks both tab strips to `HudPanelTheme.tres`: the options w… |
| [`GDTest/HudTooltipOverlayPlaytestTest.gd`](map/GDTest/HudTooltipOverlayPlaytestTest.md) | `HudTooltipOverlayPlaytestTest` | 604 | Locks where a hovered top-bar widget's tooltip is drawn, thr… |
| [`GDTest/HudTooltipTest.gd`](map/GDTest/HudTooltipTest.md) | `HudTooltipTest` | 868 | Locks the top-bar hover tooltips (HudTooltip) and the slab t… |
| [`GDTest/ImpactPolicyTest.gd`](map/GDTest/ImpactPolicyTest.md) | `ImpactPolicyTest` | 116 | Locks what a landed hit is worth to the camera (Core/Stage/I… |
| [`GDTest/InventoryDragPlaytestTest.gd`](map/GDTest/InventoryDragPlaytestTest.md) | `InventoryDragPlaytestTest` | 317 | Locks the bag's drag gestures through real input: a piece li… |
| [`GDTest/InventoryGuardPlaytestTest.gd`](map/GDTest/InventoryGuardPlaytestTest.md) | `InventoryGuardPlaytestTest` | 873 | Locks the bag window's guard rails through real input: a loc… |
| [`GDTest/InventoryInspectorPlaytestTest.gd`](map/GDTest/InventoryInspectorPlaytestTest.md) | `InventoryInspectorPlaytestTest` | 423 | Locks the item viewer's layout through real input: the recip… |
| [`GDTest/InventoryModalPlaytestTest.gd`](map/GDTest/InventoryModalPlaytestTest.md) | `InventoryModalPlaytestTest` | 384 | Locks the modal contract of the bag window and the pile view… |
| [`GDTest/InventoryPlaytestTest.gd`](map/GDTest/InventoryPlaytestTest.md) | `InventoryPlaytestTest` | 895 | Locks the player's own route through the shared bag: mount t… |
| [`GDTest/InventoryScreenFitTest.gd`](map/GDTest/InventoryScreenFitTest.md) | `InventoryScreenFitTest` | 49 | Pins the single screen-fit call: the grid cell, the viewer a… |
| [`GDTest/InventoryStyleTest.gd`](map/GDTest/InventoryStyleTest.md) | `InventoryStyleTest` | 391 | Locks the bag window's furniture to its scene and the shared… |
| [`GDTest/InventoryTooltipWrapTest.gd`](map/GDTest/InventoryTooltipWrapTest.md) | `InventoryTooltipWrapTest` | 37 | Locks the hover card's effect wrap: a translated line with n… |
| [`GDTest/InventoryViewportPlaytestTest.gd`](map/GDTest/InventoryViewportPlaytestTest.md) | `InventoryViewportPlaytestTest` | 318 | Holds the bag window inside the logical viewport every acces… |
| [`GDTest/InventoryWindowPlaytestTest.gd`](map/GDTest/InventoryWindowPlaytestTest.md) | `InventoryWindowPlaytestTest` | 899 | Locks the bag window's own furniture through real input: the… |
| [`GDTest/ItemRulesTest.gd`](map/GDTest/ItemRulesTest.md) | `ItemRulesTest` | 450 | Locks every rule the game-data gate enforces on `items.json`… |
| [`GDTest/ItemShapeIconTest.gd`](map/GDTest/ItemShapeIconTest.md) | `ItemShapeIconTest` | 213 | Pins the silhouette's geometry: cells that touch are painted… |
| [`GDTest/ItemSocketTest.gd`](map/GDTest/ItemSocketTest.md) | `ItemSocketTest` | 634 | Locks the compositional socket system in `Core/Inventory/`:… |
| [`GDTest/JsonCoerceTest.gd`](map/GDTest/JsonCoerceTest.md) | `JsonCoerceTest` | 37 | Pins the JSON coercion contract shared by loaders, serialize… |
| [`GDTest/KanbanPluginTest.gd`](map/GDTest/KanbanPluginTest.md) | `KanbanPluginTest` | 387 | Locks the vendored Kanban board's schema and the scripts thi… |
| [`GDTest/KeywordGlossaryTest.gd`](map/GDTest/KeywordGlossaryTest.md) | `KeywordGlossaryTest` | 423 | Locks the chained keyword extraction down: the cards a skill… |
| [`GDTest/KeywordInspectionTest.gd`](map/GDTest/KeywordInspectionTest.md) | `KeywordInspectionTest` | 212 | Locks the two surfaces a player points at, driven by real po… |
| [`GDTest/KitProseFormatterTest.gd`](map/GDTest/KitProseFormatterTest.md) | `KitProseFormatterTest` | 227 | Tests for the kit-panel prose: human math glyphs, a grouped… |
| [`GDTest/LanguageSettingsTest.gd`](map/GDTest/LanguageSettingsTest.md) | `LanguageSettingsTest` | 149 | Locks the language record: the ten shipped locales, the samp… |
| [`GDTest/MergeDuringSkillPlaytestTest.gd`](map/GDTest/MergeDuringSkillPlaytestTest.md) | `MergeDuringSkillPlaytestTest` | 230 | A merge the player drops while an ally's skill or ultimate i… |
| [`GDTest/MessageLogTest.gd`](map/GDTest/MessageLogTest.md) | `MessageLogTest` | 48 | Locks the battle message log: the game authors it in BBCode… |
| [`GDTest/MoxieOrbHoverTest.gd`](map/GDTest/MoxieOrbHoverTest.md) | `MoxieOrbHoverTest` | 186 | Locks the Moxie orb's hover pop: a real pointer scales the m… |
| [`GDTest/OneWayDoorReviewTest.gd`](map/GDTest/OneWayDoorReviewTest.md) | `OneWayDoorReviewTest` | 186 | Fixture tests for the reversibility axis of Tools/review_dif… |
| [`GDTest/PauseMenuPlaytestTest.gd`](map/GDTest/PauseMenuPlaytestTest.md) | `PauseMenuPlaytestTest` | 284 | Locks the player's own route through the pause menu: the top… |
| [`GDTest/PileSummaryTest.gd`](map/GDTest/PileSummaryTest.md) | `PileSummaryTest` | 126 | Locks the read-only views the pile viewer renders (Core/Pile… |
| [`GDTest/PileViewerPlaytestTest.gd`](map/GDTest/PileViewerPlaytestTest.md) | `PileViewerPlaytestTest` | 401 | Locks the player's own route into the Deck / Discard pile vi… |
| [`GDTest/PileViewerStyleTest.gd`](map/GDTest/PileViewerStyleTest.md) | `PileViewerStyleTest` | 273 | Locks the pile viewer's furniture to its scene and the share… |
| [`GDTest/PlaytestActionsTest.gd`](map/GDTest/PlaytestActionsTest.md) | `PlaytestActionsTest` | 180 | Locks the playtest action-script parser (Tools/PlaytestActio… |
| [`GDTest/PlaytestFlagsTest.gd`](map/GDTest/PlaytestFlagsTest.md) | `PlaytestFlagsTest` | 171 | Locks the `--flag` grammar a capture is configured with (Too… |
| [`GDTest/PlaytestMetricsTest.gd`](map/GDTest/PlaytestMetricsTest.md) | `PlaytestMetricsTest` | 17 | Pins the runtime budget thresholds reported by the UI playte… |
| [`GDTest/PlaytestRecorderTest.gd`](map/GDTest/PlaytestRecorderTest.md) | `PlaytestRecorderTest` | 150 | Locks the trace row a `record` step writes (Tools/PlaytestRe… |
| [`GDTest/ReportsDirTest.gd`](map/GDTest/ReportsDirTest.md) | `ReportsDirTest` | 97 | Locks the output-directory helper every capturing tool goes… |
| [`GDTest/RunRngTest.gd`](map/GDTest/RunRngTest.md) | `RunRngTest` | 222 | Locks the named-stream split (Core/RunRng.gd): a purpose's s… |
| [`GDTest/RunSaveCheckpointTest.gd`](map/GDTest/RunSaveCheckpointTest.md) | `RunSaveCheckpointTest` | 211 | Locks the seam between one run and the file it is kept in (`… |
| [`GDTest/RunSaveResumePlaytestTest.gd`](map/GDTest/RunSaveResumePlaytestTest.md) | `RunSaveResumePlaytestTest` | 296 | Locks the player's own route back into a stored run: the off… |
| [`GDTest/RunSaveSerializerTest.gd`](map/GDTest/RunSaveSerializerTest.md) | `RunSaveSerializerTest` | 556 | Locks the run snapshot (Core/Save/RunSaveSerializer.gd) agai… |
| [`GDTest/RunSaveStoreTest.gd`](map/GDTest/RunSaveStoreTest.md) | `RunSaveStoreTest` | 154 | Locks the crash-safe half of the run checkpoint (Core/Save/R… |
| [`GDTest/SettingsChromePlaytestTest.gd`](map/GDTest/SettingsChromePlaytestTest.md) | `SettingsChromePlaytestTest` | 150 | Locks the chrome the options window wears above and around i… |
| [`GDTest/SettingsPopupStyleTest.gd`](map/GDTest/SettingsPopupStyleTest.md) | `SettingsPopupStyleTest` | 298 | Locks the options window's shell to its scene and the shared… |
| [`GDTest/SettingsRowStyleTest.gd`](map/GDTest/SettingsRowStyleTest.md) | `SettingsRowStyleTest` | 136 | Locks the record-backed options pages to the shared HUD them… |
| [`GDTest/SettingsStorageTest.gd`](map/GDTest/SettingsStorageTest.md) | `SettingsStorageTest` | 74 | Locks the shared settings file contract: schema-versioned wr… |
| [`GDTest/SettingsViewportPlaytestTest.gd`](map/GDTest/SettingsViewportPlaytestTest.md) | `SettingsViewportPlaytestTest` | 193 | Holds the options window inside the screen the player is act… |
| [`GDTest/SkillCameraTargetsTest.gd`](map/GDTest/SkillCameraTargetsTest.md) | `SkillCameraTargetsTest` | 118 | Locks what a camera cue is handed after a skill resolves (Sk… |
| [`GDTest/SkillContextFactoryTest.gd`](map/GDTest/SkillContextFactoryTest.md) | `SkillContextFactoryTest` | 346 | Locks Managers/SkillContextFactory.gd directly: the callable… |
| [`GDTest/SpinePortraitFallbackTest.gd`](map/GDTest/SpinePortraitFallbackTest.md) | `SpinePortraitFallbackTest` | 221 | Locks the beat a unit with no playable clip still gets (Scen… |
| [`GDTest/StageCameraRigTest.gd`](map/GDTest/StageCameraRigTest.md) | `StageCameraRigTest` | 590 | Locks the arithmetic behind the multi-plane battle backdrop… |
| [`GDTest/StatusCatalogTest.gd`](map/GDTest/StatusCatalogTest.md) | `StatusCatalogTest` | 194 | Tests for the buff/debuff status system: Unit.statuses + Sta… |
| [`GDTest/StatusRegistryTest.gd`](map/GDTest/StatusRegistryTest.md) | `StatusRegistryTest` | 166 | Locks `Core/StatusRegistry.gd`: the lazy read of `statuses.j… |
| [`GDTest/SteamInputDetectorTest.gd`](map/GDTest/SteamInputDetectorTest.md) | `SteamInputDetectorTest` | 140 | Locks the Steam Input rules (Core/Input/SteamInputDetector.g… |
| [`GDTest/StoneTextTest.gd`](map/GDTest/StoneTextTest.md) | `StoneTextTest` | 265 | Locks the wording the inventory panel draws for a socketed i… |
| [`GDTest/TelemetryConsentTest.gd`](map/GDTest/TelemetryConsentTest.md) | `TelemetryConsentTest` | 347 | Locks the telemetry opt-in gate: - an unanswered consent is… |
| [`GDTest/TelemetryDecisionTest.gd`](map/GDTest/TelemetryDecisionTest.md) | `TelemetryDecisionTest` | 179 | Locks Core/Telemetry/TelemetryDecision.gd directly. GDTest/T… |
| [`GDTest/TelemetryFoundationTest.gd`](map/GDTest/TelemetryFoundationTest.md) | `TelemetryFoundationTest` | 57 | Locks the data foundation the telemetry system keys on: ever… |
| [`GDTest/TelemetryTest.gd`](map/GDTest/TelemetryTest.md) | `TelemetryTest` | 750 | Locks the gameplay recorder end to end: a real battle throug… |
| [`GDTest/TelemetryUploaderAuthTest.gd`](map/GDTest/TelemetryUploaderAuthTest.md) | `TelemetryUploaderAuthTest` | 264 | Locks the uploader's credential circuit breaker (Managers/Te… |
| [`GDTest/TelemetryUploaderTest.gd`](map/GDTest/TelemetryUploaderTest.md) | `TelemetryUploaderTest` | 879 | Locks the uploader's delivery rules (Managers/TelemetryUploa… |
| [`GDTest/TooltipDisciplineTest.gd`](map/GDTest/TooltipDisciplineTest.md) | `TooltipDisciplineTest` | 132 | Locks the authoring rule in `.cline/rules/ui.md`: a tooltip… |
| [`GDTest/TooltipIconCatalogTest.gd`](map/GDTest/TooltipIconCatalogTest.md) | `TooltipIconCatalogTest` | 199 | Tests for the inline tooltip icon system (TooltipIconCatalog… |
| [`GDTest/TooltipInspectionPlaytestTest.gd`](map/GDTest/TooltipInspectionPlaytestTest.md) | `TooltipInspectionPlaytestTest` | 546 | Drives the player's own route through the shipped scene for… |
| [`GDTest/TooltipInspectionStateTest.gd`](map/GDTest/TooltipInspectionStateTest.md) | `TooltipInspectionStateTest` | 261 | Locks the tooltip's lifecycle down: when a hovered callout m… |
| [`GDTest/TooltipSettingsTest.gd`](map/GDTest/TooltipSettingsTest.md) | `TooltipSettingsTest` | 98 | Locks the TooltipSettings record and the TooltipProfile mirr… |
| [`GDTest/TopBarHoverPopTest.gd`](map/GDTest/TopBarHoverPopTest.md) | `TopBarHoverPopTest` | 327 | Locks the top bar's one hover language: the four items that… |
| [`GDTest/TranslationLoaderTest.gd`](map/GDTest/TranslationLoaderTest.md) | `TranslationLoaderTest` | 179 | Locks the runtime translation loader: the `.po` parser, the… |
| [`GDTest/TriageParserTest.gd`](map/GDTest/TriageParserTest.md) | `TriageParserTest` | 191 | Locks the task-intake rules (Tools/TriageParser.gd): every t… |
| [`GDTest/TurnLoopTest.gd`](map/GDTest/TurnLoopTest.md) | `TurnLoopTest` | 696 | Locks the turn machine in Managers/GameManager.gd: the eight… |
| [`GDTest/UiFontCoverageTest.gd`](map/GDTest/UiFontCoverageTest.md) | `UiFontCoverageTest` | 283 | Locks the interface's font chain: the project theme must dra… |
| [`GDTest/UiInteractionTest.gd`](map/GDTest/UiInteractionTest.md) | `UiInteractionTest` | 361 | Locks the real-input driver (Tools/UiInteractionDriver.gd):… |
| [`GDTest/UiLayoutResolutionTest.gd`](map/GDTest/UiLayoutResolutionTest.md) | `UiLayoutResolutionTest` | 219 | Layout invariants that must hold at more than one viewport s… |
| [`GDTest/UiSnapshotTest.gd`](map/GDTest/UiSnapshotTest.md) | `UiSnapshotTest` | 83 | Locks the seams the UI snapshot pipeline (Tools/snapshot_run… |
| [`GDTest/UiTokensTest.gd`](map/GDTest/UiTokensTest.md) | `UiTokensTest` | 164 | Pins the two UI tables so the promise each one makes in pros… |
| [`GDTest/UnitHealthBarTest.gd`](map/GDTest/UnitHealthBarTest.md) | `UnitHealthBarTest` | 787 | Locks the HP / shield bar down before and after it moved out… |
| [`GDTest/UnitHudPlaytestTest.gd`](map/GDTest/UnitHudPlaytestTest.md) | `UnitHudPlaytestTest` | 223 | Locks the status badge through the route a player takes: a r… |
| [`GDTest/UnitHudReadabilityTest.gd`](map/GDTest/UnitHudReadabilityTest.md) | `UnitHudReadabilityTest` | 661 | Locks what a unit widget says without a hover: the `current/… |
| [`GDTest/UnitInspectorPlaytestTest.gd`](map/GDTest/UnitInspectorPlaytestTest.md) | `UnitInspectorPlaytestTest` | 637 | Locks the player's own route into the unit inspector: mount… |
| [`GDTest/UnitInspectorStyleTest.gd`](map/GDTest/UnitInspectorStyleTest.md) | `UnitInspectorStyleTest` | 389 | Locks the frame's own geometry down: one square surface acro… |
| [`GDTest/UnitUIStyleTest.gd`](map/GDTest/UnitUIStyleTest.md) | `UnitUIStyleTest` | 177 | Locks the unit widget's furniture to its scene and the share… |
| [`GDTest/VendoredPluginsSmokeTest.gd`](map/GDTest/VendoredPluginsSmokeTest.md) | `VendoredPluginsSmokeTest` | 94 | Smoke tests for the two vendored editor plugins (Controller… |

