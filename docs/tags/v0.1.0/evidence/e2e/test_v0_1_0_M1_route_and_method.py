import pytest

from journey_driver import (
    GUIDE_CASES,
    begin_route_travel,
    receive_method,
    select_guide,
    session,
    start_to_map,
    wait_phase,
)


@pytest.mark.parametrize("guide_id", ["azen", "liqing"])
def test_each_informed_route_grants_exactly_one_method_and_converges(game, guide_id):
    start_to_map(game)
    case = select_guide(game, guide_id)
    receive_method(game, case)
    assert session(game)["method_ids"] == [case["method_id"]]
    begin_route_travel(game, case)
    reached = wait_phase(game, "scar_gate_initial")["snapshot"]
    assert reached["scene_id"] == "scar_gate"
    assert reached["method_ids"] == [GUIDE_CASES[guide_id]["method_id"]]
