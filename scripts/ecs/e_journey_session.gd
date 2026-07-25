@tool
class_name JourneySession
extends Entity


func define_components() -> Array:
	return [
		C_JourneyPhase.new(),
		C_JourneyIntentQueue.new(),
		C_RouteChoice.new(),
		C_MethodInventory.new(),
		C_SceneProgress.new(),
		C_PauseState.new(),
		C_AudioState.new(),
		C_JudgmentRecord.new(),
		C_EligibilityState.new(),
		C_LensPresentationState.new(),
		C_RouteInkProgress.new(),
		C_RouteOutcome.new(),
		C_TravelNoteSnapshot.new(),
	]
