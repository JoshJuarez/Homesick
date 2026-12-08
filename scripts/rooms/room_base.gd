extends Node2D
class_name RoomBase
## Shared behaviour for every Homesick room:
## - plays the room intro once
## - camera follows the player; zoom shrinks the house as memories return
## - darkness ("shadows") over the room that lifts at the ending
## - fade transitions between rooms (dialogue action "enter_room")
## - the ending sequence (start_ending_dialogue / ending_reveal_house / trigger_ending)
##
## Expected children: World/Player (inside a Y-sorted World node) and Camera2D.

const ROOM_SCENES := {
	"prologue": "res://scenes/rooms/room_0_hospital.tscn",
	"room_1_yard": "res://scenes/rooms/room_1_yard.tscn",
	"room_2_living": "res://scenes/rooms/room_2_living.tscn",
	"room_3_kitchen": "res://scenes/rooms/room_3_kitchen.tscn",
	"room_4_grandparents": "res://scenes/rooms/room_4_grandparents.tscn",
	"room_5_bedroom": "res://scenes/rooms/room_5_bedroom.tscn",
}

@export var intro_dialogue_id: String = ""
@export var intro_seen_flag: String = ""
@export var world_size: Vector2 = Vector2(1600, 1200)
## When false the camera stays at `fixed_zoom` (e.g. the hospital is normal-sized).
@export var use_memory_zoom: bool = true
@export var fixed_zoom: float = 1.0
## Camera zoom for 0..5 collected memories. Higher zoom = everything looks bigger.
@export var zoom_by_memories: Array[float] = [1.35, 1.0, 0.92, 0.85, 0.78, 0.7]
@export var zoom_tween_seconds: float = 2.5
## Tint over the room. Darker = the "shadows" that turn out to be burn marks.
@export var darkness_color: Color = Color(1, 1, 1)
## How see-through an object becomes while the player is behind it.
@export var occluded_alpha: float = 0.4
@export var occlusion_fade_speed: float = 5.0

var player: CharacterBody2D
var camera: Camera2D
var _darkness: CanvasModulate
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _end_label: Label
var _waiting_for_restart: bool = false
var _occluders: Array[Sprite2D] = []


func _ready() -> void:
	player = $World/Player
	camera = $Camera2D
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)

	_darkness = CanvasModulate.new()
	_darkness.color = _darkness_for(GameState.get_photo_piece_count())
	add_child(_darkness)
	_build_fade_layer()

	_register_room_dialogue()
	DialogueManager.dialogue_action.connect(_on_dialogue_action)
	GameState.memory_scale_changed.connect(_on_memory_scale_changed)

	camera.zoom = Vector2.ONE * _zoom_for(GameState.get_photo_piece_count())
	camera.global_position = player.global_position
	camera.reset_smoothing()

	_room_ready()
	_collect_occluders($World)

	var fade_in := create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 0.0, 0.6)

	if not intro_dialogue_id.is_empty() and (intro_seen_flag.is_empty() or not GameState.has_flag(intro_seen_flag)):
		_start_intro.call_deferred()


func _process(delta: float) -> void:
	camera.global_position = player.global_position
	_update_occlusion(delta)


# --- See-through objects ----------------------------------------------------
# When the player walks behind something (it is drawn in front of him and
# overlaps him on screen), that object fades so he stays visible.

func _collect_occluders(node: Node) -> void:
	for child in node.get_children():
		if child == player:
			continue
		if child is Sprite2D:
			_occluders.append(child)
		_collect_occluders(child)


## Y used for depth sorting: items/push blocks sort by their own node, not the sprite.
func _sort_y(sprite: Sprite2D) -> float:
	var parent := sprite.get_parent()
	if parent is InteractableItem or parent is PushBlock:
		return (parent as Node2D).global_position.y
	return sprite.global_position.y


func _player_screen_rect() -> Rect2:
	# The doll's feet are at the player origin; he is ~60 x 134 px before scaling.
	var s := player.global_scale
	var feet := player.global_position
	return Rect2(feet.x - 30.0 * s.x, feet.y - 134.0 * s.y, 60.0 * s.x, 134.0 * s.y)


func _update_occlusion(delta: float) -> void:
	var player_rect := _player_screen_rect()
	var feet_y := player.global_position.y
	for sprite in _occluders:
		if not is_instance_valid(sprite):
			continue
		var target := 1.0
		if sprite.is_visible_in_tree() and sprite.texture != null and feet_y < _sort_y(sprite):
			var rect: Rect2 = sprite.get_global_transform() * sprite.get_rect()
			if rect.intersects(player_rect):
				target = occluded_alpha
		sprite.self_modulate.a = move_toward(sprite.self_modulate.a, target, delta * occlusion_fade_speed)


