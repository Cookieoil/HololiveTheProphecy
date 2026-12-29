<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiLayoutResolutionTest.gd` — `class_name UiLayoutResolutionTest` extends `GdUnitTestSuite`

`219` lines · [back to the map](../../CODEBASE_MAP.md)

> Layout invariants that must hold at more than one viewport size: a button clipped off the screen, two buttons drawn on top of each other, or a label wider than…

Constants:
- L9 `SCENE_PATH: String`
- L10 `SEED: int = 424242`
- L11 `MAX_WAIT_FRAMES: int = 900`
- L12 `SETTLE_FRAMES: int = 24`
- L13 `TIME_SCALE: float = 8.0`
- L15 `CONSENT_PATH: String = "user://_layouttest_consent.json"` — Throwaway paths so booting the battle never reads or writes the machine's real answers.
- L16 `AUDIO_PATH: String = "user://_layouttest_audio.json"`
- L17 `HOTKEY_PATH: String = "user://_layouttest_hotkeys.json"`
- L18 `DISPLAY_DIR: String = "user://_layouttest_display"`
- L19 `GENERAL_DIR: String = "user://_layouttest_general"`
- L20 `BASE_VIEWPORT: Vector2i = Vector2i(1280, 720)`
- L21 `VIEWPORTS: Array[Vector2i]`

Public API:
- L24-28 `after_test() -> void`
- L48-51 `test_buttons_inside_the_screen_are_clean() -> void`
- L54-58 `test_a_button_past_the_screen_edge_is_named() -> void`
- L61-65 `test_a_hidden_button_is_never_reported() -> void`
- L68-75 `test_a_button_scrolled_inside_a_clipping_frame_is_not_a_finding() -> void`
- L78-85 `test_a_button_clipping_its_own_content_still_cannot_leave_the_screen() -> void`
- L88-95 `test_two_buttons_on_top_of_each_other_are_named_once() -> void`
- L98-103 `test_adjacent_buttons_touching_edges_do_not_overlap() -> void`
- L106-118 `test_a_label_wider_than_its_panel_is_named() -> void`
- L121-134 `test_a_label_inside_a_layout_box_is_measured_against_its_panel() -> void`
- L137-152 `test_a_wrapped_or_clipped_label_is_not_a_finding() -> void`
- L205-217 `test_the_battle_scene_keeps_its_hud_on_screen_at_each_viewport() -> void`

Private:
- L31-38 `_screen`
- L41-45 `_button`
- L155-170 `_mount`
- L173-180 `_wait_for_board`
- L183-192 `_audit_at`
- L195-202 `_visible_buttons`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, UiLayoutAudit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

