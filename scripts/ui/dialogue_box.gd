extends Control
class_name PixelDialogueBox
## Reusable 2D pixelated dialogue box for Homesick.
## Features:
## - 9-patch pixel frame + pixel nameplate + portrait slot
## - Smooth typewriter reveal with punctuation pauses & optional 8-bit text blips
## - Keyboard & mouse choice buttons
## - Registers automatically with DialogueManager

@export var characters_per_second: float = 42.0
@export var enable_text_blips: bool = true
@export var blip_volume_db: float = -16.0
@export var auto_register: bool = true

const PORTRAIT_TEXTURES := {
	"boy": preload("res://assets/sprites/portraits/portrait_boy_closeup.png"),
	"boy_bandaged": preload("res://assets/sprites/portraits/portrait_boy_bandaged_closeup.png"),
	"doctor": preload("res://assets/sprites/portraits/portrait_doctor.png"),
	"memory": preload("res://assets/sprites/portraits/portrait_memory.png"),
}

## The boy's face changes as memories return: confused -> sad -> crying.
const MOOD_PORTRAITS := [
	preload("res://assets/sprites/portraits/portrait_boy_mood_0.png"),
	preload("res://assets/sprites/portraits/portrait_boy_mood_1.png"),
	preload("res://assets/sprites/portraits/portrait_boy_mood_2.png"),
]
const MOOD_SHADER := preload("res://shaders/doll_mood.gdshader")

const SPEAKER_COLORS := {
	"Boy": Color(0.95, 0.80, 0.52),
	"Doctor": Color(0.62, 0.82, 0.92),
	"Memory": Color(0.98, 0.78, 0.36),
}

const TEX_CHOICE_NORMAL := preload("res://assets/sprites/ui/choice_normal_9patch.png")
const TEX_CHOICE_HOVER := preload("res://assets/sprites/ui/choice_hover_9patch.png")

@onready var root_panel: Control = $RootPanel
@onready var nameplate_panel: NinePatchRect = $RootPanel/Nameplate
@onready var speaker_label: Label = $RootPanel/Nameplate/SpeakerLabel
@onready var portrait_frame: NinePatchRect = $RootPanel/MainRow/PortraitFrame
@onready var portrait_rect: TextureRect = $RootPanel/MainRow/PortraitFrame/PortraitTexture
@onready var text_label: RichTextLabel = $RootPanel/MainRow/TextColumn/DialogueText
@onready var choices_box: VBoxContainer = $RootPanel/MainRow/TextColumn/ChoicesBox
@onready var next_indicator: TextureRect = $RootPanel/NextIndicator
@onready var blip_player: AudioStreamPlayer = $BlipPlayer

var _is_typing: bool = false
var _char_accumulator: float = 0.0
var _pause_timer: float = 0.0
var _total_visible_chars: int = 0
var _has_choices: bool = false
var _choice_buttons: Array[Button] = []
var _selected_choice_index: int = 0
var _arrow_base_y: float = 0.0
var _arrow_bob_time: float = 0.0
var _pixel_font: SystemFont
var _blip_streams: Dictionary = {}
var _opened_frame: int = -1


func _ready() -> void:
	_setup_pixel_font()
	_setup_blip_audio()
	_arrow_base_y = next_indicator.position.y
	visible = false
	next_indicator.visible = false
	choices_box.visible = false
	if auto_register and DialogueManager:
		DialogueManager.register_dialogue_box(self)


func _exit_tree() -> void:
	if auto_register and DialogueManager:
		DialogueManager.unregister_dialogue_box(self)


func _setup_pixel_font() -> void:
	_pixel_font = SystemFont.new()
	_pixel_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	_pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_pixel_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_pixel_font.hinting = TextServer.HINTING_NONE

	speaker_label.add_theme_font_override("font", _pixel_font)
	speaker_label.add_theme_font_size_override("font_size", 16)

	text_label.add_theme_font_override("normal_font", _pixel_font)
	text_label.add_theme_font_override("italics_font", _pixel_font)
	text_label.add_theme_font_override("bold_font", _pixel_font)
	text_label.add_theme_font_size_override("normal_font_size", 18)
	text_label.add_theme_font_size_override("italics_font_size", 18)
	text_label.add_theme_font_size_override("bold_font_size", 18)


