<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Telemetry/TelemetryConsent.gd` — `class_name TelemetryConsent` extends `RefCounted`

`197` lines · [back to the map](../../../CODEBASE_MAP.md)

> Explicit opt-in gate for gameplay telemetry. The player is asked on every launch, before the first battle starts: nothing is collected until they press "Allow",…

Sections: Enums · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L16-20 `enum Status` = UNDECIDED, GRANTED, DECLINED

Constants:
- L29 `CONSENT_VERSION: int = 2` — Bump this when the disclosure text changes so the stored answer is recognisably older than the wording it was given for. v2: the window was restyled and the wor…
- L30 `SCHEMA_VERSION: int = 1`
- L31 `DEFAULT_PATH: String = "user://telemetry_consent.json"`
- L32 `STATUS_GRANTED: String = "granted"`
- L33 `STATUS_DECLINED: String = "declined"`

State:
- L40 `storage_path: String = DEFAULT_PATH` — Where this record reads and writes its answer. Every mutating method defaults to it, so a caller can point one instance at a throwaway file (a test) without pas…
- L41 `status: int = Status.UNDECIDED`
- L42 `consent_version: int = 0`
- L43 `decided_at_unix: float = 0.0`
- L51 `_answered_this_launch: bool = false`

Public API:
- L66-67 `static answered_this_launch() -> bool` — True when the player answered the disclosure during this launch. A stored "granted" from an earlier session is deliberately not enough: the recorder requires th…
- L71-72 `static reset_launch_flag() -> void` — Test seam: forgets that this launch was answered.
- L76-77 `is_decided() -> bool` — True once the player answered the current disclosure version.
- L81-82 `needs_prompt() -> bool` — True while the disclosure still has to be shown.
- L86-87 `is_granted() -> bool` — True only for the explicit "Agree" answer of the current version.
- L91-96 `decide(agreed: bool) -> void` — Stores the answer and persists it. Passing false keeps collection fully off.
- L100-105 `reset() -> void` — Forgets the answer (used by tests and a future "change my mind" control).
- L109-136 `load_from_path(path: String = "") -> void` — Re-reads the answer from disk (no-op when the file is missing/corrupt).
- L140-157 `save_to_path(path: String = "") -> bool` — Writes the answer to disk. Returns true when the file could be written.
- L161-162 `static load_from(path: String = DEFAULT_PATH) -> TelemetryConsent` — Convenience factory; equivalent to TelemetryConsent.new(path).

Private:
- L55-57 `_init`
- L166-171 `_status_key`
- L174-185 `_to_int`
- L188-195 `_to_float`

Uses: —
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TurnLoopTest.gd, Managers/TelemetryManager.gd, Managers/TelemetryUploader.gd, Scenes/BattleScene/ConsentGateBinding.gd, Scenes/HUD/TelemetryConsentPopup.gd
Loads: —

