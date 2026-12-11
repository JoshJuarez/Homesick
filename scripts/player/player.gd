extends CharacterBody2D

# Movement speed adjustable in the Inspector
@export var speed: float = 220.0
## How fast the player shoves pushable objects (e.g. the yard bucket)
@export var push_speed: float = 170.0
## Seconds between footstep sounds while walking
@export var footstep_interval: float = 0.32

const MOOD_SHADER := preload("res://shaders/doll_mood.gdshader")

var _base_frames: SpriteFrames
var _sad_frames: SpriteFrames
var _cry_frames: SpriteFrames
var _mood_material: ShaderMaterial
var _sprite_rest_position: Vector2
var _sprite_rest_scale: Vector2
## What he's standing on (or hiding under). null = on the floor.
var _perch_target: Node2D = null
var _perch_under: bool = false
var _perch_stand: Vector2
var _perch_return: Vector2
var _hopping: bool = false
var _footstep_timer: float = 0.0

# Refers to child at scene load
## Set by the room during the ending: no walking and no interacting until the end screen.
var cutscene_locked: bool = false

@onready var sprite: AnimatedSprite2D = $Kid
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var interaction_area: Area2D = $InteractionArea

func _ready() -> void:
	add_to_group("player")
	_sprite_rest_position = sprite.position
	_sprite_rest_scale = sprite.scale
	_setup_mood()
	# Start idle
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func _physics_process(delta: float) -> void:
	# Freeze the player while a dialogue box or note is open, mid-hop, or in a cutscene
	if cutscene_locked or UiKit.reading() or _hopping:
		velocity = Vector2.ZERO
		sprite.play("idle")
		return

	# WASD or Arrow Keys (actions registered by the GameState autoload)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# Standing on (or hiding under) something: stay there until he walks off it.
	if _perch_target != null:
		velocity = Vector2.ZERO
		sprite.play("idle")
		if input_dir != Vector2.ZERO:
			_hop_down(input_dir)
		return
	velocity = input_dir * speed

	# Walk animation: diagonals reuse the side-on walk so the cycle never restarts mid-step
	if input_dir != Vector2.ZERO:
		var angle := rad_to_deg(input_dir.angle()) # -180 to 180 degrees

		if angle >= -22.5 and angle < 22.5:
			sprite.play("run_right")
		elif angle >= 22.5 and angle < 67.5:
			sprite.play("run_right")
		elif angle >= 67.5 and angle < 112.5:
			sprite.play("run_down")
		elif angle >= 112.5 and angle < 157.5:
			sprite.play("run_left")
		elif angle >= 157.5 or angle < -157.5:
			sprite.play("run_left")
		elif angle >= -157.5 and angle < -112.5:
			sprite.play("run_left")
		elif angle >= -112.5 and angle < -67.5:
			sprite.play("run_up")
		elif angle >= -67.5 and angle < -22.5:
			sprite.play("run_right")
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = footstep_interval
			AudioManager.play_sfx("footstep", -10.0)
	else:
		sprite.play("idle")
		_footstep_timer = 0.0

	# Move character and slide smoothly along walls
	move_and_slide()

	# Shove anything pushable we walked into, along the main axis of contact
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider()
		if body != null and body.has_method("push"):
			var dir := -hit.get_normal()
			if absf(dir.x) > absf(dir.y):
				dir = Vector2(signf(dir.x), 0.0)
			else:
				dir = Vector2(0.0, signf(dir.y))
			body.push(dir * push_speed * delta)

# Interactions are handled by each InteractableItem (press E / F),
# so the player no longer triggers them directly.
# The player's origin sits at the doll's feet so Y-sorting works in rooms.


# --- Climbing on / crawling under things ------------------------------------
# He stays on top of what he climbed (and can reach high things from there)
# until the player moves; then he hops off in that direction onto open floor.

## Hop up onto `target`: stand at `stand_position` (just in front of its base,
## so he draws on top of it) with the sprite raised by `height` pixels.
func perch_on(target: Node2D, stand_position: Vector2, height: float) -> void:
	if _perch_target == null:
		_perch_return = global_position
	_perch_target = target
	_perch_under = false
	_perch_stand = stand_position
	z_index = 1  # standing on top of it: draw over whatever he's standing on
	sprite.play("idle")
	var lift := height / maxf(global_scale.y, 0.01)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", stand_position, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position", _sprite_rest_position + Vector2(0, -lift - 18.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position", _sprite_rest_position + Vector2(0, -lift), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Crawl underneath `target`: tuck in just behind its front edge, squashed down.
func crawl_under(target: Node2D, hide_position: Vector2) -> void:
	if _perch_target == null:
		_perch_return = global_position
	_perch_target = target
	_perch_under = true
	z_index = 0
	_perch_stand = hide_position
	sprite.play("idle")
	var tween := create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", hide_position, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", _sprite_rest_scale * Vector2(1.15, 0.6), 0.35)
	tween.tween_property(sprite, "position", _sprite_rest_position, 0.35)


func get_perch_target() -> Node2D:
	return _perch_target


