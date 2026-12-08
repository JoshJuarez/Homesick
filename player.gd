extends CharacterBody2D

# Movement speed adjustable in the Inspector
@export var speed: float = 150.0
## How fast the player shoves pushable objects (e.g. the yard bucket)
@export var push_speed: float = 120.0

## Memories at which his face switches to the frowning sprite sheets
@export var frown_at_memories: int = 1

const MOOD_SHADER := preload("res://shaders/doll_mood.gdshader")

var _base_frames: SpriteFrames
var _sad_frames: SpriteFrames
var _mood_material: ShaderMaterial
var _speed_mult: float = 1.0

# Refers to child at scene load
@onready var sprite: AnimatedSprite2D = $Sackboy
@onready var interaction_area: Area2D = $InteractionArea

func _ready() -> void:
	add_to_group("player")
	_setup_mood()
	# Start idle
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func _physics_process(delta: float) -> void:
	# Freeze the player while a dialogue box is open
	if DialogueManager.is_active:
		velocity = Vector2.ZERO
		sprite.play("idle")
		return

	# WASD or Arrow Keys (actions registered by the GameState autoload)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_dir * speed * _speed_mult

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
	else:
		sprite.play("idle")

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


# --- Mood: he gets sadder, more burned and heavier with every memory ---------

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
	_speed_mult = 1.0 - 0.3 * t
	sprite.speed_scale = 1.0 - 0.35 * t

	var wanted := _sad_frames if memories >= frown_at_memories else _base_frames
	if sprite.sprite_frames != wanted:
		var anim := sprite.animation
		sprite.sprite_frames = wanted
		sprite.play(anim)

	if animate:
		var tween := create_tween().set_parallel(true)
		tween.tween_method(func(v): _mood_material.set_shader_parameter("sadness", v), _mood_material.get_shader_parameter("sadness") if _mood_material.get_shader_parameter("sadness") != null else 0.0, sadness, 2.5)
		tween.tween_method(func(v): _mood_material.set_shader_parameter("burn", v), _mood_material.get_shader_parameter("burn") if _mood_material.get_shader_parameter("burn") != null else 0.0, burn, 2.5)
	else:
		_mood_material.set_shader_parameter("sadness", sadness)
		_mood_material.set_shader_parameter("burn", burn)
