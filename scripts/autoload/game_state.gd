extends Node
## Global progression state for Homesick.
## Tracks story flags, room unlocks, puzzle states, and collected Photo Pieces (1-5).

signal flag_changed(flag_name: String, value: Variant)
signal photo_piece_collected(piece_number: int, total_collected: int)
signal memory_scale_changed(memory_level: int, scale_factor: float)
signal room_unlocked(room_id: String)
signal ending_triggered()
signal state_reset()
signal journal_note_added(entry: Dictionary)

const TOTAL_PHOTO_PIECES := 5

## Story & puzzle flags dictionary
var flags: Dictionary = {}

## Collected photo pieces (keys 1..5 -> true)
var photo_pieces: Dictionary = {}

## Unlocked room IDs
var unlocked_rooms: Dictionary = {
	"prologue": true,
	"room_1_yard": true,
	"room_2_living": false,
	"room_3_kitchen": false,
	"room_4_grandparents": false,
	"room_5_bedroom": false,
}

## Journal: every note picked up ({title, body, thought, image, room}), in the order found.
var journal_notes: Array = []
## Journal: every dialogue line shown ({speaker, text, room, choice}), oldest first.
var dialogue_log: Array = []

## Kitchen drawer puzzle: the right order, and the drawers pulled so far.
const DRAWER_ORDER: Array[String] = ["bottom", "middle", "top"]
var drawer_sequence: Array[String] = []


func _ready() -> void:
	_ensure_input_actions()


func _ensure_input_actions() -> void:
	_register_key_action("interact", [KEY_E, KEY_F])
	_register_key_action("dialogue_advance", [KEY_E, KEY_SPACE, KEY_ENTER])
	_register_key_action("move_left", [KEY_A, KEY_LEFT])
	_register_key_action("move_right", [KEY_D, KEY_RIGHT])
	_register_key_action("move_up", [KEY_W, KEY_UP])
	_register_key_action("move_down", [KEY_S, KEY_DOWN])


