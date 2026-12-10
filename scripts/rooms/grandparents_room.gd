extends RoomBase
## Room 4: The Grandparents' Room.
## Look under the bed to spot the closet gap, then set the stopped clock back to
## 6:00 (before the fire, the time on the invitation and Grandma's pattern) to unjam it.


func _register_room_dialogue() -> void:
	DialogueManager.register_custom_dialogue("gp_clock_set", [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The hands move if I push them. What time should it say?",
			"choices": [
				{"label": "6:00", "next": "gp_clock_right", "set_flag": "clock_set"},
				{"label": "7:00", "next": "gp_clock_wrong"},
				{"label": "Leave it at 6:14", "next": ""},
			],
		},
	])
	DialogueManager.register_custom_dialogue("gp_clock_right", [
		{"speaker": "", "portrait": "", "text": "[color=#f4cc7c]*DONG... DONG...*[/color] Six chimes. Somewhere in the wardrobe, a latch clicks.", "action": "clock_chime"},
	])
	DialogueManager.register_custom_dialogue("gp_clock_wrong", [
		{"speaker": "Boy", "portrait": "boy", "text": "Nothing. That isn't it."},
	])
	DialogueManager.register_custom_dialogue("gp_clock_done", [
		{"speaker": "Boy", "portrait": "boy", "text": "Six o'clock. Before any of it happened."},
	])
	DialogueManager.register_custom_dialogue("gp_closet_jammed", [
		{"speaker": "Boy", "portrait": "boy", "text": "There's the gap... but the wardrobe is jammed. Like it's waiting for something. Everything in here stopped at once."},
	])


func _on_room_action(action_name: String, _payload: Variant) -> void:
	if action_name == "clock_chime":
		AudioManager.play_sfx("chime")


func _on_room_dialogue_ended(dialogue_id: String) -> void:
	# After reading the stopped clock, let the player try to set it.
	if (dialogue_id == "gp_clock" or dialogue_id == "gp_clock_wrong") and not GameState.has_flag("clock_set"):
		DialogueManager.start_dialogue.call_deferred("gp_clock_set")
