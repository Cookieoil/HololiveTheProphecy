<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/ConsentGateBinding.gd` — `class_name ConsentGateBinding` extends `RefCounted`

`88` lines · [back to the map](../../../CODEBASE_MAP.md)

> The launch-time telemetry disclosure, and the outbox uploader behind it. Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the pause-menu and…

Sections: Constants · Public Variables · Public Methods · Private Methods · Signal Handlers

Constants:
- L19 `LAYER: int = UiLayers.CONSENT_GATE` — Above the HUD, the tooltip layer, the tester palette, the options window and the pause menu, so nothing can draw over the one surface that owns the screen until…
- L20 `LAYER_NAME: String = "ConsentLayer"`
- L21 `POPUP_NAME: String = "ConsentPopup"`
- L22 `UPLOADER_NAME: String = "TelemetryUploader"`

State:
- L28 `popup: TelemetryConsentPopup` — The disclosure itself, exposed because every playtest dismisses it by clicking the button a player clicks rather than by calling into it.
- L29 `layer: CanvasLayer`
- L32 `uploader: TelemetryUploader` — Inert (no request at all) until `telemetry/endpoint` is configured, so a local-only build never talks to a network.

Public API:
- L38-55 `setup(scene: Node, path_override: String = "") -> void` — Builds the disclosure and its uploader. `path_override` points the player's stored answer at a throwaway file, so a capture or a playtest never overwrites the r…
- L60-66 `run() -> void` — Shows the disclosure when it still has to be answered. Callers `await` this to hold the battle until the player decides, and the outbox is only drained after an…
- L70-75 `should_prompt() -> bool` — True when this launch still has to ask. Headless runs never do.

Private:
- L79-81 `_drain`
- L85-86 `_on_game_over`

Uses: TelemetryConsent, TelemetryConsentPopup, TelemetryUploader, UiLayers
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

