<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleScene.tscn` — root `Main` (`Node`), 55 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/BattleScene/BattleScene.gd`

## Node tree

- Main `Node` — script `Scenes/BattleScene/BattleScene.gd`
  - Background `CanvasLayer`
    - ColorRect `ColorRect`
  - EntityOverlay `CanvasLayer`
    - EnemiesRow `HBoxContainer`
    - AlliesRow `HBoxContainer`
  - HUD `CanvasLayer`
    - TopBar `PanelContainer`
      - Margin `MarginContainer`
        - HBox `HBoxContainer`
          - LeftGroup `HBoxContainer`
            - WaveStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - WaveValue `Label`
            - DiceStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - DiceValue `Label`
          - CenterGroup `HBoxContainer`
            - ActionsStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - ActionsValue `Label`
            - MergesStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - MergesValue `Label`
            - DeckStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - DeckValue `Label`
            - DiscardStat `HBoxContainer` — script `Scenes/HUD/HudTooltip.gd`
              - Icon `TextureRect`
              - DiscardValue `Label`
          - RightGroup `HBoxContainer`
            - SettingsButton `Button` — script `Scenes/HUD/HudTooltip.gd`
    - MessageLog `RichTextLabel`
    - HandBar `PanelContainer` — script `Scenes/Cards/HandBar.gd`
      - MarginContainer `MarginContainer`
        - VBox `VBoxContainer`
          - CardsBracketHeader `HBoxContainer`
            - LeftLine `ColorRect`
            - CardsTitle `Label`
            - RightLine `ColorRect`
          - CardsRow `HBoxContainer`
    - EndTurnAnchor `VBoxContainer`
      - EndTurnButton `Button` — script `Scenes/HUD/EndTurnButton.gd`
      - ConvertButton `Button` — script `Scenes/HUD/ConvertButton.gd`
  - DebugLayer `CanvasLayer`
    - DebugButton `Button` — script `Scenes/HUD/HudTooltip.gd`
  - HudTooltipLayer `CanvasLayer`
    - HudTooltipOverlay `Control` — script `Scenes/HUD/HudTooltipOverlay.gd`
  - BattleOverlay instance of `Scenes/HUD/BattleOverlayController.tscn`
  - SettingsLayer `CanvasLayer`
    - SettingsPopup `PanelContainer` — script `Scenes/HUD/SettingsPopup.gd`
  - ResultLayer `CanvasLayer`
    - ResultBackBuffer `BackBufferCopy`
    - BattleResultOverlay `Control` — script `Scenes/HUD/BattleResultOverlay.gd`
  - WorldEnvironment `WorldEnvironment`
