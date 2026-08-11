import pytest

from journey_driver import complete_to_note, decision_sentence, session


@pytest.mark.parametrize(
    ("initial_action", "final_action"),
    [
        ("obey_stop", "obey_stop"),
        ("obey_stop", "cross_carefully"),
    ],
)
def test_keep_and_change_paths_both_reach_note_without_scoring(
    game, initial_action, final_action
):
    complete_to_note(game, "azen", initial_action, final_action)
    snap = session(game)
    assert snap["phase_id"] == "travel_note"
    assert snap["initial_action"] == initial_action
    assert snap["final_action"] == final_action
    assert snap["route_outcome_action"] == final_action
    assert snap["route_mark_key"] == f"route_mark.{final_action}"
    assert snap["travel_note_fields"]["decision_summary"] == decision_sentence(
        initial_action, final_action
    )
