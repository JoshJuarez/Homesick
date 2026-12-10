extends Control
class_name MenuScreen
## Shared look for the title and end screens: dark background, the house,
## a big title, and a keyboard/mouse-friendly button list.

const GOLD := Color(0.96, 0.8, 0.49)
const CREAM := Color(0.96, 0.92, 0.82)

var _font: SystemFont
var _buttons: VBoxContainer
var _fade: ColorRect


func _build_base(title_text: String, subtitle_text: String) -> VBoxContainer:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var house := TextureRect.new()
	house.texture = load("res://assets/sprites/environment/house_front.png")
	house.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	house.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	house.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	house.set_anchors_preset(Control.PRESET_FULL_RECT)
	house.modulate = Color(0.35, 0.33, 0.42, 0.55)
	add_child(house)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)

	col.add_child(_label(title_text, 64, GOLD))
	if not subtitle_text.is_empty():
		col.add_child(_label(subtitle_text, 18, CREAM))

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_buttons)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.8)
	return col


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _add_button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 44)
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_hover_color", GOLD)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.1, 0.13, 0.9)
	normal.border_color = Color(0.45, 0.36, 0.28)
	normal.set_border_width_all(2)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = GOLD
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", focus)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("pressed", focus)
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_select")
		callback.call())
	b.mouse_entered.connect(b.grab_focus)
	_buttons.add_child(b)
	if _buttons.get_child_count() == 1:
		b.grab_focus.call_deferred()
	return b


func _unhandled_input(event: InputEvent) -> void:
	# E also presses the focused button, matching the in-game interact key.
	if event.is_action_pressed("interact"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button:
			get_viewport().set_input_as_handled()
			(focused as Button).pressed.emit()


func _go(scene_path: String) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.6)
	await t.finished
	get_tree().change_scene_to_file(scene_path)
