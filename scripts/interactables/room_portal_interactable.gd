extends InteractableItem
class_name RoomPortalInteractable
## Door / Staircase interactable that checks room unlock state and progression flags.

@export var required_room_unlocked: String = ""


func _requirements_met() -> bool:
	if not required_room_unlocked.is_empty() and not GameState.is_room_unlocked(required_room_unlocked):
		return false
	return super._requirements_met()
