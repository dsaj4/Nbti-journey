import os
from pathlib import Path

from godot_e2e import GodotE2E, Vector2i, expect

from conftest import GODOT_PATH, GODOT_PROJECT
from journey_driver import (
    ACTION_BUTTONS,
    COMMIT_BUTTON,
    FEEDBACK_BLOCKER,
    GUIDE_CASES,
    GUIDE_CONTINUE,
    MAIN,
    METHOD_ACTIVATE,
    METHOD_REVEAL,
    MUTE_TOOL,
    PAUSE,
    PAUSE_CANCEL,
    PAUSE_CONTINUE,
    PAUSE_MUTE,
    PAUSE_RESTART,
    PAUSE_TOOL,
    PROLOGUE_CONTINUE,
    ROUTE_CONFIRM,
    START_BUTTON,
    wait_phase,
)


SCREENSHOTS = Path(__file__).resolve().parent / "screenshots"


def capture(game, name):
    path = SCREENSHOTS / name
    path.parent.mkdir(parents=True, exist_ok=True)
    saved = game.screenshot(str(path))
    print(saved)


def capture_sequence(game, directory, count):
    for index in range(count):
        capture(game, f"{directory}/frame_{index:03d}.png")
        if index < count - 1:
            game.wait_seconds(0.5)


def capture_route_sequence(game, directory):
    world = f"{MAIN}/GameWorld"
    game.set_property(world, "process_mode", 4)
    capture(game, f"{directory}/frame_000.png")
    game.call(MAIN, "simulate_route_frame", [0.5])
    capture(game, f"{directory}/frame_001.png")
    game.call(MAIN, "simulate_route_frame", [10.0])
    capture(game, f"{directory}/frame_002.png")
    game.set_property(world, "process_mode", 0)


