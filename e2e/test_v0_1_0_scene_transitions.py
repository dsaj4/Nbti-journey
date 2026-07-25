from journey_driver import (
    FEEDBACK_BLOCKER,
    GUIDE_CASES,
    assert_active_view,
    begin_route_travel,
    commit_judgment,
    receive_method,
    reveal_method,
    select_guide,
    start_to_map,
    wait_phase,
)


def test_all_authored_view_transitions_follow_normal_play(game):
    assert_active_view(game, "title")
    start_to_map(game)
    assert_active_view(game, "map")
    case = select_guide(game, "azen")
    assert_active_view(game, "guide")
    receive_method(game, case)
    assert_active_view(game, "guide")
    begin_route_travel(game, case)
    assert_active_view(game, "map")
    wait_phase(game, "scar_gate_initial")
    assert_active_view(game, "judgment")
    commit_judgment(game, "obey_stop", "method_lens")
    assert_active_view(game, "judgment")
    reveal_method(game, GUIDE_CASES["azen"])
    commit_judgment(game, "obey_stop", "route_outcome")
    game.locator(path=FEEDBACK_BLOCKER).click()
    wait_phase(game, "travel_note")
    assert_active_view(game, "travel_note")
