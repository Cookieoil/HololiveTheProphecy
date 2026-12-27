<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PauseMenuOverlay.tscn` — root `PauseMenuOverlay` (`Control`), 18 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/HUD/PauseMenuOverlay.gd`

## Node tree

- PauseMenuOverlay `Control` — script `Scenes/HUD/PauseMenuOverlay.gd`
  - Shade `ColorRect`
  - PauseMenuStack `CenterContainer`
    - Panel `PanelContainer`
      - Column `VBoxContainer`
        - PausedTitle `Label`
        - ResumeButton `Button`
        - PauseSettingsButton `Button`
        - GiveUpButton `Button`
        - SaveAndQuitButton `Button`
  - PauseMenuConfirm `CenterContainer`
    - Panel `PanelContainer`
      - Column `VBoxContainer`
        - ConfirmTitle `Label`
        - ConfirmBody `Label`
        - Answers `VBoxContainer`
          - ConfirmNoButton `Button`
          - ConfirmYesButton `Button`
