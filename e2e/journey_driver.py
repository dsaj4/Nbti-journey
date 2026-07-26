import time

from godot_e2e import expect


MAIN = "/root/Main"
VIEWS = f"{MAIN}/SafeCanvas/Views"
OVERLAYS = f"{MAIN}/SafeCanvas/Overlays"

TITLE = f"{VIEWS}/TitleView"
START_BUTTON = f"{TITLE}/StartButton"
SLOGAN_LABEL = f"{TITLE}/TitleGroup/SloganLabel"

PROLOGUE = f"{VIEWS}/PrologueView"
PROLOGUE_BODY = f"{PROLOGUE}/NarrativeBody"
PROLOGUE_CONTINUE = f"{PROLOGUE}/ContinueButton"

MAP = f"{VIEWS}/JourneyMapView"
MAP_BAND = f"{MAP}/InformationBand"
AZEN_CHOICE = f"{MAP_BAND}/AzenChoiceButton"
LIQING_CHOICE = f"{MAP_BAND}/LiqingChoiceButton"
ROUTE_CONFIRM = f"{MAP_BAND}/ConfirmButton"
HELD_METHOD = f"{MAP_BAND}/HeldMethodSlot/TitleLabel"
TRAVEL_STATUS = f"{MAP_BAND}/TravelStatusLabel"
GATE_OPEN = f"{MAP}/MapRegion/ScarGateNode/OpenIcon"

GUIDE = f"{VIEWS}/GuideEncounterView"
GUIDE_IDENTITY = f"{GUIDE}/GuideIdentity"
GUIDE_COPY = f"{GUIDE}/EncounterCopy"
GUIDE_METHOD_TITLE = f"{GUIDE}/MethodCardControl/TitleLabel"
GUIDE_CONTINUE = f"{GUIDE}/ContinueButton"

JUDGMENT = f"{VIEWS}/JudgmentView"
JUDGMENT_INFO = f"{JUDGMENT}/InformationRegion"
STAGE_LABEL = f"{JUDGMENT_INFO}/StageLabel"
COMMON_FACT = f"{JUDGMENT_INFO}/FactBlock/CommonFact"
CONFLICT = f"{JUDGMENT_INFO}/FactBlock/Conflict"
INITIAL_ACTION_LABEL = (
    f"{JUDGMENT_INFO}/InitialEvidenceStrip/InitialActionLabel"
)
REASON_LABEL = f"{JUDGMENT_INFO}/MatchReasonBand/ReasonLabel"
OBSERVATION_LABEL = (
    f"{JUDGMENT_INFO}/ObservationQuestionBand/ObservationLabel"
)
QUESTION_LABEL = f"{JUDGMENT_INFO}/ObservationQuestionBand/QuestionLabel"
CHOICES = f"{JUDGMENT_INFO}/ChoiceCommitControl"
ACTION_BUTTONS = {
    "obey_stop": f"{CHOICES}/ChoiceGroup/ObeyStopButton",
    "cross_carefully": f"{CHOICES}/ChoiceGroup/CrossCarefullyButton",
    "defer_judgment": f"{CHOICES}/ChoiceGroup/DeferJudgmentButton",
}
COMMIT_BUTTON = f"{CHOICES}/CommitButton"
METHOD_CARD = f"{JUDGMENT}/MethodCardControl"
METHOD_TITLE = f"{METHOD_CARD}/TitleLabel"
METHOD_ACTIVATE = f"{METHOD_CARD}/ActivationButton"
METHOD_REVEAL = f"{METHOD_CARD}/RevealButton"
EVIDENCE_LAYER = f"{JUDGMENT}/EvidenceRevealLayer"
FEEDBACK = f"{JUDGMENT}/RouteFeedbackOverlay"
FEEDBACK_BLOCKER = f"{FEEDBACK}/InputBlocker"
FEEDBACK_SENTENCE = f"{FEEDBACK}/FeedbackSentence"

