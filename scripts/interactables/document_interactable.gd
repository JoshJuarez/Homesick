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


func _ready() -> void:
	hide_after_complete = true
	super._ready()
	NoteViewer.closed.connect(_on_note_closed)


func is_note() -> bool:
	return true


## Optional keepsakes stay off the minimap until the player has seen them on
## screen: the map helps you get back to things, it doesn't find them for you.
func hidden_on_map() -> bool:
	return keepsake and not GameState.has_flag(_spotted_flag())


func _spotted_flag() -> String:
	return "spotted_%s" % item_id


var _spot_delay := 0.6   # the camera snaps into place on the first frames; don't count those


func _process(delta: float) -> void:
	super._process(delta)
	if _spot_delay > 0.0:
		_spot_delay -= delta
		return
	if keepsake and visible and not item_id.is_empty() and not GameState.has_flag(_spotted_flag()):
		var screen := get_viewport().get_visible_rect().grow(-40.0)
		if screen.has_point(get_global_transform_with_canvas().origin):
			GameState.set_flag(_spotted_flag(), true)


func _read_flag() -> String:
	return "read_%s" % item_id


func _refresh_visibility_from_state() -> void:
	if not item_id.is_empty() and GameState.has_flag(_read_flag()):
		_is_completed = true
	super._refresh_visibility_from_state()


func _on_note_closed() -> void:
	if _showing_own_dialogue:
		_showing_own_dialogue = false
		_refresh_visibility_from_state()


func interact() -> void:
	if not _requirements_met():
		_refuse(locked_dialogue_id)
		return
	_has_triggered = true
	interacted.emit(self)
	_showing_own_dialogue = true   # stay visible until the close-up is closed
	NoteViewer.open(note_title, note_body, note_image, note_thought)
	GameState.set_flag(_read_flag(), true)
	if not sets_flag_on_interact.is_empty():
		GameState.set_flag(sets_flag_on_interact, true)
	if keepsake:
		GameState.set_flag("keepsake_%s" % item_id, true)
	_is_completed = true
	completed.emit(self)
