extends InteractableItem
class_name PushableInteractable
## Interactable that smoothly slides to a target offset when a story flag is set
## (e.g., Room 1 Yard Bucket pushed beneath the high gate latch).

@export var pushed_offset: Vector2 = Vector2(180, 0)
@export var watch_flag: String = "bucket_pushed"

var _initial_position: Vector2
var _is_pushed: bool = false


func _ready() -> void:
	_initial_position = position
	super._ready()
	if not watch_flag.is_empty() and GameState.has_flag(watch_flag):
		_is_pushed = true
		_is_completed = true
		position = _initial_position + pushed_offset


func _on_flag_changed(flag_name: String, value: Variant) -> void:
	super._on_flag_changed(flag_name, value)
	if flag_name == watch_flag and bool(value) and not _is_pushed:
		_is_pushed = true
		_is_completed = true
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "position", _initial_position + pushed_offset, 0.45)


func _on_state_reset() -> void:
	_is_pushed = false
	position = _initial_position
	super._on_state_reset()
