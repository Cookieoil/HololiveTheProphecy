<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitUI.tscn` — root `UnitUI` (`PanelContainer`), 20 nodes

[back to the map](../../../CODEBASE_MAP.md)

Root script: `Scenes/BattleUnit/UnitUI.gd`

## Node tree

- UnitUI `PanelContainer` — script `Scenes/BattleUnit/UnitUI.gd`
  - VBox `VBoxContainer`
    - StatusSection `VBoxContainer`
      - StatusIconsGrid `GridContainer`
      - SkillPreview `VBoxContainer`
        - Skill1Row `HBoxContainer`
          - Skill1Icons `HBoxContainer`
        - Skill2Row `HBoxContainer`
          - Skill2Icons `HBoxContainer`
    - IntentLabel `Label`
    - HealthShieldContainer `Control`
      - HpReadout `HBoxContainer`
        - HpLabel `Label`
        - ShieldLabel `Label`
      - BarCanvas `Control`
    - OvalBody `PanelContainer`
      - BodyVBox `VBoxContainer`
        - CharacterSprite `Control` — script `Scenes/BattleUnit/SpinePortrait.gd`
        - NameLabel `Label`
  - HoverGlow `Panel`
