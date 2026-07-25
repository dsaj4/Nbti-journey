import pytest

from godot_e2e import expect

from journey_driver import (
    COMMON_FACT,
    GUIDE_CASES,
    INITIAL_ACTION_LABEL,
    METHOD_ACTIVATE,
    METHOD_REVEAL,
    OBSERVATION_LABEL,
    QUESTION_LABEL,
    REASON_LABEL,
    commit_judgment,
    reach_scar_gate,
    session,
    wait_phase,
)


@pytest.mark.parametrize("guide_id", ["azen", "liqing"])
def test_shared_lens_template_reveals_route_specific_reason_and_evidence(game, guide_id):
    case = reach_scar_gate(game, guide_id)
    commit_judgment(game, "defer_judgment", "method_lens")
    expect(game.locator(path=METHOD_ACTIVATE)).to_be_visible()
    game.locator(path=METHOD_ACTIVATE).click()
    expect(game.locator(path=REASON_LABEL)).to_have_text(case["reason"])
    expect(game.locator(path=METHOD_REVEAL)).to_have_property("disabled", False)
    game.locator(path=METHOD_REVEAL).click()
    wait_phase(game, "scar_gate_final")

    expect(game.locator(path=OBSERVATION_LABEL)).to_have_text(case["observation"])
    expect(game.locator(path=QUESTION_LABEL)).to_have_text(case["question"])
    expect(game.locator(path=COMMON_FACT)).to_be_visible()
    expect(game.locator(path=INITIAL_ACTION_LABEL)).to_have_text(
        "初次选择：暂不判断"
    )
    snap = session(game)
    assert snap["used_method_id"] == GUIDE_CASES[guide_id]["method_id"]
    assert snap["lens_revealed"] is True
