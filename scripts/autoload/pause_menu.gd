extends CanvasLayer
## Pause menu: Esc in any room. Resume, Journal, Controls, Quit to title.
## The game is paused while it's open. Progress is checkpointed at the start of
## every room (GameState.save_checkpoint), so quitting only loses the current room.
## Art: LimeZu Modern UI (Style 1), same pieces as the journal.

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"

var is_open: bool = false

var _root: Control
var _buttons: Array[Button] = []
var _selected := 0
var _controls: Label
var _opened_frame := -1


func _ready() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


## In a room, and no note / journal up (pausing mid-dialogue is fine).
func can_open() -> bool:
	if UiKit.current_room(get_tree()) == null:
		return false
	return not NoteViewer.is_open and not Journal.is_open and not is_open and not get_tree().paused


func open() -> void:
	if is_open:
		return
	is_open = true
	_opened_frame = Engine.get_process_frames()
	_controls.visible = false
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)
	get_tree().paused = true
	_select(0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	get_tree().paused = false


# Esc opens it only if nothing else (note, journal) used the key first.
func _unhandled_input(event: InputEvent) -> void:
	if is_open:
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.keycode == KEY_P) and can_open():
		get_viewport().set_input_as_handled()
		open()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or Engine.get_process_frames() == _opened_frame:
		return
	match key.keycode:
		KEY_ESCAPE, KEY_P:
			close()
		KEY_W, KEY_UP:
			_select((_selected - 1 + _buttons.size()) % _buttons.size())
		KEY_S, KEY_DOWN:
			_select((_selected + 1) % _buttons.size())
		KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
			_buttons[_selected].pressed.emit()


func _select(i: int) -> void:
	_selected = i
	for j in _buttons.size():
		UiKit.style_wood_button(_buttons[j], j == i)


# ---------------------------------------------------------------- actions

func _on_resume() -> void:
	close()


func _on_journal() -> void:
	close()
	Journal.open()


func _on_controls() -> void:
	_controls.visible = not _controls.visible


func _on_quit() -> void:
	close()
	DialogueManager.abort()
	NoteViewer.close()
	get_tree().change_scene_to_file(TITLE_SCENE)


# ---------------------------------------------------------------- building

func _build() -> void:
	var parts := UiKit.overlay_root(self)
	_root = parts[0]
	var center: CenterContainer = parts[1]

	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(440, 0)
	var frame := UiKit.nine("frame_wood", 24)
	frame.set_content_margin_all(34)
	window.add_theme_stylebox_override("panel", frame)
	center.add_child(window)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	window.add_child(col)

	col.add_child(UiKit.label("PAUSED", 26, UiKit.INK, true))

	var actions := [["Resume", _on_resume], ["Journal", _on_journal], ["Controls", _on_controls], ["Quit to title", _on_quit]]
	for i in actions.size():
		var b := Button.new()
		b.text = actions[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_override("font", UiKit.pixel_font())
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(actions[i][1])
		b.mouse_entered.connect(_select.bind(i))
		_buttons.append(b)
		col.add_child(b)

	_controls = UiKit.label(ControlsText.as_text(), 14, UiKit.INK)
	_controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(_controls)

	var note := UiKit.label("Progress is saved each time you enter a room.", 13, UiKit.INK_SOFT, true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)
