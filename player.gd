extends CharacterBody2D

# Movement speed adjustable in the Inspector
@export var speed: float = 220.0
## How fast the player shoves pushable objects (e.g. the yard bucket)
@export var push_speed: float = 170.0
## Memories at which his face switches to the frowning sprite sheets
@export var frown_at_memories: int = 1
## Seconds between footstep sounds while walking
@export var footstep_interval: float = 0.32

const MOOD_SHADER := preload("res://shaders/doll_mood.gdshader")

var _base_frames: SpriteFrames
var _sad_frames: SpriteFrames
var _mood_material: ShaderMaterial
var _sprite_rest_position: Vector2
var _sprite_rest_scale: Vector2
var _perched: bool = false
var _footstep_timer: float = 0.0

# Refers to child at scene load
@onready var sprite: AnimatedSprite2D = $Sackboy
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
	# Freeze the player while a dialogue box or note is open, or while climbing
	if DialogueManager.is_active or NoteViewer.is_open or _perched:
		velocity = Vector2.ZERO
		sprite.play("idle")
		return

	# WASD or Arrow Keys (actions registered by the GameState autoload)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * speed

	# Switch animations across all 8 directions
	if input_dir != Vector2.ZERO:
		var angle := rad_to_deg(input_dir.angle()) # -180 to 180 degrees

		if angle >= -22.5 and angle < 22.5:
			sprite.play("run_right")
		elif angle >= 22.5 and angle < 67.5:
			sprite.play("down_right")
		elif angle >= 67.5 and angle < 112.5:
			sprite.play("run_down")
		elif angle >= 112.5 and angle < 157.5:
			sprite.play("down_left")
		elif angle >= 157.5 or angle < -157.5:
			sprite.play("run_left")
		elif angle >= -157.5 and angle < -112.5:
			sprite.play("up_left")
		elif angle >= -112.5 and angle < -67.5:
			sprite.play("run_up")
		elif angle >= -67.5 and angle < -22.5:
			sprite.play("up_right")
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

## Hop up onto something: stand at `stand_position` (in front of the object, so
## he draws on top of it) with the sprite raised by `height` pixels.
func perch_on(stand_position: Vector2, height: float) -> void:
	_perched = true
	body_shape.set_deferred("disabled", true)
	sprite.play("idle")
	var lift := height / maxf(global_scale.y, 0.01)
	var tween := create_tween()
	tween.tween_property(self, "global_position", stand_position, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position", _sprite_rest_position + Vector2(0, -lift - 18.0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position", _sprite_rest_position + Vector2(0, -lift), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Crawl underneath something: tuck in just behind its front edge, squashed down.
func crawl_under(hide_position: Vector2) -> void:
	_perched = true
	body_shape.set_deferred("disabled", true)
	sprite.play("idle")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position", hide_position, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", _sprite_rest_scale * Vector2(1.15, 0.6), 0.35)
	tween.tween_property(sprite, "position", _sprite_rest_position, 0.35)


## Hop/crawl back down and step to `land_position`.
func climb_down(land_position: Vector2) -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "position", _sprite_rest_position, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "scale", _sprite_rest_scale, 0.2)
	tween.tween_property(self, "global_position", land_position, 0.25).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func():
		_perched = false
		body_shape.set_deferred("disabled", false))


func is_perched() -> bool:
	return _perched


# --- Mood: he gets sadder and more burned with every memory -------------------

func _setup_mood() -> void:
	_mood_material = ShaderMaterial.new()
	_mood_material.shader = MOOD_SHADER
	sprite.material = _mood_material
	_base_frames = sprite.sprite_frames
	_sad_frames = _build_sad_frames(_base_frames)
	GameState.photo_piece_collected.connect(func(_n, _t): _apply_mood(true))
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(func(): _apply_mood(false))
	_apply_mood(false)


## Same animations, but each sheet swapped for its "_sad" (frowning) version.
func _build_sad_frames(frames: SpriteFrames) -> SpriteFrames:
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
				var sad_path := (tex as AtlasTexture).atlas.resource_path.replace("_bandaged.png", "_bandaged_sad.png")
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
	var memories := GameState.get_photo_piece_count()
	var t := float(memories) / float(GameState.TOTAL_PHOTO_PIECES)
	var sadness := t * 0.85
	var burn := t * 0.75
	if GameState.has_flag("ending_reveal"):
		sadness = 1.0
		burn = 1.0

	var wanted := _sad_frames if memories >= frown_at_memories else _base_frames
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
