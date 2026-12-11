extends Node
## Global Dialogue Manager autoload for Homesick.
## Coordinates dialogue playback, portrait mapping, choice handling, and story actions.

signal dialogue_started(dialogue_id: String)
signal dialogue_ended(dialogue_id: String)
signal dialogue_action(action_name: String, payload: Variant)
signal choice_chosen(dialogue_id: String, choice_index: int, choice_data: Dictionary)

const StoryDialogueData = preload("res://scripts/data/story_dialogue.gd")

var is_active: bool = false
var current_dialogue_id: String = ""

var _dialogue_box: Control = null
## The box the running dialogue is showing in (rooms each have their own box).
var _active_box: Control = null
var _lines: Array = []
var _line_index: int = 0
var _custom_dialogues: Dictionary = {}


func register_dialogue_box(box: Control) -> void:
	_dialogue_box = box


func unregister_dialogue_box(box: Control) -> void:
	# The room (and its box) is going away mid-dialogue: drop that dialogue
	# so the next room doesn't think one is still on screen.
	if is_active and box == _active_box:
		abort()
	if _dialogue_box == box:
		_dialogue_box = null


## Register extra room-specific dialogue entries at runtime if teammates want inline data.
func register_custom_dialogue(dialogue_id: String, lines: Array) -> void:
	_custom_dialogues[dialogue_id] = lines


func start_dialogue(dialogue_id: String) -> bool:
	if is_active:
		return false
	var lines: Array = []
	if _custom_dialogues.has(dialogue_id):
		lines = _custom_dialogues[dialogue_id]
	elif StoryDialogueData.DIALOGUES.has(dialogue_id):
		lines = StoryDialogueData.DIALOGUES[dialogue_id]
	else:
		push_warning("DialogueManager: Unknown dialogue_id '%s'" % dialogue_id)
		return false

	if lines.is_empty():
		return false

	if _dialogue_box == null or not is_instance_valid(_dialogue_box):
		push_warning("DialogueManager: No DialogueBox registered in current scene!")
		return false

	is_active = true
	_active_box = _dialogue_box
	current_dialogue_id = dialogue_id
	_lines = lines.duplicate(true)
	_line_index = 0
	dialogue_started.emit(dialogue_id)
	_show_current_line()
	return true


## Shortcut for a single line from the boy (place spots, "too high" messages...).
func say(dialogue_id: String, text: String) -> bool:
	return start_inline_dialogue(dialogue_id, [{"speaker": "Boy", "portrait": "boy", "text": text}])


func start_inline_dialogue(dialogue_id: String, lines: Array) -> bool:
	register_custom_dialogue(dialogue_id, lines)
	return start_dialogue(dialogue_id)


func advance_line() -> void:
	if not is_active:
		return
	_line_index += 1
	if _line_index >= _lines.size():
		_finish_dialogue()
	else:
		_show_current_line()


func select_choice(choice_index: int) -> void:
	if not is_active or _line_index >= _lines.size():
		return
	var current_line: Dictionary = _lines[_line_index]
	var choices: Array = current_line.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	var choice: Dictionary = choices[choice_index]
	GameState.log_dialogue("", str(choice.get("label", "")), true)
	choice_chosen.emit(current_dialogue_id, choice_index, choice)

	_apply_line_effects(choice)

	var next_id: String = str(choice.get("next", ""))
	if not next_id.is_empty():
		var prev_id := current_dialogue_id
		is_active = false
		if _dialogue_box and is_instance_valid(_dialogue_box):
			_dialogue_box.hide_box()
		dialogue_ended.emit(prev_id)
		start_dialogue(next_id)
	else:
		advance_line()


func _show_current_line() -> void:
	var line: Dictionary = _lines[_line_index]
	GameState.log_dialogue(str(line.get("speaker", "")), str(line.get("text", "")))
	_apply_line_effects(line)
	if _dialogue_box and is_instance_valid(_dialogue_box):
		_dialogue_box.display_line(line)


func _apply_line_effects(entry: Dictionary) -> void:
	if entry.has("set_flag"):
		var f = entry["set_flag"]
		if f is String:
			GameState.set_flag(f, true)
		elif f is Dictionary:
			for k in f.keys():
				GameState.set_flag(str(k), f[k])

	if entry.has("collect_photo"):
		GameState.collect_photo_piece(int(entry["collect_photo"]))

	if entry.has("unlock_room"):
		GameState.unlock_room(str(entry["unlock_room"]))

	if entry.has("action"):
		var act_name := str(entry["action"])
		var payload = entry.get("payload", null)
		if act_name == "trigger_ending":
			GameState.trigger_ending()
		dialogue_action.emit(act_name, payload)


## Stop any dialogue without running its end hooks (used when quitting to the title).
func abort() -> void:
	is_active = false
	_active_box = null
	current_dialogue_id = ""
	_lines.clear()
	_line_index = 0
	if _dialogue_box and is_instance_valid(_dialogue_box):
		_dialogue_box.hide_box()


func _finish_dialogue() -> void:
	var finished_id := current_dialogue_id
	is_active = false
	current_dialogue_id = ""
	_lines.clear()
	_line_index = 0
	if _dialogue_box and is_instance_valid(_dialogue_box):
		_dialogue_box.hide_box()
	dialogue_ended.emit(finished_id)
