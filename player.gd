extends CharacterBody2D

@export var speed: float = 150.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea

func _ready() -> void:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func _physics_process(_delta: float) -> void:
	# 1. Get 8-directional top-down input (WASD or Arrow keys)
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = input_dir * speed

	# 2. Flip sprite left/right
	if input_dir.x != 0:
		sprite.flip_h = input_dir.x < 0

	# 3. Play walk vs idle animation
	if input_dir != Vector2.ZERO:
		if sprite.sprite_frames.has_animation("walk") and sprite.animation != "walk":
			sprite.play("walk")
	else:
		if sprite.sprite_frames.has_animation("idle") and sprite.animation != "idle":
			sprite.play("idle")

	# 4. Move and collide with walls/furniture
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	# Press Space/Enter or E to trigger Farhan's dialogue/clues
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
		for area in interaction_area.get_overlapping_areas():
			if area.has_method("interact"):
				area.interact()
				break