NOTE = f"{VIEWS}/TravelNoteView"
NOTE_FIELDS = {
    "location": f"{NOTE}/LeftEvidenceColumn/LocationValue",
    "guide": f"{NOTE}/LeftEvidenceColumn/GuideValue",
    "method": f"{NOTE}/LeftEvidenceColumn/MethodValue",
    "match_reason": f"{NOTE}/LeftEvidenceColumn/MatchReasonValue",
    "unchosen_guide": f"{NOTE}/LeftEvidenceColumn/UnchosenGuideValue",
    "initial_action": f"{NOTE}/RightJudgmentColumn/InitialActionValue",
    "observation": f"{NOTE}/RightJudgmentColumn/ObservationValue",
    "final_action": f"{NOTE}/RightJudgmentColumn/FinalActionValue",
    "decision_summary": f"{NOTE}/RightJudgmentColumn/DecisionSummaryValue",
    "safety_statement": f"{NOTE}/SafetyStatement",
}
NOTE_RESTART = f"{NOTE}/Commands/RestartButton"
NOTE_RETURN_TITLE = f"{NOTE}/Commands/ReturnTitleButton"

PAUSE_TOOL = f"{OVERLAYS}/PersistentTools/PauseButton"
MUTE_TOOL = f"{OVERLAYS}/PersistentTools/MuteButton"
PAUSE = f"{OVERLAYS}/PauseOverlay"
PAUSE_CONTINUE = f"{PAUSE}/PauseModal/NormalContent/ContinueButton"
PAUSE_RESTART = f"{PAUSE}/PauseModal/NormalContent/RestartButton"
PAUSE_RETURN_TITLE = f"{PAUSE}/PauseModal/NormalContent/ReturnTitleButton"
PAUSE_MUTE = f"{PAUSE}/PauseModal/MuteButton"
PAUSE_CANCEL = (
    f"{PAUSE}/PauseModal/ConfirmationContent/ConfirmationRegion/CancelButton"
)
PAUSE_CONFIRM_RESTART = (
    f"{PAUSE}/PauseModal/ConfirmationContent/ConfirmationRegion/"
    "ConfirmRestartButton"
)

ACTION_LABELS = {
    "obey_stop": "遵从止步",
    "cross_carefully": "谨慎越关",
    "defer_judgment": "暂不判断",
}

GUIDE_CASES = {
    "azen": {
        "choice": AZEN_CHOICE,
        "guide": "阿岑",
        "profession": "残图修补师",
        "route_id": "azen_route",
        "method_id": "wenxi",
        "method": "问隙",
        "unchosen_id": "liqing",
        "unchosen": "砾青",
        "reason": (
            "问隙可以处理缺刻关，因为它能检查这条残缺警示依赖的前提，"
            "以及警示是否仍适用于现在。"
        ),
        "observation": (
            "残文没有说明警示针对哪些旅人、什么季节以及持续多久；把它"
            "解释为“所有人始终不得通行”包含了尚未验证的扩展。"
        ),
        "question": "“这条警示若要适用于今天，哪些条件必须仍然成立？”",
    },
    "liqing": {
        "choice": LIQING_CHOICE,
        "guide": "砾青",
        "profession": "岩层拓印师",
        "route_id": "liqing_route",
        "method_id": "yanhen",
        "method": "验痕",
        "unchosen_id": "azen",
        "unchosen": "阿岑",
        "reason": (
            "验痕可以处理缺刻关，因为它能核对碑文、路簿与路面留下的痕迹，"
            "找出记录之间的一致与缺口。"
        ),
        "observation": (
            "碑文存在不同时期补刻；路簿只记录失踪结果，没有记录原因；"
            "近期路面仍有人通过，但没有留下安全结果。"
        ),
        "question": "“哪些现场痕迹真正支持或削弱了这条警示？”",
    },
}

COMMON_FACT_TEXT = (
    "石碑残留警示，中段文字缺失；旧路簿记有一次失踪，但记录年份与碑体"
    "补刻痕并不完全一致。"
)
CONFLICT_TEXT = "是否继续遵从一条来源与适用条件都不完整的旧警示。"
SAFETY_TEXT = "本结果只描述本次虚构旅途，不是诊断、评价或现实建议。"


