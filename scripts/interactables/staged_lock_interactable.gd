extends InteractableItem
class_name StagedLockInteractable
## Interactable with two lock stages, e.g. the living room's high shelf:
## 1) `first_lock_flags` missing  -> plays `first_lock_dialogue_id` (can't reach it yet)
## 2) `required_flags` missing     -> plays `locked_dialogue_id` (reachable, but more to find)
## 3) otherwise                    -> normal interaction

@export var first_lock_flags: Array[String] = []
@export var first_lock_dialogue_id: String = ""


func interact() -> void:
	if not first_lock_flags.is_empty() and not GameState.has_all_flags(first_lock_flags):
		locked_attempted.emit(self)
		if not first_lock_dialogue_id.is_empty():
			DialogueManager.start_dialogue(first_lock_dialogue_id)
		return
	super.interact()
