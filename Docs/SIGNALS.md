<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd from the first-party sources. -->
# Global signals — Managers/EventBus.gd

[back to the codebase map](CODEBASE_MAP.md)
## Every EventBus signal

| signal | args | emitted by | listened by |
| --- | --- | --- | --- |
| `turn_started` | turn_number: int | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/HUD/BattleOverlayController.gd |
| `wave_started` | wave_index: int | Managers/GameManager.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/BattleOverlayController.gd |
| `game_over` | victory: bool | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/BattleOverlayController.gd |
| `card_played` | card: Card, ally: Unit | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/Cards/HandBar.gd |
| `card_drawn` | card: Card | Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/Cards/HandBar.gd |
| `card_discarded` | card: Card | Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd, Scenes/Cards/HandBar.gd |
| `card_value_changed` | card: Card, old_value: int, new_value: int | GDTest/CardUITest.gd, Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | GDTest/DebugMenuTest.gd, Managers/TelemetryManager.gd, Scenes/Cards/CardUI.gd |
| `damage_dealt` | source: Unit, target: Unit, amount: int, hp_lost: int | Core/Hooks/ItemModifier.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `shield_gained` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `shield_reduced` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `unit_healed` | target: Unit, amount: int | Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `unit_died` | target: Unit | Core/Hooks/ItemModifier.gd, Managers/DebugCommandRunner.gd, Managers/GameManager.gd, Skills/EffectBlock.gd | Managers/AudioManager.gd, Managers/TelemetryManager.gd |
| `ultimate_cast` | caster: Unit, skill_name: String | Managers/GameManager.gd | Managers/AudioManager.gd, Scenes/HUD/BattleOverlayController.gd |

