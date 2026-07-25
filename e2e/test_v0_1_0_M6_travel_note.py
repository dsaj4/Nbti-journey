import pytest

from godot_e2e import expect

from journey_driver import (
    MAIN,
    NOTE_RESTART,
    NOTE_RETURN_TITLE,
    PAUSE_CONFIRM_RESTART,
    assert_note_matches,
    complete_to_note,
    session,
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
