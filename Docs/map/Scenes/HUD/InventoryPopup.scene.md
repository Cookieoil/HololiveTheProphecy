<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryPopup.tscn` — root `InventoryPopup` (`Control`), 34 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/HUD/InventoryPopup.gd`

## Node tree

- InventoryPopup `Control` — script `Scenes/HUD/InventoryPopup.gd`
  - Backdrop `ColorRect`
  - Center `CenterContainer`
    - Panel `PanelContainer`
      - Margin `MarginContainer`
        - Column `VBoxContainer`
          - Header `HBoxContainer`
            - Titles `VBoxContainer`
              - TitleRow `HBoxContainer`
                - Title `Label`
                - Cells `Label`
              - Hint `Label`
            - CloseButton `Button`
          - Body `Control`
            - MainColumn `VBoxContainer`
              - TopRow `HBoxContainer`
                - BagColumn `VBoxContainer`
                  - GridBand `PanelContainer`
                    - GridBandRow `HBoxContainer`
                      - GridBandLabel `Label`
                      - GridBandSpacer `Control`
                      - RotateButton `Button`
                  - GridWell `PanelContainer`
                    - GridCentre `CenterContainer`
                      - Grid `Control` — script `Scenes/HUD/InventoryGridCanvas.gd`
                - DetailColumn `VBoxContainer`
                  - DetailBand `PanelContainer`
                    - DetailBandRow `HBoxContainer`
                      - DetailBandLabel `Label`
                  - Inspector `PanelContainer` — script `Scenes/HUD/InventoryInspector.gd`
                  - StashWell `PanelContainer` — script `Scenes/HUD/InventoryStashView.gd`
            - Scrim `ColorRect`
            - Sidebar `Control` — script `Scenes/HUD/InventorySidebar.gd`
  - HeldPreview `Control` — script `Scenes/HUD/InventoryHeldPreview.gd`
