import time

from journey_driver import (
    GUIDE_CASES,
    assert_note_matches,
    begin_route_travel,
    commit_judgment,
    projection,
    receive_method,
    reveal_method,
    select_guide,
    session,
    start_to_map,
    wait_note_reveal_settled,
    wait_phase,
    FEEDBACK_BLOCKER,
)


def test_full_feedback_chain_finishes_well_inside_four_minutes(game):
    started_at = time.monotonic()
    start_to_map(game)
    assert projection(game)["audio"]["unlocked"] is True
    case = select_guide(game, "liqing")
    receive_method(game, case)
    begin_route_travel(game, case)
    route_start = session(game)["route_ink_progress"]
    game.wait_seconds(0.35)
    route_mid = session(game)["route_ink_progress"]
    assert route_mid > route_start
    assert route_mid < 1.0
    wait_phase(game, "scar_gate_initial")

    commit_judgment(game, "cross_carefully", "method_lens")
    reveal_method(game, GUIDE_CASES["liqing"])
    commit_judgment(game, "defer_judgment", "route_outcome")
    game.locator(path=FEEDBACK_BLOCKER).click()
    wait_phase(game, "travel_note")
    wait_note_reveal_settled(game)
    elapsed = time.monotonic() - started_at
    assert elapsed < 240.0
    assert_note_matches(
        game, case, "cross_carefully", "defer_judgment"
    )

    state = projection(game)
    assert state["timing"]["finished"] is True
    assert state["timing"]["within_budget"] is True
    counts = state["audio"]["session_cue_counts"]
    for cue_id in [
        "node_select",
        "route_ink",
        "method_reveal",
        "evidence_reveal",
        "decision_stamp",
        "note_reveal",
    ]:
        assert counts[cue_id] >= 1
