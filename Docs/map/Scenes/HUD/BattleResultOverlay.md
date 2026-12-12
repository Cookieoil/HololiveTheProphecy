<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleResultOverlay.gd` — `class_name BattleResultOverlay` extends `Control`

`370` lines · [back to the map](../../../CODEBASE_MAP.md)

> End-of-battle cutscene, staged like a big-budget result screen. Built in code and mounted on its own CanvasLayer, like DebugMenuPopup, so no .tscn is hand-edite…

Sections: Signals · Constants · Exports · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `restart_requested` — The player pressed "Play Again". The owner decides how to restart the battle (BattleScene reloads the battle scene), so this overlay never restarts itself.

Constants:
- L22 `BACKDROP_SHADER: Shader`
- L23 `EMBLEM_SHADER: Shader`
- L25 `PLACEHOLDER_VICTORY_ICON: Texture2D`
- L26 `PLACEHOLDER_DEFEAT_ICON: Texture2D`
- L30 `EMBLEM_SIZE: float = 112.0` — Emblem size, and how far the title laps over its bottom edge. Negative, so the two read as one mark instead of a stacked list.
- L31 `ICON_TITLE_OVERLAP: int = -30`
- L34 `ROW_SEPARATION: int = 16` — Space between the mark and the action prompt below it.
- L36 `TITLE_FONT_SIZE: int = 56`
- L39 `TITLE_TRACK_FROM: int = 22` — Tracking at the start of the reveal and where it locks. Condensing the letters into place is what makes the title feel stamped rather than simply faded in.
- L40 `TITLE_TRACK_TO: int = 14`
- L41 `GHOST_FONT_TRACK: int = 16`
- L47 `GHOST_PEAK_ALPHA: float = 0.12` — The ghost imprint: a wider, fainter copy of the same word that appears with the title, then drifts outward and thins away behind it. Kept very low contrast and…
- L48 `GHOST_SCALE: float = 1.04`
- L49 `GHOST_IN_TIME: float = 0.22`
- L50 `GHOST_DRIFT_TIME: float = 0.70`
- L51 `GHOST_FADE_TIME: float = 0.50`
- L55 `BACKDROP_FADE_TIME: float = 0.24` — Cutscene pacing. Short on purpose: it plays after the last hit, so it must not make a finished battle feel slow. Three beats - the hush, the stamp, the prompt.
- L56 `BAND_OPEN_TIME: float = 0.42`
- L57 `RULE_WIPE_TIME: float = 0.52`
- L58 `BEAT_GAP: float = 0.06`
- L59 `MARK_IN_TIME: float = 0.34`
- L60 `CONTENT_SCALE_FROM: float = 0.97`
- L61 `PROMPT_GAP: float = 0.34`
- L62 `PROMPT_IN_TIME: float = 0.24`
- L65 `VICTORY_TITLE: Color = Color(0.93, 0.83, 0.56, 1.0)` — SDR-only palette. Every channel stays at or below 1.0 so nothing blooms.
- L66 `DEFEAT_TITLE: Color = Color(0.86, 0.42, 0.40, 1.0)`
- L68 `VICTORY_SEAL: Color = Color(0.76, 0.64, 0.38, 1.0)` — The seal's ink: burnished antique gold for a win, a brighter red for a loss.
- L69 `DEFEAT_SEAL: Color = Color(0.82, 0.34, 0.32, 1.0)`
- L72 `VICTORY_GRADE: Color = Color(0.86, 0.80, 0.68, 1.0)` — What the drained battlefield leans towards: warm parchment for a win, a deep blood red for a loss.
- L73 `DEFEAT_GRADE: Color = Color(0.80, 0.18, 0.16, 1.0)`
- L75 `TITLE_TEXT_VICTORY: String = "VICTORY"`
- L76 `TITLE_TEXT_DEFEAT: String = "DEFEAT"`

Exports:
- L81 `victory_icon: Texture2D = PLACEHOLDER_VICTORY_ICON` — Placeholder emblem for a won battle (swapped for hand-drawn art later).
- L83 `defeat_icon: Texture2D = PLACEHOLDER_DEFEAT_ICON` — Placeholder emblem for a lost battle (swapped for hand-drawn art later).
- L86 `raw_emblem_mode: bool = false` — Draw the emblem as authored instead of etching it into a seal. Turn this on once a bespoke crest replaces the placeholder icons.

State:
- L90 `_backdrop: ColorRect`
- L91 `_backdrop_mat: ShaderMaterial`
- L92 `_center: CenterContainer`
- L93 `_column: VBoxContainer`
- L94 `_mark: VBoxContainer`
- L95 `_emblem: TextureRect`
- L96 `_emblem_mat: ShaderMaterial`
- L97 `_title_stack: MarginContainer`
- L98 `_title: Label`
- L99 `_title_ghost: Label`
- L100 `_title_variation: FontVariation`
- L101 `_ghost_variation: FontVariation`
- L102 `_prompt: BattleResultPrompt`
- L103 `_cutscene: Tween`
- L104 `_ghost_tween: Tween`
- L105 `_is_showing: bool = false`

Public API:
- L125-177 `play_cutscene(victory: bool) -> void` — Plays the cutscene for a finished battle and keeps the banner on screen until the player presses "Play Again". Callers may `await` it.
- L181-182 `is_showing() -> bool` — True while the result banner owns the screen.

Private:
- L110-119 `_init`
- L186-218 `_build_ui`
- L224-258 `_build_mark`
- L261-269 `_build_title_label`
- L272-287 `_configure`
- L292-301 `_reset_cutscene_pose`
- L307-321 `_start_ghost_tween`
- L324-325 `_set_band_open`
- L330-332 `_sync_screen_size`
- L335-336 `_set_rule_wipe`
- L339-340 `_set_title_tracking`
- L343-345 `_sync_column_pivot`
- L348-350 `_sync_ghost_pivot`
- L353-359 `_kill_cutscene`
- L364-368 `_on_restart_pressed`

Uses: AccessibilityProfile, BattleResultPrompt
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/BattleEndTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: res://Scenes/HUD/BattleResultBackdrop.gdshader, res://Scenes/HUD/BattleResultEmblem.gdshader, res://Scenes/BattleScene/Assets/icon2.png, res://Scenes/BattleScene/Assets/icon.svg

