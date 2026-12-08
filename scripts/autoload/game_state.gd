extends Node
## Global progression state for Homesick.
## Tracks story flags, room unlocks, puzzle states, and collected Photo Pieces (1-5).

signal flag_changed(flag_name: String, value: Variant)
signal photo_piece_collected(piece_number: int, total_collected: int)
signal memory_scale_changed(memory_level: int, scale_factor: float)
signal room_unlocked(room_id: String)
signal ending_triggered()
signal state_reset()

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

## Tracks kitchen drawer puzzle sequence ("bottom" -> "middle" -> "top")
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


func get_flag(flag_name: String, default_value: Variant = false) -> Variant:
	return flags.get(flag_name, default_value)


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
	var expected_order := ["bottom", "middle", "top"]
	var next_index := drawer_sequence.size()
	if next_index < expected_order.size() and drawer_id == expected_order[next_index]:
		drawer_sequence.append(drawer_id)
		set_flag("drawer_%s_open" % drawer_id, true)
		if drawer_sequence.size() == expected_order.size():
			set_flag("drawers_stairs_built", true)
			return "completed"
		return "step_ok"
	# Wrong order: reset drawers so player can try again from bottom
	reset_drawers()
	return "wrong_order"


func reset_drawers() -> void:
	drawer_sequence.clear()
	set_flag("drawer_bottom_open", false)
	set_flag("drawer_middle_open", false)
	set_flag("drawer_top_open", false)


func trigger_ending() -> void:
	set_flag("ending_seen", true)
	ending_triggered.emit()


func reset_all() -> void:
	flags.clear()
	photo_pieces.clear()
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
