extends CharacterBody2D
class_name PushBlock
## A heavy object the player shoves by walking into it (top-down Sokoban-style).
## When it slides into `target_area`, it snaps into place, sets `done_flag`,
## and plays `done_dialogue`. Lives on collision layer 4 so it collides with
## walls but not with the player that is pushing it.

@export var target_area: Area2D
@export var snap_position: Vector2
@export var done_flag: String = "bucket_pushed"
@export var done_dialogue: String = "yard_bucket_pushed"
## Once this flag is set the block stops being solid (e.g. after climbing it).
@export var passable_after_flag: String = "gate_unlocked"

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D

var _start_position: Vector2
var _locked: bool = false


func _ready() -> void:
	_start_position = position
	if target_area:
		target_area.body_entered.connect(_on_target_body_entered)
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_on_state_reset)
	if GameState.has_flag(done_flag):
		_locked = true
		position = snap_position
	if not passable_after_flag.is_empty() and GameState.has_flag(passable_after_flag):
		shape.set_deferred("disabled", true)


## Called by the player every physics frame it is pressing into this block.
func push(motion: Vector2) -> void:
	if _locked or DialogueManager.is_active:
		return
	move_and_collide(motion)


## Safety valve for demos: slide the block back to where it started.
func reset_to_start() -> void:
	if _locked:
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", _start_position, 0.35)


func _on_target_body_entered(body: Node2D) -> void:
	if body != self or _locked:
		return
	_locked = true
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", snap_position, 0.18)
	# Little squash "thunk" when it lands
	var base_scale := sprite.scale
	tween.tween_property(sprite, "scale", base_scale * Vector2(1.15, 0.85), 0.06)
	tween.tween_property(sprite, "scale", base_scale, 0.1)
	tween.tween_callback(func(): DialogueManager.start_dialogue(done_dialogue))


func _on_flag_changed(flag_name: String, value: Variant) -> void:
	if flag_name == passable_after_flag and bool(value):
		shape.set_deferred("disabled", true)


func _on_state_reset() -> void:
	_locked = false
	position = _start_position
	shape.set_deferred("disabled", false)
