extends CanvasLayer
## Shows a picked-up note, chart, card or drawing as a close-up on paper.
## Another way to tell the story besides the dialogue box (e.g. the medical chart).
## Call: NoteViewer.open("Title", "Body text (BBCode ok)", optional_image, "optional thought")

signal opened(title: String)
signal closed()

const PAPER := Color(0.91, 0.87, 0.77)
const INK := Color(0.2, 0.15, 0.12)

var is_open: bool = false

var _opened_frame: int = -1
var _root: Control
var _title: Label
var _image: TextureRect
var _body: RichTextLabel
var _thought: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func open(title: String, body: String, image: Texture2D = null, thought: String = "") -> void:
	_title.text = title
	_body.text = body
	_body.visible = not body.is_empty()
	_image.texture = image
	_image.visible = image != null
	_thought.text = thought
	_thought.visible = not thought.is_empty()
	_root.visible = true
	is_open = true
	_opened_frame = Engine.get_process_frames()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	AudioManager.play_sfx("paper")
	opened.emit(title)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open or Engine.get_process_frames() == _opened_frame:
		return
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	var pressed_close: bool = (
		event.is_action_pressed("interact")
		or event.is_action_pressed("ui_accept")
		or event.is_action_pressed("ui_cancel")
		or (key != null and key.pressed and not key.echo and key.keycode == KEY_SPACE)
		or (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT)
	)
	if pressed_close:
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = Color(0.55, 0.42, 0.3)
	style.set_border_width_all(4)
	style.set_content_margin_all(24)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 8
	style.shadow_offset = Vector2(4, 6)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	_title = Label.new()
	_title.add_theme_font_override("font", font)
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)

	_image = TextureRect.new()
	_image.custom_minimum_size = Vector2(480, 300)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(_image)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(500, 0)
	for slot in ["normal_font", "italics_font", "bold_font"]:
		_body.add_theme_font_override(slot, font)
	for slot in ["normal_font_size", "italics_font_size", "bold_font_size"]:
		_body.add_theme_font_size_override(slot, 18)
	_body.add_theme_color_override("default_color", INK)
	box.add_child(_body)

	_thought = Label.new()
	_thought.add_theme_font_override("font", font)
	_thought.add_theme_font_size_override("font_size", 17)
	_thought.add_theme_color_override("font_color", Color(0.3, 0.36, 0.5))
	_thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_thought)

	var hint := Label.new()
	hint.text = "[E] Put it down"
	hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.45, 0.38, 0.3))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)
