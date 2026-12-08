extends CharacterBody2D

# Movement speed adjustable in the Inspector
@export var speed: float = 150.0 

# Refers to child at scene load
@onready var sprite: AnimatedSprite2D = $Sackboy
@onready var interaction_area: Area2D = $InteractionArea

func _ready() -> void:
	# Start idle
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func _physics_process(_delta: float) -> void:
	# Arrow Keys and calculates movement velocity
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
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
	else:
		sprite.play("idle")

	# Move character and slide smoothly along walls
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	# Trigger interactions with Space
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		for area in interaction_area.get_overlapping_areas():
			if area.has_method("interact"):
				area.interact()
				break