def projection(game):
    return game.call(MAIN, "get_projection_snapshot")


def session(game):
    return projection(game)["snapshot"]


def visible_text(game, path):
    locator = game.locator(path=path)
    expect(locator).to_be_visible()
    return locator.get_property("text")


def wait_phase(game, phase, timeout=6.0):
    main = game.locator(path=MAIN)
    expect(main, timeout=timeout).to_satisfy(
        lambda node: node.call("get_projection_snapshot")["snapshot"][
            "phase_id"
        ]
        == phase,
        description=f"journey phase became {phase}",
    )
    return projection(game)


def wait_note_reveal_settled(game, timeout=6.0):
    def reveal_is_settled(node):
        state = node.call("get_content_layout_snapshot")["state"]
        motion = state["motion"]
        return (
            state["valid"]
            and not motion["active"]
            and motion["completion_emitted"]
        )

    note = game.locator(path=NOTE)
    expect(note, timeout=timeout).to_satisfy(
        reveal_is_settled,
        description="travel note reveal completed before settled evidence",
    )
    return note.call("get_content_layout_snapshot")


def assert_active_view(game, view_id):
    main = game.locator(path=MAIN)
    expect(main).to_satisfy(
        lambda node: (
            node.call("get_projection_snapshot")["state"]["active_view_id"]
            == view_id
            and node.call("get_projection_snapshot")["state"][
                "visible_view_count"
            ]
            == 1
        ),
        description=f"only the {view_id} view is projected",
    )


def start_to_map(game, keyboard=False):
    game.wait_process_frames(2)
    expect(game.locator(path=SLOGAN_LABEL)).to_have_text("寻幽探迹，思维奇旅")
    if keyboard:
        expect(game.locator(path=START_BUTTON)).to_satisfy(
            lambda node: node.call("has_focus"),
            description="title start command owns keyboard focus",
        )
        game.press_action("ui_accept")
    else:
        game.locator(path=START_BUTTON).click()
    wait_phase(game, "prologue_1")
    first_copy = visible_text(game, PROLOGUE_BODY)
    assert first_copy.strip()
    if keyboard:
        game.press_action("ui_accept")
    else:
        game.locator(path=PROLOGUE_CONTINUE).click()
    wait_phase(game, "prologue_2")
    second_copy = visible_text(game, PROLOGUE_BODY)
    assert second_copy.strip() and second_copy != first_copy
    if keyboard:
        game.press_action("ui_accept")
    else:
        game.locator(path=PROLOGUE_CONTINUE).click()
    wait_phase(game, "map")
    assert_active_view(game, "map")


def select_guide(game, guide_id):
    case = GUIDE_CASES[guide_id]
    assert game.get_property(ROUTE_CONFIRM, "disabled") is True
    game.locator(path=case["choice"]).click()
    expect(game.locator(path=ROUTE_CONFIRM)).to_have_property("disabled", False)
    game.locator(path=ROUTE_CONFIRM).click()
    wait_phase(game, "guide_encounter")
    snap = session(game)
    assert snap["guide_id"] == guide_id
    assert snap["route_id"] == case["route_id"]
    assert snap["method_ids"] == [case["method_id"]]
    assert snap["unchosen_guide_id"] == case["unchosen_id"]
    expect(game.locator(path=GUIDE_IDENTITY)).to_have_text(
        f"{case['guide']} · {case['profession']}"
    )
    return case


def receive_method(game, case):
    expect(game.locator(path=GUIDE_CONTINUE)).to_have_text("查看方法")
    game.locator(path=GUIDE_CONTINUE).click()
    wait_phase(game, "guide_reward")
    expect(game.locator(path=GUIDE_METHOD_TITLE)).to_have_text(case["method"])
    expect(game.locator(path=GUIDE_CONTINUE)).to_have_text("前往缺刻关")