func _setup_blip_audio() -> void:
	blip_player.volume_db = blip_volume_db
	_blip_streams["Boy"] = _make_blip_wav(440.0, 0.032)
	_blip_streams["Doctor"] = _make_blip_wav(320.0, 0.030)
	_blip_streams["Memory"] = _make_blip_wav(587.0, 0.045)
	_blip_streams["Default"] = _make_blip_wav(390.0, 0.028)


func _make_blip_wav(freq_hz: float, duration_sec: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var sample_count := int(mix_rate * duration_sec)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in sample_count:
		var t := float(i) / float(mix_rate)
		var env := 1.0 - (float(i) / float(sample_count))
		var wave := sin(TAU * freq_hz * t)
		# Soft square-like harmonic for crisp retro pixel blip
		var shaped := clampf(wave * 1.4, -0.8, 0.8) * env
		data[i] = int(clampf(128.0 + shaped * 90.0, 0.0, 255.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func display_line(line: Dictionary) -> void:
	if not visible:
		_opened_frame = Engine.get_process_frames()
	visible = true

	var speaker: String = str(line.get("speaker", ""))
	if speaker.is_empty():
		nameplate_panel.visible = false
	else:
		nameplate_panel.visible = true
		speaker_label.text = speaker.to_upper()
		speaker_label.add_theme_color_override(
			"font_color",
			SPEAKER_COLORS.get(speaker, Color(0.92, 0.88, 0.78))
		)

	var portrait_key: String = str(line.get("portrait", ""))
	if portrait_key == "boy" or portrait_key == "boy_bandaged":
		portrait_frame.visible = true
		_apply_boy_mood_portrait()
	elif PORTRAIT_TEXTURES.has(portrait_key):
		portrait_frame.visible = true
		portrait_rect.material = null
		portrait_rect.texture = PORTRAIT_TEXTURES[portrait_key]
	else:
		portrait_frame.visible = false
		portrait_rect.texture = null

	var body_text: String = str(line.get("text", ""))
	text_label.text = body_text
	text_label.visible_characters = 0
	_total_visible_chars = text_label.get_parsed_text().length()
	_char_accumulator = 0.0
	_pause_timer = 0.0
	_is_typing = _total_visible_chars > 0

	var choices: Array = line.get("choices", [])
	_has_choices = not choices.is_empty()
	_rebuild_choices(choices)
	choices_box.visible = false
	next_indicator.visible = false

	blip_player.stream = _blip_streams.get(speaker, _blip_streams["Default"])

	if not _is_typing:
		_on_typing_finished()


func hide_box() -> void:
	visible = false
	_is_typing = false
	_clear_choices()


func _process(delta: float) -> void:
	if not visible:
		return

	if _is_typing:
		if _pause_timer > 0.0:
			_pause_timer -= delta
			return
		_char_accumulator += delta * characters_per_second
		var step := int(_char_accumulator)
		if step >= 1:
			_char_accumulator -= float(step)
			var prev_chars := text_label.visible_characters
			var next_chars := mini(prev_chars + step, _total_visible_chars)
			text_label.visible_characters = next_chars
			_play_blip_if_needed(prev_chars, next_chars)
			_apply_punctuation_pause(next_chars - 1)
			if next_chars >= _total_visible_chars:
				_is_typing = false
				_on_typing_finished()
	elif not _has_choices:
		_arrow_bob_time += delta * 5.0
		next_indicator.position.y = _arrow_base_y + roundf(sin(_arrow_bob_time) * 3.0)


func _play_blip_if_needed(prev_chars: int, next_chars: int) -> void:
	if not enable_text_blips or next_chars <= prev_chars:
		return
	var parsed := text_label.get_parsed_text()
	var idx := next_chars - 1
	if idx >= 0 and idx < parsed.length():
		var ch := parsed[idx]
		if ch != " " and ch != "\n" and (idx % 2 == 0):
			blip_player.pitch_scale = randf_range(0.95, 1.07)
			blip_player.play()


func _apply_punctuation_pause(char_idx: int) -> void:
	var parsed := text_label.get_parsed_text()
	if char_idx < 0 or char_idx >= parsed.length():
		return
	var ch := parsed[char_idx]
	if ch == "." or ch == "!" or ch == "?":
		_pause_timer = 0.14
	elif ch == "," or ch == ";":
		_pause_timer = 0.06


func _on_typing_finished() -> void:
	if _has_choices:
		choices_box.visible = true
		next_indicator.visible = false
		_focus_choice(0)
	else:
		choices_box.visible = false
		next_indicator.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not DialogueManager.is_active:
		return
	if Engine.get_process_frames() == _opened_frame:
		return

	var key_ev := event as InputEventKey
	if _has_choices and not _is_typing:
		if event.is_action_pressed("ui_down") or (key_ev != null and key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_S):
			_focus_choice((_selected_choice_index + 1) % _choice_buttons.size())
			get_viewport().set_input_as_handled()
			return
		elif event.is_action_pressed("ui_up") or (key_ev != null and key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_W):
			_focus_choice((_selected_choice_index - 1 + _choice_buttons.size()) % _choice_buttons.size())
			get_viewport().set_input_as_handled()
			return

	var mouse_ev := event as InputEventMouseButton
	var is_left_click: bool = mouse_ev != null and mouse_ev.pressed and mouse_ev.button_index == MOUSE_BUTTON_LEFT
	var advance_pressed: bool = (
		event.is_action_pressed("dialogue_advance")
		or event.is_action_pressed("ui_accept")
		or is_left_click
	)
	if not advance_pressed:
		return

	get_viewport().set_input_as_handled()
	if _is_typing:
		_is_typing = false
		text_label.visible_characters = _total_visible_chars
		_on_typing_finished()
	elif _has_choices:
		# Avoid accidental mouse click skipping a choice if user didn't click a button directly
		if not (event is InputEventMouseButton):
			DialogueManager.select_choice(_selected_choice_index)
	else:
		DialogueManager.advance_line()


func _rebuild_choices(choices: Array) -> void:
	_clear_choices()
	if choices.is_empty():
		return

	var normal_style := StyleBoxTexture.new()
	normal_style.texture = TEX_CHOICE_NORMAL
	normal_style.texture_margin_left = 6
	normal_style.texture_margin_right = 6
	normal_style.texture_margin_top = 6
	normal_style.texture_margin_bottom = 6
	normal_style.content_margin_left = 12
	normal_style.content_margin_right = 12
	normal_style.content_margin_top = 6
	normal_style.content_margin_bottom = 6

	var hover_style := StyleBoxTexture.new()
	hover_style.texture = TEX_CHOICE_HOVER
	hover_style.texture_margin_left = 6
	hover_style.texture_margin_right = 6
	hover_style.texture_margin_top = 6
	hover_style.texture_margin_bottom = 6
	hover_style.content_margin_left = 12
	hover_style.content_margin_right = 12
	hover_style.content_margin_top = 6
	hover_style.content_margin_bottom = 6

	for i in choices.size():
		var choice_dict: Dictionary = choices[i]
		var btn := Button.new()
		btn.text = "> " + str(choice_dict.get("label", "Continue"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.add_theme_font_override("font", _pixel_font)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.56))
		btn.add_theme_color_override("font_focus_color", Color(1.0, 0.90, 0.56))
		btn.add_theme_stylebox_override("normal", normal_style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("focus", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.pressed.connect(_on_choice_button_pressed.bind(i))
		btn.mouse_entered.connect(_focus_choice.bind(i))
		choices_box.add_child(btn)
		_choice_buttons.append(btn)


func _clear_choices() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			btn.queue_free()
	_choice_buttons.clear()
	_selected_choice_index = 0


func _focus_choice(index: int) -> void:
	if _choice_buttons.is_empty():
		return
	_selected_choice_index = clampi(index, 0, _choice_buttons.size() - 1)
	_choice_buttons[_selected_choice_index].grab_focus()


func _on_choice_button_pressed(index: int) -> void:
	if _is_typing:
		return
	DialogueManager.select_choice(index)


## Picks the boy's expression and applies the same sadness/burn shader as his sprite.
func _apply_boy_mood_portrait() -> void:
	var memories: int = GameState.get_photo_piece_count()
	var ending: bool = GameState.has_flag("ending_reveal")
	var idx := 0
	if ending or memories >= 3:
		idx = 2
	elif memories >= 1:
		idx = 1
	portrait_rect.texture = MOOD_PORTRAITS[idx]
	var mat := portrait_rect.material as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = MOOD_SHADER
		portrait_rect.material = mat
	var t := float(memories) / 5.0
	mat.set_shader_parameter("sadness", 1.0 if ending else t * 0.85)
	mat.set_shader_parameter("burn", 1.0 if ending else t * 0.75)
	mat.set_shader_parameter("pixel_size", 5.0)
