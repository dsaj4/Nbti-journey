import pytest

from godot_e2e import Rect2, Vector2, Vector2i, expect

from journey_driver import (
    MAIN,
    NOTE_RESTART,
    NOTE_RETURN_TITLE,
    PAUSE_CONFIRM_RESTART,
    assert_no_engine_errors,
    assert_note_matches,
    complete_to_note,
    session,
    wait_note_reveal_settled,
    wait_phase,
)


@pytest.mark.parametrize(
    ("guide_id", "initial_action", "final_action", "command"),
    [
        ("azen", "defer_judgment", "defer_judgment", "restart"),
        ("liqing", "obey_stop", "cross_carefully", "title"),
    ],
)
def test_note_is_deterministic_single_screen_and_commands_reset_state(
    game, guide_id, initial_action, final_action, command
):
    case, _ = complete_to_note(game, guide_id, initial_action, final_action)
    assert_note_matches(game, case, initial_action, final_action)
    assert game.locator(type="ScrollContainer").count() == 0

    if command == "restart":
        game.locator(path=NOTE_RESTART).click()
        expect(game.locator(path=MAIN)).to_satisfy(
            lambda node: node.call("get_projection_snapshot")["snapshot"][
                "restart_confirmation_open"
            ],
            description="restart command opens confirmation",
        )
        game.locator(path=PAUSE_CONFIRM_RESTART).click()
        wait_phase(game, "prologue_1")
    else:
        game.locator(path=NOTE_RETURN_TITLE).click()
        wait_phase(game, "title")

    reset = session(game)
    assert reset["guide_id"] == ""
    assert reset["route_id"] == ""
    assert reset["method_ids"] == []
    assert reset["initial_action"] == ""
    assert reset["final_action"] == ""
    assert reset["travel_note_fields"] == {}


def test_1024x768_host_geometry_and_internal_capture_are_truthful(game):
    case, _ = complete_to_note(
        game,
        guide_id="azen",
        initial_action="obey_stop",
        final_action="cross_carefully",
    )
    wait_note_reveal_settled(game)

    game.set_property("/root", "size", Vector2i(1024, 768))
    try:
        game.wait_process_frames(3)
        assert game.get_property("/root", "size") == Vector2i(1024, 768)
        content_rect = game.call(
            MAIN,
            "content_rect_for_viewport",
            [Vector2(1024.0, 768.0)],
        )
        assert content_rect == Rect2(0.0, 96.0, 1024.0, 576.0)
        assert_note_matches(game, case, "obey_stop", "cross_carefully")
        assert game.locator(type="ScrollContainer").count() == 0
        game.locator(path=NOTE_RESTART).wait_visible()
        game.locator(path=NOTE_RETURN_TITLE).wait_visible()
        game.screenshot(
            "e2e/screenshots/scene_TravelNoteView_1024x576_content.png"
        )
        assert_no_engine_errors(game)
    finally:
        game.set_property("/root", "size", Vector2i(1280, 720))
        game.wait_process_frames(2)