def main():
    SCREENSHOTS.mkdir(parents=True, exist_ok=True)
    with GodotE2E.launch(
        GODOT_PROJECT,
        godot_path=GODOT_PATH,
        timeout=15.0,
    ) as game:
        game.wait_for_node(MAIN, timeout=10.0)
        game.wait_seconds(0.5)
        capture(game, "scene_Main.png")
        capture(game, "scene_GameWorld.png")
        capture(game, "scene_TitleView.png")

        game.locator(path=START_BUTTON).click()
        wait_phase(game, "prologue_1")
        game.wait_seconds(0.5)
        capture(game, "scene_PrologueView.png")
        game.locator(path=PROLOGUE_CONTINUE).click()
        wait_phase(game, "prologue_2")
        game.wait_seconds(0.5)
        capture(game, "scene_PrologueView_beat_2.png")
        game.locator(path=PROLOGUE_CONTINUE).click()
        wait_phase(game, "map")
        game.wait_seconds(0.5)
        capture(game, "scene_JourneyMapView.png")
        capture_sequence(game, "scene_JourneyMapView", 3)

        game.locator(path=GUIDE_CASES["azen"]["choice"]).click()
        expect(game.locator(path=ROUTE_CONFIRM)).to_have_property(
            "disabled", False
        )
        game.locator(path=ROUTE_CONFIRM).click()
        wait_phase(game, "guide_encounter")
        game.wait_seconds(0.5)
        capture(game, "scene_GuideEncounterView.png")
        game.locator(path=GUIDE_CONTINUE).click()
        wait_phase(game, "guide_reward")
        game.wait_seconds(0.5)
        capture(game, "scene_GuideEncounterView_method.png")
        game.locator(path=GUIDE_CONTINUE).click()
        wait_phase(game, "route_travel")
        capture_route_sequence(game, "scene_JourneyMapView_route")
        wait_phase(game, "scar_gate_initial")

        game.wait_seconds(0.5)
        capture(game, "scene_JudgmentView.png")
        capture_sequence(game, "scene_JudgmentView_atmosphere", 4)
        game.locator(path=PAUSE_TOOL).click()
        expect(game.locator(path=PAUSE)).to_be_visible()
        game.wait_seconds(0.5)
        capture(game, "scene_PauseOverlay.png")
        game.locator(path=PAUSE_MUTE).click()
        capture(game, "scene_PauseOverlay_muted.png")
        game.locator(path=PAUSE_RESTART).click()
        expect(game.locator(path=PAUSE_CANCEL)).to_be_visible()
        capture(game, "scene_PauseOverlay_restart_confirmation.png")
        game.locator(path=PAUSE_CANCEL).click()
        game.locator(path=PAUSE_MUTE).click()
        game.locator(path=PAUSE_CONTINUE).click()

        game.locator(path=ACTION_BUTTONS["obey_stop"]).click()
        game.locator(path=COMMIT_BUTTON).click()
        wait_phase(game, "method_lens")
        game.locator(path=METHOD_ACTIVATE).click()
        game.wait_seconds(0.5)
        capture(game, "scene_JudgmentView_method_reason.png")

        game.set_property(f"{MAIN}/GameWorld", "process_mode", 4)
        game.locator(path=METHOD_REVEAL).click()
        capture_sequence(game, "scene_JudgmentView_evidence", 2)
        game.set_property(f"{MAIN}/GameWorld", "process_mode", 0)
        wait_phase(game, "scar_gate_final")
        game.wait_seconds(0.5)
        capture(game, "scene_JudgmentView_final.png")

        game.locator(path=ACTION_BUTTONS["cross_carefully"]).click()
        game.locator(path=COMMIT_BUTTON).click()
        wait_phase(game, "route_outcome")
        capture_sequence(game, "scene_JudgmentView_feedback", 3)
        game.locator(path=FEEDBACK_BLOCKER).click()
        wait_phase(game, "travel_note")
        capture_sequence(game, "scene_TravelNoteView", 3)
        game.wait_seconds(0.5)
        capture(game, "scene_TravelNoteView.png")

        game.set_property("/root", "size", Vector2i(1024, 768))
        game.wait_seconds(0.5)
        capture(game, "scene_TravelNoteView_1024x768.png")

        assert game.get_property(MUTE_TOOL, "visible") is True

        game.set_property("/root", "size", Vector2i(1280, 720))
        game.reload_scene()
        game.wait_for_node(MAIN, timeout=5.0)
        game.locator(path=START_BUTTON).click()
        wait_phase(game, "prologue_1")
        game.locator(path=PROLOGUE_CONTINUE).click()
        wait_phase(game, "prologue_2")
        game.locator(path=PROLOGUE_CONTINUE).click()
        wait_phase(game, "map")
        game.locator(path=GUIDE_CASES["liqing"]["choice"]).click()
        game.locator(path=ROUTE_CONFIRM).click()
        wait_phase(game, "guide_encounter")
        game.wait_seconds(0.5)
        capture(game, "scene_GuideEncounterView_liqing.png")
        game.locator(path=GUIDE_CONTINUE).click()
        wait_phase(game, "guide_reward")
        game.wait_seconds(0.5)
        capture(game, "scene_GuideEncounterView_liqing_method.png")
        game.locator(path=GUIDE_CONTINUE).click()
        wait_phase(game, "route_travel")
        capture_route_sequence(game, "scene_JourneyMapView_liqing_route")
        wait_phase(game, "scar_gate_initial")

        game.locator(path=ACTION_BUTTONS["defer_judgment"]).click()
        game.locator(path=COMMIT_BUTTON).click()
        wait_phase(game, "method_lens")
        game.locator(path=METHOD_ACTIVATE).click()
        game.wait_seconds(0.5)
        capture(game, "scene_JudgmentView_yanhen_reason.png")
        game.set_property(f"{MAIN}/GameWorld", "process_mode", 4)
        game.locator(path=METHOD_REVEAL).click()
        capture_sequence(game, "scene_JudgmentView_yanhen_evidence", 2)
        game.set_property(f"{MAIN}/GameWorld", "process_mode", 0)
        wait_phase(game, "scar_gate_final")
        game.wait_seconds(0.5)
        capture(game, "scene_JudgmentView_yanhen_final.png")


if __name__ == "__main__":
    main()