# --- Hooks for individual rooms -------------------------------------------

## Register any room-only dialogue with DialogueManager.register_custom_dialogue().
func _register_room_dialogue() -> void:
	pass


## Restore room state (e.g. an already-open gate) after the scene loads.
func _room_ready() -> void:
	pass


## Handle dialogue actions that only matter in this room.
func _on_room_action(_action_name: String, _payload: Variant) -> void:
	pass


# --- Camera / mood ----------------------------------------------------------

func _start_intro() -> void:
	DialogueManager.start_dialogue(intro_dialogue_id)


func _min_fit_zoom() -> float:
	var view := get_viewport_rect().size
	return maxf(view.x / world_size.x, view.y / world_size.y)


func _zoom_for(memories: int) -> float:
	var z := fixed_zoom
	if use_memory_zoom and not zoom_by_memories.is_empty():
		z = zoom_by_memories[clampi(memories, 0, zoom_by_memories.size() - 1)]
	return maxf(z, _min_fit_zoom())


func _darkness_for(memories: int) -> Color:
	# Shadows thin out a little with every memory, and lift fully at the ending.
	return darkness_color.lerp(Color.WHITE, float(memories) / 5.0 * 0.35)


func _on_memory_scale_changed(memory_level: int, _scale_factor: float) -> void:
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "zoom", Vector2.ONE * _zoom_for(memory_level), zoom_tween_seconds)
	tween.tween_property(_darkness, "color", _darkness_for(memory_level), zoom_tween_seconds)


# --- Dialogue actions -------------------------------------------------------

func _on_dialogue_action(action_name: String, payload: Variant) -> void:
	match action_name:
		"enter_room":
			_go_to_room(str(payload))
		"start_ending_dialogue":
			_start_ending()
		"ending_reveal_house":
			_ending_reveal()
		"trigger_ending":
			_end_game()
		_:
			_on_room_action(action_name, payload)


func _go_to_room(room_id: String) -> void:
	await DialogueManager.dialogue_ended
	var path: String = ROOM_SCENES.get(room_id, "")
	if not path.is_empty() and ResourceLoader.exists(path):
		await _fade_to(1.0, 0.5)
		get_tree().change_scene_to_file(path)
	else:
		DialogueManager.start_inline_dialogue.call_deferred("demo_to_be_continued", [
			{"speaker": "", "portrait": "", "text": "[center][color=#f4cc7c]To be continued...[/color][/center]"},
		])


func _start_ending() -> void:
	await DialogueManager.dialogue_ended
	DialogueManager.start_dialogue.call_deferred("ending_sequence")


func _ending_reveal() -> void:
	# The shadows were never shadows: the room lights up, the soot reads as burn
	# marks, the house shrinks to its real size, and he stands at his real size.
	GameState.set_flag("ending_reveal", true)
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_darkness, "color", Color.WHITE, 3.0)
	tween.tween_property(camera, "zoom", Vector2.ONE * _min_fit_zoom(), 3.0)
	tween.tween_property(player, "scale", player.scale * 1.7, 3.0)
	for soot in get_tree().get_nodes_in_group("soot"):
		tween.tween_property(soot, "modulate", Color(0.45, 0.28, 0.2, 1.0), 3.0)
		tween.tween_property(soot, "scale", soot.scale * 1.5, 3.0)


func _end_game() -> void:
	await DialogueManager.dialogue_ended
	await _fade_to(1.0, 2.0)
	_end_label.text = "THE END\n\n[ Press E to play again ]"
	_end_label.visible = true
	_waiting_for_restart = true


func _unhandled_input(event: InputEvent) -> void:
	if _waiting_for_restart and event.is_action_pressed("interact"):
		_waiting_for_restart = false
		GameState.reset_all()
		get_tree().change_scene_to_file(ROOM_SCENES["prologue"])


# --- Fade overlay -----------------------------------------------------------

func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)
	_end_label = Label.new()
	_end_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_label.add_theme_color_override("font_color", Color(0.96, 0.8, 0.49))
	_end_label.add_theme_font_size_override("font_size", 32)
	_end_label.visible = false
	_fade_layer.add_child(_end_label)


func _fade_to(alpha: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", alpha, seconds)
	await tween.finished
