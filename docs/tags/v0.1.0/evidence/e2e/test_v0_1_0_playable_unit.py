from journey_driver import (
    assert_no_engine_errors,
    assert_note_matches,
    complete_to_note,
    projection,
)


def test_complete_first_journey_reaches_a_truthful_travel_note(game):
    case, elapsed = complete_to_note(
        game,
        guide_id="azen",
        initial_action="obey_stop",
        final_action="cross_carefully",
    )
    assert elapsed < 240.0
    assert_note_matches(game, case, "obey_stop", "cross_carefully")
    state = projection(game)
    assert state["state"]["visible_views"] == ["travel_note"]
    assert state["snapshot"]["scene_completed"] is True
    assert_no_engine_errors(game)
