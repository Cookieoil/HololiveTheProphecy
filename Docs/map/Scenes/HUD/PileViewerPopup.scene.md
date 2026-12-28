<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/PileViewerPopup.tscn` — root `PileViewerPopup` (`Control`), 25 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/HUD/PileViewerPopup.gd`

## Node tree

- PileViewerPopup `Control` — script `Scenes/HUD/PileViewerPopup.gd`
  - Backdrop `ColorRect`
  - Center `CenterContainer`
    - Panel `PanelContainer`
      - Column `VBoxContainer`
        - Header `HBoxContainer`
          - TitleLabel `Label`
          - CloseButton `Button`
        - HintLabel `Label`
        - PileTabs `TabContainer`
          - DeckPage `VBoxContainer`
            - DeckSortBar `HBoxContainer`
            - DeckScroll `ScrollContainer`
              - Pad `MarginContainer`
                - Centre `HBoxContainer`
                  - DeckGrid `GridContainer`
            - DeckEmpty `Label`
          - DiscardPage `VBoxContainer`
            - DiscardSortBar `HBoxContainer`
            - DiscardScroll `ScrollContainer`
              - Pad `MarginContainer`
                - Centre `HBoxContainer`
                  - DiscardGrid `GridContainer`
            - DiscardEmpty `Label`
        - SummaryLabel `Label`
