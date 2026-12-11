extends Node2D
class_name RoomBase
## Shared behaviour for every Homesick room:
## - plays the room intro once
## - camera follows the player; zoom shrinks the house as memories return
## - camera eases in while a dialogue or note is open
## - the player visibly climbs onto / crawls under things during certain lines
## - darkness ("shadows") over the room that lifts at the ending
## - in-game tutorial prompts, room music, fade transitions, the ending
## - objects in front of the player fade so he's never hidden
##
## Expected children: World/Player (inside a Y-sorted World node) and Camera2D.

const ROOM_SCENES := {
	"title": "res://scenes/ui/title_screen.tscn",
	"end": "res://scenes/ui/end_screen.tscn",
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
## Extra zoom while a dialogue box or note is open.
@export var interact_zoom_factor: float = 1.25
## Tint over the room. Darker = the "shadows" that turn out to be burn marks.
@export var darkness_color: Color = Color(1, 1, 1)
## How see-through an object becomes while the player is behind it.
@export var occluded_alpha: float = 0.4
@export var occlusion_fade_speed: float = 5.0

@export_group("Climbing")
## dialogue_id -> NodePath of the thing he climbs ON while that line plays.
@export var perch_dialogues: Dictionary = {}
## dialogue_id -> NodePath of the thing he crawls UNDER while that line plays.
@export var under_dialogues: Dictionary = {}

@export_group("Audio")
@export var music_track: String = "lullaby"
@export var music_pitch: float = 1.0

@export_group("Tutorial")
## Teach moving + interacting (used in the first room).
@export var tutorial_basics: bool = false

var player: CharacterBody2D
var camera: Camera2D
var hud: RoomHud
var _darkness: CanvasModulate
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _occluders: Array[Sprite2D] = []
var _focused: bool = false
var _zoom_tween: Tween
var _hint_panel: PanelContainer
var _hint_label: Label
var _player_start: Vector2
var _push_distance: float = 0.0


func _ready() -> void:
	player = $World/Player
	camera = $Camera2D
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)
	_player_start = player.global_position

	_darkness = CanvasModulate.new()
	_darkness.color = _darkness_for(GameState.get_photo_piece_count())
	add_child(_darkness)
	_build_fade_layer()
	_build_hint_ui()

	# Checkpoint: the state as you walk in, so Continue restarts this room.
	GameState.save_checkpoint(scene_file_path)

	_register_room_dialogue()
	DialogueManager.dialogue_action.connect(_on_dialogue_action)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	NoteViewer.opened.connect(func(_t): _on_focus_started())
	NoteViewer.closed.connect(func(): _set_focus(false))
	GameState.memory_scale_changed.connect(_on_memory_scale_changed)

	camera.zoom = Vector2.ONE * _zoom_for(GameState.get_photo_piece_count())
	camera.global_position = _camera_focus()
	camera.reset_smoothing()

	for block in find_children("*", "PushBlock", true, false):
		(block as PushBlock).pushed.connect(func(d): _push_distance += d)

	_room_ready()
	_collect_occluders($World)

	hud = RoomHud.new()
	add_child(hud)
	hud.setup(self)

	if not music_track.is_empty():
		AudioManager.play_music(music_track, music_pitch)

	var fade_in := create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 0.0, 0.6)

	if not intro_dialogue_id.is_empty() and (intro_seen_flag.is_empty() or not GameState.has_flag(intro_seen_flag)):
		_start_intro.call_deferred()


# The camera moves on the physics step, same as the player, so physics
# interpolation smooths both together (no jitter between them).
func _physics_process(_delta: float) -> void:
	camera.global_position = _camera_focus()


func _process(delta: float) -> void:
	_update_occlusion(delta)
	_update_hints()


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


## Called after any dialogue finishes (e.g. to chain a puzzle prompt).
func _on_room_dialogue_ended(_dialogue_id: String) -> void:
	pass


