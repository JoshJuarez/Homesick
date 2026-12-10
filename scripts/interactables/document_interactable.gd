extends InteractableItem
class_name DocumentInteractable
## A note, chart, card or drawing the player picks up and reads as a close-up
## (NoteViewer) instead of through the dialogue box.
## Optional "keepsakes" aren't needed to progress; the end screen counts them.

@export_group("Note")
@export var note_title: String = ""
@export_multiline var note_body: String = ""
@export var note_image: Texture2D
## The boy's short reaction, shown under the note.
@export var note_thought: String = ""
## Optional collectible: sets flag "keepsake_<item_id>" when first read.
@export var keepsake: bool = false


func interact() -> void:
	if not _requirements_met():
		locked_attempted.emit(self)
		if not locked_dialogue_id.is_empty():
			DialogueManager.start_dialogue(locked_dialogue_id)
		return
	_has_triggered = true
	interacted.emit(self)
	NoteViewer.open(note_title, note_body, note_image, note_thought)
	if not sets_flag_on_interact.is_empty():
		GameState.set_flag(sets_flag_on_interact, true)
	if keepsake:
		GameState.set_flag("keepsake_%s" % item_id, true)
	_mark_completed_if_applicable()
