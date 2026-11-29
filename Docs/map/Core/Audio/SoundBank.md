<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Audio/SoundBank.gd` — `class_name SoundBank` extends `Resource`

`50` lines · [back to the map](../../../CODEBASE_MAP.md)

> Semantic catalogue of every sound the game can play, keyed by a stable id. Gameplay code and the EventBus hooks name a *moment* (`damage_hit`, `card_merge`), ne…

Sections: Constants · Exports · Public Methods

Constants:
- L13 `UI_CLICK: StringName = &"ui_click"` — Moment ids the game asks for. Constants rather than loose strings, so a typo is a compile error instead of a sound that silently never plays.
- L14 `UI_HOVER: StringName = &"ui_hover"`
- L15 `UI_PANEL_OPEN: StringName = &"ui_panel_open"`
- L16 `UI_PANEL_CLOSE: StringName = &"ui_panel_close"`
- L17 `CARD_DRAW: StringName = &"card_draw"`
- L18 `CARD_PLAY: StringName = &"card_play"`
- L19 `CARD_DISCARD: StringName = &"card_discard"`
- L20 `CARD_MERGE: StringName = &"card_merge"`
- L21 `DAMAGE_HIT: StringName = &"damage_hit"`
- L22 `SHIELD_GAIN: StringName = &"shield_gain"`
- L23 `SHIELD_BREAK: StringName = &"shield_break"`
- L24 `UNIT_HEAL: StringName = &"unit_heal"`
- L25 `UNIT_DEATH: StringName = &"unit_death"`
- L26 `ULTIMATE_CAST: StringName = &"ultimate_cast"`
- L27 `TURN_START: StringName = &"turn_start"`
- L28 `WAVE_START: StringName = &"wave_start"`
- L29 `VICTORY: StringName = &"victory"`
- L30 `DEFEAT: StringName = &"defeat"`
- L31 `BATTLE_BGM: StringName = &"battle_bgm"`

Exports:
- L36 `cues: Dictionary = {}` — Moment id -> AudioCue. Authored in the editor; an id that is absent is silent.

Public API:
- L41-48 `cue_for(id: StringName) -> AudioCue` — The cue for a moment, or null when nothing playable is authored for it.

Uses: AudioCue
Used by: GDTest/AudioSystemTest.gd, Managers/AudioManager.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