func _register_key_action(action_name: String, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var existing_keys: Array[int] = []
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			existing_keys.append(ev.keycode)
	for k in keys:
		if not existing_keys.has(k):
			var key_event := InputEventKey.new()
			key_event.keycode = k
			InputMap.action_add_event(action_name, key_event)


func set_flag(flag_name: String, value: Variant = true) -> void:
	if flag_name.is_empty():
		return
	var previous = flags.get(flag_name, null)
	flags[flag_name] = value
	if previous != value:
		flag_changed.emit(flag_name, value)


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func has_all_flags(required_flags: Array[String]) -> bool:
	for f in required_flags:
		if not has_flag(f):
			return false
	return true


func collect_photo_piece(piece_number: int) -> void:
	if piece_number < 1 or piece_number > TOTAL_PHOTO_PIECES:
		return
	if photo_pieces.get(piece_number, false):
		return
	photo_pieces[piece_number] = true
	set_flag("photo_%d_collected" % piece_number, true)
	var total := get_photo_piece_count()
	photo_piece_collected.emit(piece_number, total)
	memory_scale_changed.emit(total, get_house_scale_multiplier())

	match piece_number:
		1:
			unlock_room("room_2_living")
		2:
			unlock_room("room_3_kitchen")
		3:
			unlock_room("room_4_grandparents")
		4:
			unlock_room("room_5_bedroom")
		5:
			set_flag("all_photos_collected", true)


func has_photo_piece(piece_number: int) -> bool:
	return bool(photo_pieces.get(piece_number, false))


func get_photo_piece_count() -> int:
	return photo_pieces.size()


func unlock_room(room_id: String) -> void:
	if unlocked_rooms.get(room_id, false):
		return
	unlocked_rooms[room_id] = true
	room_unlocked.emit(room_id)


func is_room_unlocked(room_id: String) -> bool:
	return bool(unlocked_rooms.get(room_id, false))


## The boy's mood, used by both his sprite and his dialogue portrait:
##   level   0 = neutral (no memories), 1 = sad (1-2), 2 = crying (3+ or the ending)
##   sadness / burn = strength of the mood shader (0..1)
func boy_mood() -> Dictionary:
	var memories := get_photo_piece_count()
	if has_flag("ending_reveal"):
		return {"level": 2, "sadness": 1.0, "burn": 1.0}
	var t := float(memories) / float(TOTAL_PHOTO_PIECES)
	var level := 2 if memories >= 3 else (1 if memories >= 1 else 0)
	return {"level": level, "sadness": t * 0.85, "burn": t * 0.75}


## Returns how oversized the house feels (2.2x at 0 memories -> 1.0x real adult size at 5 memories).
## Room scenes can subscribe to `memory_scale_changed` to shrink props/camera toward real scale!
func get_house_scale_multiplier() -> float:
	var level := get_photo_piece_count()
	return lerpf(2.2, 1.0, float(level) / float(TOTAL_PHOTO_PIECES))


## Kitchen Room 3 ordered drawer puzzle helper.
## Expected order: "bottom" -> "middle" -> "top".
## Returns: "step_ok", "completed", "already_done", or "wrong_order".
func try_open_drawer(drawer_id: String) -> String:
	if has_flag("drawers_stairs_built"):
		return "already_done"
	var next_index := drawer_sequence.size()
	if next_index < DRAWER_ORDER.size() and drawer_id == DRAWER_ORDER[next_index]:
		drawer_sequence.append(drawer_id)
		set_flag("drawer_%s_open" % drawer_id, true)
		if drawer_sequence.size() == DRAWER_ORDER.size():
			set_flag("drawers_stairs_built", true)
			return "completed"
		return "step_ok"
	# Wrong order: reset drawers so player can try again from bottom
	reset_drawers()
	return "wrong_order"


func reset_drawers() -> void:
	drawer_sequence.clear()
	for d in DRAWER_ORDER:
		set_flag("drawer_%s_open" % d, false)


## Name of the room the player is in, for journal entries ("Kitchen", "The Yard"...).
func current_room_name() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	var data: Dictionary = Objectives.ROOMS.get(scene.name, {})
	return str(data.get("name", ""))


## Called by NoteViewer whenever a note is read. A note read twice is only kept once.
func log_note(title: String, body: String, thought: String = "", image_path: String = "") -> void:
	for n in journal_notes:
		if n["title"] == title and n["body"] == body:
			return
	var entry := {"title": title, "body": body, "thought": thought, "image": image_path, "room": current_room_name()}
	journal_notes.append(entry)
	journal_note_added.emit(entry)


## Called by DialogueManager for every line shown and every choice picked.
func log_dialogue(speaker: String, text: String, is_choice: bool = false) -> void:
	if text.strip_edges().is_empty():
		return
	var room := current_room_name()
	if not dialogue_log.is_empty():
		var last: Dictionary = dialogue_log[-1]
		if last["speaker"] == speaker and last["text"] == text and last["room"] == room:
			return
	dialogue_log.append({"speaker": speaker, "text": text, "room": room, "choice": is_choice})


# --- Checkpoints ------------------------------------------------------------
# The game saves a snapshot every time a room loads, so quitting only ever costs
# the room you're in. The title screen offers "Continue" when a save exists.

const SAVE_PATH := "user://homesick_save.json"
const SAVE_VERSION := 1


func save_checkpoint(scene_path: String) -> void:
	var pieces: Array = []
	for k in photo_pieces.keys():
		pieces.append(int(k))
	var data := {
		"version": SAVE_VERSION,
		"scene": scene_path,
		"room": current_room_name(),
		"flags": flags,
		"photo_pieces": pieces,
		"unlocked_rooms": unlocked_rooms,
		"drawer_sequence": Array(drawer_sequence),
		"journal_notes": journal_notes,
		"dialogue_log": dialogue_log,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _read_checkpoint() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary) or int(data.get("version", 0)) != SAVE_VERSION:
		return {}
	if not ResourceLoader.exists(str(data.get("scene", ""))):
		return {}
	return data


func has_checkpoint() -> bool:
	return not _read_checkpoint().is_empty()


## Room name of the saved checkpoint, for the title screen's Continue button.
func checkpoint_room_name() -> String:
	return str(_read_checkpoint().get("room", ""))


## Restores the saved state and returns the scene to open ("" if there is no save).
func load_checkpoint() -> String:
	var data := _read_checkpoint()
	if data.is_empty():
		return ""
	reset_all()
	flags = data.get("flags", {})
	for k in data.get("photo_pieces", []):
		photo_pieces[int(k)] = true
	var rooms: Dictionary = data.get("unlocked_rooms", {})
	for k in rooms.keys():
		unlocked_rooms[k] = bool(rooms[k])
	for d in data.get("drawer_sequence", []):
		drawer_sequence.append(str(d))
	journal_notes = data.get("journal_notes", [])
	dialogue_log = data.get("dialogue_log", [])
	memory_scale_changed.emit(get_photo_piece_count(), get_house_scale_multiplier())
	return str(data["scene"])


func clear_checkpoint() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func trigger_ending() -> void:
	set_flag("ending_seen", true)
	ending_triggered.emit()


func reset_all() -> void:
	flags.clear()
	photo_pieces.clear()
	journal_notes.clear()
	dialogue_log.clear()
	drawer_sequence.clear()
	unlocked_rooms = {
		"prologue": true,
		"room_1_yard": true,
		"room_2_living": false,
		"room_3_kitchen": false,
		"room_4_grandparents": false,
		"room_5_bedroom": false,
	}
	state_reset.emit()
	memory_scale_changed.emit(0, get_house_scale_multiplier())
