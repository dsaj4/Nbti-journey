from godot_e2e import expect

from journey_driver import (
    ACTION_BUTTONS,
    MAIN,
    MUTE_TOOL,
    PAUSE,
    PAUSE_CANCEL,
    PAUSE_CONFIRM_RESTART,
    PAUSE_CONTINUE,
    PAUSE_MUTE,
    PAUSE_RESTART,
    ROUTE_CONFIRM,
    session,
    start_to_map,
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
