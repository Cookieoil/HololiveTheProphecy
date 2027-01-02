<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Telemetry/TelemetryConsent.gd` — `class_name TelemetryConsent` extends `RefCounted`

`183` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L48 `_answered_this_launch: bool = false`

Public API:
- L63-64 `static answered_this_launch() -> bool` — True when the player answered the disclosure during this launch. A stored "granted" from an earlier session is deliberately not enough: the recorder requires th…
- L68-69 `static reset_launch_flag() -> void` — Test seam: forgets that this launch was answered.
- L73-74 `is_decided() -> bool` — True once the player answered the current disclosure version.
- L78-79 `needs_prompt() -> bool` — True while the disclosure still has to be shown.
- L83-84 `is_granted() -> bool` — True only for the explicit "Agree" answer of the current version.
- L88-93 `decide(agreed: bool) -> void` — Stores the answer and persists it. Passing false keeps collection fully off.
- L97-102 `reset() -> void` — Forgets the answer (used by tests and a future "change my mind" control).
- L106-132 `load_from_path(path: String = "") -> void` — Re-reads the answer from disk (no-op when the file is missing/corrupt).
- L136-153 `save_to_path(path: String = "") -> bool` — Writes the answer to disk. Returns true when the file could be written.
- L157-158 `static load_from(path: String = DEFAULT_PATH) -> TelemetryConsent` — Convenience factory; equivalent to TelemetryConsent.new(path).

Private:
- L52-54 `_init`
- L162-167 `_status_key`
- L170-171 `_to_int`
- L174-181 `_to_float`

Uses: JsonCoerce
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/ConvertButtonTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryTest.gd, GDTest/TelemetryUploaderTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Managers/TelemetryManager.gd, Managers/TelemetryUploader.gd, Scenes/BattleScene/ConsentGateBinding.gd, Scenes/HUD/TelemetryConsentPopup.gd
Loads: —

