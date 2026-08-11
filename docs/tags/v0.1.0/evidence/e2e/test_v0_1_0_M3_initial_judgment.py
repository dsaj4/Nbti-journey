from godot_e2e import expect

from journey_driver import (
    ACTION_BUTTONS,
    COMMIT_BUTTON,
    INITIAL_ACTION_LABEL,
    MAIN,
    reach_scar_gate,
    session,
)


def test_initial_judgment_requires_explicit_selection_and_is_frozen(game):
    reach_scar_gate(game, "azen")
    assert game.get_property(COMMIT_BUTTON, "disabled") is True
    before = session(game)
    assert before["pending_action"] == ""
    assert before["initial_action"] == ""

    game.locator(path=ACTION_BUTTONS["cross_carefully"]).click()
    expect(game.locator(path=COMMIT_BUTTON)).to_have_property("disabled", False)
    selected = session(game)
    assert selected["pending_action"] == "cross_carefully"
    assert selected["initial_action"] == ""

    game.locator(path=COMMIT_BUTTON).click()
    expect(game.locator(path=MAIN)).to_satisfy(
        lambda node: node.call("get_projection_snapshot")["snapshot"][
            "initial_action"
        ]
        == "cross_carefully",
        description="confirmed initial judgment is recorded",
    )
    expect(game.locator(path=INITIAL_ACTION_LABEL)).to_have_text(
        "初次选择：谨慎越关"
    )
    assert session(game)["initial_action"] == "cross_carefully"
