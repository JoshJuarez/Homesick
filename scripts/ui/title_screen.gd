extends MenuScreen
## Title screen: the player's way into the game (the magic circle's entrance).

var _controls: Label


func _ready() -> void:
	var col := _build_base("HOMESICK", "The house was never that big. You were just that small.")
	_add_button("Start", _on_start)
	_add_button("Controls", _on_controls)
	_add_button("Quit", func(): get_tree().quit())
	_controls = _label("Move:  W A S D / Arrow Keys\nInteract / Read / Continue:  E\nPush things:  walk into them\nChoose an answer:  W / S, then E", 16, CREAM)
	_controls.visible = false
	col.add_child(_controls)
	AudioManager.play_music("title")


func _on_start() -> void:
	GameState.reset_all()
	_go("res://scenes/rooms/room_0_hospital.tscn")


func _on_controls() -> void:
	_controls.visible = not _controls.visible
