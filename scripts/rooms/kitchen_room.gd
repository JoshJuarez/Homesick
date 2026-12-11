extends RoomBase
## Room 3: The Kitchen.
## The drawer puzzle lives in one tall chest: pick which drawer to pull from a
## short menu (bottom -> middle -> top makes a staircase up to the counter).
## The menu only lists drawers that are still shut, and it comes straight back
## after each pull, so the player can see the staircase building up.


var _pending_drawer: String = ""


func _register_room_dialogue() -> void:
	_rebuild_drawer_menus()
	if not GameState.flag_changed.is_connected(_on_drawer_flag_changed):
		GameState.flag_changed.connect(_on_drawer_flag_changed)
	if not GameState.state_reset.is_connected(_rebuild_drawer_menus):
		GameState.state_reset.connect(_rebuild_drawer_menus)


func _on_drawer_flag_changed(flag_name: String, _value: Variant) -> void:
	if flag_name.begins_with("drawer"):
		_rebuild_drawer_menus()


## "kitchen_drawers_pick": what the chest says when you walk up to it.
## "kitchen_drawers_next": just the question again, straight after a pull.
func _rebuild_drawer_menus() -> void:
	var choices: Array = []
	var any_open := false
	var top_first := GameState.DRAWER_ORDER.duplicate()
	top_first.reverse()   # listed the way they stack: top drawer first
	for d in top_first:
		if GameState.has_flag("drawer_%s_open" % d):
			any_open = true
			continue
		var name: String = str(d).capitalize()
		choices.append({"label": "%s drawer" % name, "next": "", "action": "pull_drawer", "payload": name})
	choices.append({"label": "Leave them", "next": ""})

	var question := {
		"speaker": "Boy",
		"portrait": "boy",
		"text": "Which drawer next?" if any_open else "Which drawer?",
		"choices": choices,
	}
	var pick: Array = []
	if not any_open:
		pick.append({
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A tall chest of drawers. If I pull them out in the right order, they could make steps up to the counter.",
		})
	pick.append(question)
	DialogueManager.register_custom_dialogue("kitchen_drawers_pick", pick)
	DialogueManager.register_custom_dialogue("kitchen_drawers_next", [question.duplicate(true)])


func _on_room_action(action_name: String, payload: Variant) -> void:
	if action_name == "pull_drawer":
		_pending_drawer = str(payload)


func _on_room_dialogue_ended(dialogue_id: String) -> void:
	match dialogue_id:
		"kitchen_drawers_pick", "kitchen_drawers_next":
			if _pending_drawer.is_empty():
				return   # "Leave them"
			var drawer := get_node_or_null("World/Props/Drawer" + _pending_drawer)
			_pending_drawer = ""
			if drawer:
				drawer.interact.call_deferred()
		"kitchen_drawer_step_ok", "kitchen_drawer_wrong":
			# Keep going without walking off and back: ask again with only the shut drawers.
			DialogueManager.start_dialogue.call_deferred("kitchen_drawers_next")
