import pytest

from godot_e2e import expect

from journey_driver import (
    ACTION_BUTTONS,
    COMMIT_BUTTON,
    GUIDE_CASES,
    METHOD_ACTIVATE,
    REASON_LABEL,
    reach_scar_gate,
    session,
    wait_phase,
)


@pytest.mark.parametrize("guide_id", ["azen", "liqing"])
def test_each_single_method_independently_opens_scar_gate(game, guide_id):
    case = reach_scar_gate(game, guide_id)
    snap = session(game)
    assert snap["scene_id"] == "scar_gate"
    assert snap["method_ids"] == [case["method_id"]]
    assert snap["eligible_method_ids"] == [case["method_id"]]
    assert snap["reason_copy_keys"][case["method_id"]]

    game.locator(path=ACTION_BUTTONS["obey_stop"]).click()
    game.locator(path=COMMIT_BUTTON).click()
    wait_phase(game, "method_lens")
    expect(game.locator(path=METHOD_ACTIVATE)).to_be_visible()
    game.locator(path=METHOD_ACTIVATE).click()
    expect(game.locator(path=REASON_LABEL)).to_have_text(case["reason"])