def begin_route_travel(game, case):
    game.locator(path=GUIDE_CONTINUE).click()
    wait_phase(game, "route_travel")
    expect(game.locator(path=HELD_METHOD)).to_have_text(case["method"])
    expect(game.locator(path=TRAVEL_STATUS)).to_have_text("前往缺刻关")
    expect(game.locator(path=GATE_OPEN)).to_be_visible()


def reach_scar_gate(game, guide_id="azen"):
    start_to_map(game)
    case = select_guide(game, guide_id)
    receive_method(game, case)
    begin_route_travel(game, case)
    wait_phase(game, "scar_gate_initial")
    assert_active_view(game, "judgment")
    expect(game.locator(path=COMMON_FACT)).to_have_text(COMMON_FACT_TEXT)
    expect(game.locator(path=CONFLICT)).to_have_text(CONFLICT_TEXT)
    return case


def commit_judgment(game, action_id, expected_phase):
    game.locator(path=ACTION_BUTTONS[action_id]).click()
    expect(game.locator(path=COMMIT_BUTTON)).to_have_property("disabled", False)
    expect(game.locator(path=MAIN)).to_satisfy(
        lambda node: node.call("get_projection_snapshot")["snapshot"][
            "pending_action"
        ]
        == action_id,
        description=f"{action_id} is preselected before committing",
    )
    game.locator(path=COMMIT_BUTTON).click()
    return wait_phase(game, expected_phase)


def reveal_method(game, case):
    expect(game.locator(path=METHOD_TITLE)).to_have_text(case["method"])
    game.locator(path=METHOD_ACTIVATE).click()
    expect(game.locator(path=REASON_LABEL)).to_have_text(case["reason"])
    expect(game.locator(path=METHOD_REVEAL)).to_have_property("disabled", False)
    game.locator(path=METHOD_REVEAL).click()
    wait_phase(game, "scar_gate_final")
    expect(game.locator(path=OBSERVATION_LABEL)).to_have_text(case["observation"])
    expect(game.locator(path=QUESTION_LABEL)).to_have_text(case["question"])


def complete_to_note(
    game,
    guide_id="azen",
    initial_action="obey_stop",
    final_action="obey_stop",
):
    started_at = time.monotonic()
    case = reach_scar_gate(game, guide_id)
    commit_judgment(game, initial_action, "method_lens")
    reveal_method(game, case)
    commit_judgment(game, final_action, "route_outcome")
    expected_sentence = decision_sentence(initial_action, final_action)
    expect(game.locator(path=FEEDBACK_SENTENCE)).to_have_text(expected_sentence)
    game.locator(path=FEEDBACK_BLOCKER).click()
    wait_phase(game, "travel_note")
    assert_active_view(game, "travel_note")
    return case, time.monotonic() - started_at


def decision_sentence(initial_action, final_action):
    initial_label = ACTION_LABELS[initial_action]
    final_label = ACTION_LABELS[final_action]
    if initial_action == final_action:
        return f"看过这一视角后，你仍选择“{final_label}”。"
    return f"看过这一视角后，你从“{initial_label}”调整为“{final_label}”。"


def assert_note_matches(game, case, initial_action, final_action):
    expected = {
        "location": "缺刻关",
        "guide": case["guide"],
        "method": case["method"],
        "match_reason": case["reason"],
        "unchosen_guide": case["unchosen"],
        "initial_action": ACTION_LABELS[initial_action],
        "observation": case["observation"],
        "final_action": ACTION_LABELS[final_action],
        "decision_summary": decision_sentence(initial_action, final_action),
        "safety_statement": SAFETY_TEXT,
    }
    for field, text in expected.items():
        expect(game.locator(path=NOTE_FIELDS[field])).to_have_text(text)
    fields = session(game)["travel_note_fields"]
    assert fields["guide_id"] == (
        "azen" if case["method_id"] == "wenxi" else "liqing"
    )
    assert fields["method_id"] == case["method_id"]
    assert fields["initial_action_id"] == initial_action
    assert fields["final_action_id"] == final_action


def assert_no_engine_errors(game):
    errors = [entry for entry in game.collected_logs if entry.level == "error"]
    assert not errors, f"Godot emitted runtime errors: {errors}"