func is_perched() -> bool:
	return _perch_target != null


func is_under() -> bool:
	return _perch_target != null and _perch_under


func _hop_down(input_dir: Vector2) -> void:
	var dir := input_dir.normalized()
	var landing := _find_landing(dir)
	_hopping = true
	var tween := create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(sprite, "position", _sprite_rest_position, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "scale", _sprite_rest_scale, 0.2)
	tween.tween_property(self, "global_position", landing, 0.22).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func():
		_perch_target = null
		_perch_under = false
		z_index = 0
		_hopping = false)


## First open spot he can actually reach in the direction he's moving, then
## straight down, then back where he climbed up from (always safe).
## "Reach" = his body can slide there in a straight line without crossing a
## wall, fence or furniture, so he can't hop over the yard fence or out of a room.
func _find_landing(dir: Vector2) -> Vector2:
	var candidates: Array[Vector2] = []
	for dist in [70.0, 45.0]:
		candidates.append(_perch_stand + dir * dist)
	candidates.append(_perch_stand + Vector2(0, 70))
	for c in candidates:
		if _spot_is_free(c) and _path_is_clear(_perch_stand, c):
			return c
	return _perch_return


func _path_is_clear(from: Vector2, to: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = body_shape.shape
	params.transform = Transform2D(body_shape.global_rotation, global_scale, 0.0, from + body_shape.position * global_scale)
	params.motion = to - from
	params.collision_mask = collision_mask
	var excluded: Array[RID] = [get_rid()]
	# Ignore only the thing he's standing on (e.g. the bucket or recliner body).
	if _perch_target is CollisionObject2D:
		excluded.append((_perch_target as CollisionObject2D).get_rid())
	params.exclude = excluded
	var result := get_world_2d().direct_space_state.cast_motion(params)
	return result.size() >= 1 and result[0] >= 0.999


func _spot_is_free(spot: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = body_shape.shape
	params.transform = Transform2D(body_shape.global_rotation, global_scale, 0.0, spot + body_shape.position * global_scale)
	params.collision_mask = collision_mask
	params.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


# --- Mood: he gets sadder and more burned with every memory -------------------

func _setup_mood() -> void:
	_mood_material = ShaderMaterial.new()
	_mood_material.shader = MOOD_SHADER
	sprite.material = _mood_material
	_base_frames = sprite.sprite_frames
	_sad_frames = _build_sad_frames(_base_frames)
	_cry_frames = _build_sad_frames(_base_frames, "_bandaged_cry.png")
	GameState.photo_piece_collected.connect(func(_n, _t): _apply_mood(true))
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(func(): _apply_mood(false))
	_apply_mood(false)


## Same animations, but each sheet swapped for its "_sad" (frowning) version.
func _build_sad_frames(frames: SpriteFrames, suffix: String = "_bandaged_sad.png") -> SpriteFrames:
	var sad := SpriteFrames.new()
	for anim in frames.get_animation_names():
		if not sad.has_animation(anim):
			sad.add_animation(anim)
		sad.set_animation_speed(anim, frames.get_animation_speed(anim))
		sad.set_animation_loop(anim, frames.get_animation_loop(anim))
		for i in frames.get_frame_count(anim):
			var tex := frames.get_frame_texture(anim, i)
			var new_tex: Texture2D = tex
			if tex is AtlasTexture:
				var sad_path := (tex as AtlasTexture).atlas.resource_path.replace("_bandaged.png", suffix)
				if ResourceLoader.exists(sad_path):
					var atlas := AtlasTexture.new()
					atlas.atlas = load(sad_path)
					atlas.region = (tex as AtlasTexture).region
					new_tex = atlas
			sad.add_frame(anim, new_tex, frames.get_frame_duration(anim, i))
	return sad


func _on_flag_changed(flag_name: String, _value: Variant) -> void:
	if flag_name == "ending_reveal":
		_apply_mood(true)


func _apply_mood(animate: bool) -> void:
	# Same mood as his dialogue portrait: both come from GameState.boy_mood().
	var mood := GameState.boy_mood()
	var sadness: float = mood["sadness"]
	var burn: float = mood["burn"]
	var wanted: SpriteFrames = [_base_frames, _sad_frames, _cry_frames][mood["level"]]
	if sprite.sprite_frames != wanted:
		var anim := sprite.animation
		sprite.sprite_frames = wanted
		sprite.play(anim)

	if animate:
		var from_sad: float = _mood_material.get_shader_parameter("sadness") if _mood_material.get_shader_parameter("sadness") != null else 0.0
		var from_burn: float = _mood_material.get_shader_parameter("burn") if _mood_material.get_shader_parameter("burn") != null else 0.0
		var tween := create_tween().set_parallel(true)
		tween.tween_method(func(v): _mood_material.set_shader_parameter("sadness", v), from_sad, sadness, 2.5)
		tween.tween_method(func(v): _mood_material.set_shader_parameter("burn", v), from_burn, burn, 2.5)
	else:
		_mood_material.set_shader_parameter("sadness", sadness)
		_mood_material.set_shader_parameter("burn", burn)
