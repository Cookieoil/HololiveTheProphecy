<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorPanel.tscn` — root `UnitInspectorPanel` (`Control`), 15 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/HUD/UnitInspectorPanel.gd`

## Node tree

- UnitInspectorPanel `Control` — script `Scenes/HUD/UnitInspectorPanel.gd`
  - Panel `PanelContainer`
    - Column `VBoxContainer`
      - Header `HBoxContainer`
        - PortraitFrame `PanelContainer`
          - Portrait `TextureRect`
        - Titles `VBoxContainer`
          - TitleRow `HBoxContainer`
            - UnitName `Label`
            - CloseButton `Button`
          - Vitals `VBoxContainer` — script `Scenes/HUD/UnitInspectorVitals.gd`
      - StatusMargin `MarginContainer`
        - StatusChips `HFlowContainer`
      - Skills `VBoxContainer`
  - TopAccent `Panel`