# --- Camera / mood ----------------------------------------------------------

## Follow the doll itself (not his feet); when he's up on something, look a bit
## higher so the shelf / latch / hook he can now reach is on screen.
func _camera_focus() -> Vector2:
	var doll := player.get_node("Kid") as Node2D
	var focus := doll.global_position
	if player.is_perched() and not player.is_under():
		focus.y -= 90.0
	return focus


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
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_darkness, "color", _darkness_for(memory_level), zoom_tween_seconds)
	if not _focused:
		_tween_zoom(_zoom_for(memory_level), zoom_tween_seconds)


func _tween_zoom(target: float, seconds: float) -> void:
	if GameState.has_flag("ending_reveal"):
		return
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(camera, "zoom", Vector2.ONE * target, seconds)


func _on_focus_started() -> void:
	if not GameState.has_flag("tut_interacted") and GameState.has_flag("tut_moved"):
		GameState.set_flag("tut_interacted", true)
	_set_focus(true)


## Ease the camera in while reading/talking, back out afterwards.
func _set_focus(on: bool) -> void:
	if on == _focused:
		return
	_focused = on
	var base := _zoom_for(GameState.get_photo_piece_count())
	_tween_zoom(base * interact_zoom_factor if on else base, 0.45)


# --- Climbing / crawling ----------------------------------------------------

func _on_dialogue_started(dialogue_id: String) -> void:
	_on_focus_started()
	var target: Node2D = null
	var under := false
	if perch_dialogues.has(dialogue_id):
		target = get_node_or_null(perch_dialogues[dialogue_id])
	elif under_dialogues.has(dialogue_id):
		target = get_node_or_null(under_dialogues[dialogue_id])
		under = true
	if target == null or player.get_perch_target() == target:
		return
	if under:
		player.crawl_under(target, Vector2(target.global_position.x, target.global_position.y - 14.0))
	else:
		player.perch_on(target, Vector2(target.global_position.x, target.global_position.y + 3.0), _surface_height(target))


func _surface_height(target: Node2D) -> float:
	var spr := target.get_node_or_null("Sprite2D") as Sprite2D
	if spr == null or spr.texture == null:
		return 40.0
	var h := spr.texture.get_height() * absf(spr.global_scale.y)
	var top := (target.global_position.y - spr.global_position.y) + h * 0.5
	return top * 0.72


func _on_dialogue_ended(dialogue_id: String) -> void:
	await get_tree().process_frame
	# He stays up on (or under) whatever he climbed until the player walks off.
	if not UiKit.reading():
		_set_focus(false)
	_on_room_dialogue_ended(dialogue_id)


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
		# Freeze him for the fade, so pressing E again can't reopen the door
		# (that used to carry a half-open dialogue into the next room).
		_lock_player_for_cutscene()
		AudioManager.play_sfx("door")
		_fade_out_to(path, 0.5)
	else:
		DialogueManager.start_inline_dialogue.call_deferred("demo_to_be_continued", [
			{"speaker": "", "portrait": "", "text": "[center][color=#f4cc7c]To be continued...[/color][/center]"},
		])


## The ending plays out on its own: stop the player walking or using things
## (also in the gaps between ending dialogues and during the final fade).
func _lock_player_for_cutscene() -> void:
	if player and "cutscene_locked" in player:
		player.cutscene_locked = true
		player.velocity = Vector2.ZERO
		if player.is_perched() == false and player.sprite:
			player.sprite.play("idle")


func _start_ending() -> void:
	_lock_player_for_cutscene()
	await DialogueManager.dialogue_ended
	DialogueManager.start_dialogue.call_deferred("ending_sequence")


