import time

from godot_e2e import expect

from journey_driver import (
    ACTION_BUTTONS,
    COMMIT_BUTTON,
    FEEDBACK_BLOCKER,
    GUIDE_CASES,
    GUIDE_CONTINUE,
    MAIN,
    METHOD_ACTIVATE,
    METHOD_REVEAL,
    MUTE_TOOL,
    PAUSE,
    PAUSE_CANCEL,
    PAUSE_CONFIRM_RESTART,
    PAUSE_CONTINUE,
    PAUSE_MUTE,
    PAUSE_RESTART,
    PROLOGUE_CONTINUE,
    ROUTE_CONFIRM,
    START_BUTTON,
    assert_no_engine_errors,
    assert_note_matches,
    session,
    start_to_map,
    wait_note_reveal_settled,
    wait_phase,
)


def test_keyboard_pause_mute_and_restart_confirmation_share_lifecycle(game):
    start_to_map(game, keyboard=True)
    game.press_action("ui_cancel")
    expect(game.locator(path=PAUSE)).to_be_visible()
    assert session(game)["paused"] is True

    game.locator(path=PAUSE_MUTE).click()
    assert session(game)["muted"] is True
    game.locator(path=PAUSE_RESTART).click()
    assert session(game)["restart_confirmation_open"] is True
    game.press_action("ui_cancel")
    expect(game.locator(path=PAUSE_CANCEL)).to_satisfy(
        lambda node: not node.is_visible(),
        description="Escape closes restart confirmation first",
    )
    assert session(game)["paused"] is True

    game.wait_process_frames(2)
    expect(game.locator(path=PAUSE_RESTART)).to_satisfy(
        lambda node: node.call("has_focus"),
        description="cancel returns focus to the restart command",
    )
    for _ in range(3):
        game.press_action("ui_focus_next")
        game.wait_process_frames(1)
    expect(game.locator(path=PAUSE_CONTINUE)).to_satisfy(
        lambda node: node.call("has_focus"),
        description="Tab order reaches the continue command",
    )
    game.press_action("ui_accept")
    assert session(game)["paused"] is False

    game.locator(path=MUTE_TOOL).click()
    assert session(game)["muted"] is False
    game.press_action("ui_cancel")
    game.locator(path=PAUSE_RESTART).click()
    game.locator(path=PAUSE_CONFIRM_RESTART).click()
    wait_phase(game, "prologue_1")
    assert session(game)["method_ids"] == []


def test_pointer_targets_are_touch_sized_and_refresh_has_no_persistence(game):
    start_to_map(game)
    for path in [*ACTION_BUTTONS.values(), ROUTE_CONFIRM]:
        size = game.get_property(path, "size")
        assert size.x >= 44.0
        assert size.y >= 44.0

    game.reload_scene()
    game.wait_for_node(MAIN, timeout=5.0)
    refreshed = wait_phase(game, "title")["snapshot"]
    assert refreshed["guide_id"] == ""
    assert refreshed["method_ids"] == []
    assert refreshed["muted"] is False


def test_real_screen_touch_events_drive_complete_journey_to_note(game):
    started_at = time.monotonic()
    case = GUIDE_CASES["azen"]

    _touch_node(game, START_BUTTON)
    wait_phase(game, "prologue_1")
    _touch_node(game, PROLOGUE_CONTINUE)
    wait_phase(game, "prologue_2")
    _touch_node(game, PROLOGUE_CONTINUE)
    wait_phase(game, "map")

    _touch_node(game, case["choice"])
    assert game.get_property(ROUTE_CONFIRM, "disabled") is False
    _touch_node(game, ROUTE_CONFIRM)
    wait_phase(game, "guide_encounter")
    _touch_node(game, GUIDE_CONTINUE)
    wait_phase(game, "guide_reward")
    _touch_node(game, GUIDE_CONTINUE)
    wait_phase(game, "route_travel")
    wait_phase(game, "scar_gate_initial")

    _touch_node(game, ACTION_BUTTONS["cross_carefully"])
    assert game.get_property(COMMIT_BUTTON, "disabled") is False
    _touch_node(game, COMMIT_BUTTON)
    wait_phase(game, "method_lens")
    _touch_node(game, METHOD_ACTIVATE)
    assert game.get_property(METHOD_REVEAL, "disabled") is False
    _touch_node(game, METHOD_REVEAL)
    wait_phase(game, "scar_gate_final")

    _touch_node(game, ACTION_BUTTONS["defer_judgment"])
    assert game.get_property(COMMIT_BUTTON, "disabled") is False
    _touch_node(game, COMMIT_BUTTON)
    wait_phase(game, "route_outcome")
    _touch_node(game, FEEDBACK_BLOCKER)
    wait_phase(game, "travel_note")

    wait_note_reveal_settled(game)
    assert_note_matches(game, case, "cross_carefully", "defer_judgment")
    assert time.monotonic() - started_at < 600.0
    game.screenshot("e2e/screenshots/scene_M7_touch_journey.png")
    assert_no_engine_errors(game)


def _touch_node(game, path, index=0):
    expect(game.locator(path=path)).to_be_visible()
    position = game.get_property(path, "global_position")
    size = game.get_property(path, "size")
    x = position.x + size.x / 2.0
    y = position.y + size.y / 2.0
    assert 0.0 <= x <= 1280.0
    assert 0.0 <= y <= 720.0

    assert game.call(
        MAIN, "simulate_screen_touch", [x, y, True, index]
    ) is True
    game.wait_process_frames(1)
    assert game.call(
        MAIN, "simulate_screen_touch", [x, y, False, index]
    ) is True
    game.wait_process_frames(2)
