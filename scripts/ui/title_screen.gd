extends MenuScreen
## Title screen: the player's way into the game (the magic circle's entrance).

var _controls: PanelContainer


func _ready() -> void:
	var col := _build_base("HOMESICK", "I have to go home.")
	if GameState.has_checkpoint():
		var where := GameState.checkpoint_room_name()
		_add_button("Continue" + ("  (%s)" % where.split("  -  ")[0] if not where.is_empty() else ""), _on_continue)
		_add_button("New game", _on_start)
	else:
		_add_button("Start", _on_start)
	_add_button("Controls", _on_controls)
	_add_button("Quit", func(): get_tree().quit())
	# Dark panel behind the list so it reads over the house picture.
	_controls = PanelContainer.new()
	_controls.add_theme_stylebox_override("panel", UiKit.flat_box(Color(0.06, 0.05, 0.07, 0.88), UiKit.WOOD_BORDER, 2, 14))
	var list := _label(ControlsText.as_text(), 16, CREAM)
	list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_controls.add_child(list)
	_controls.visible = false
	col.add_child(_controls)
	AudioManager.play_music("title")


func _on_continue() -> void:
	var scene := GameState.load_checkpoint()
	if scene.is_empty():
		_on_start()
		return
	_go(scene)


func _on_start() -> void:
	GameState.clear_checkpoint()
	GameState.reset_all()
	_go("res://scenes/rooms/room_0_hospital.tscn")


func _on_controls() -> void:
	_controls.visible = not _controls.visible