func _ending_reveal() -> void:
	# The shadows were never shadows: the room lights up, the soot reads as burn
	# marks, the house shrinks to its real size, and he stands at his real size.
	_lock_player_for_cutscene()
	GameState.set_flag("ending_reveal", true)
	AudioManager.play_music(music_track, 1.0, 3.0)
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_darkness, "color", Color.WHITE, 3.0)
	tween.tween_property(camera, "zoom", Vector2.ONE * _min_fit_zoom(), 3.0)
	tween.tween_property(player, "scale", player.scale * 1.7, 3.0)
	for soot in get_tree().get_nodes_in_group("soot"):
		tween.tween_property(soot, "modulate", Color(0.45, 0.28, 0.2, 1.0), 3.0)
		tween.tween_property(soot, "scale", soot.scale * 1.5, 3.0)


func _end_game() -> void:
	_lock_player_for_cutscene()
	await DialogueManager.dialogue_ended
	_fade_out_to(ROOM_SCENES["end"], 2.0)


# --- Tutorial / hint prompts ------------------------------------------------

func _update_hints() -> void:
	var text := ""
	if not UiKit.reading() and player.is_perched():
		text = "Hiding under here.  Move to crawl back out." if player.is_under() else "Up here you can reach high things (E).  Move to climb down."
	elif not UiKit.reading():
		if tutorial_basics and not GameState.has_flag("tut_moved"):
			if player.global_position.distance_to(_player_start) > 60.0:
				GameState.set_flag("tut_moved", true)
			else:
				text = "Move:  W A S D  or  Arrow Keys"
		elif tutorial_basics and not GameState.has_flag("tut_interacted"):
			text = "Press  E  next to anything with a prompt to look at it"
		elif not GameState.has_flag("tut_pushed") and _near_unplaced_push_block():
			if _push_distance > 40.0:
				GameState.set_flag("tut_pushed", true)
			else:
				text = "Heavy things can be pushed: just walk into them"
		else:
			var carrying := _carried_item_name()
			if not carrying.is_empty():
				text = "Carrying the %s. Put it back where it belongs." % carrying
	_hint_label.text = text
	var want_visible := not text.is_empty()
	if want_visible != _hint_panel.visible:
		_hint_panel.visible = want_visible


func _near_unplaced_push_block() -> bool:
	for block in find_children("*", "PushBlock", true, false):
		if not (block as PushBlock).is_placed() and (block as Node2D).global_position.distance_to(player.global_position) < 190.0:
			return true
	return false


func _carried_item_name() -> String:
	for key in GameState.flags.keys():
		if str(key).begins_with("carry_") and GameState.has_flag(str(key)):
			return str(key).trim_prefix("carry_").replace("_", " ")
	return ""


func _build_hint_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_hint_panel = PanelContainer.new()
	# Bottom of the screen, so it never covers "press E" prompts above things.
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.offset_bottom = -28
	_hint_panel.add_theme_stylebox_override("panel", UiKit.flat_box(Color(0.09, 0.07, 0.11, 0.88), UiKit.GOLD, 2, 12))
	layer.add_child(_hint_panel)
	_hint_label = UiKit.label("", 18, Color(0.96, 0.9, 0.78))
	_hint_panel.add_child(_hint_label)
	_hint_panel.visible = false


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
	# Standing on top of something: whatever is below him is under his feet, not in front.
	var perched: bool = player.has_method("is_perched") and player.is_perched()
	for sprite in _occluders:
		if not is_instance_valid(sprite):
			continue
		var target := 1.0
		if not perched and sprite.is_visible_in_tree() and sprite.texture != null and feet_y < _sort_y(sprite):
			var rect: Rect2 = sprite.get_global_transform() * sprite.get_rect()
			if rect.intersects(player_rect):
				target = occluded_alpha
		sprite.self_modulate.a = move_toward(sprite.self_modulate.a, target, delta * occlusion_fade_speed)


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


## Fade the screen to black, then load another scene (doors, the ending).
func _fade_out_to(scene_path: String, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, seconds)
	await tween.finished
	get_tree().change_scene_to_file(scene_path)
