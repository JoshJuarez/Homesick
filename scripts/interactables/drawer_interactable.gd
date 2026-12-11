extends InteractableItem
class_name DrawerInteractable
## Room 3 Kitchen ordered drawer puzzle step.
## Players must open drawers in order: "bottom" -> "middle" -> "top" to climb to the high counter.

@export_enum("bottom", "middle", "top") var drawer_slot: String = "bottom"
@export var pull_offset_x: float = 28.0
@export var pull_offset_y: float = 0.0
## Shown while the drawer is pulled out (e.g. with the inside visible).
@export var open_texture: Texture2D

var _closed_pos: Vector2
var _is_pulled: bool = false


func _ready() -> void:
	_closed_pos = position
	super._ready()
	_sync_drawer_visual()


func interact() -> void:
	var result := GameState.try_open_drawer(drawer_slot)
	interacted.emit(self)

	match result:
		"step_ok":
			DialogueManager.start_dialogue("kitchen_drawer_step_ok")
		"completed":
			DialogueManager.start_dialogue("kitchen_drawer_complete")
			completed.emit(self)
		"wrong_order":
			DialogueManager.start_dialogue("kitchen_drawer_wrong")
		"already_done":
			DialogueManager.start_dialogue("kitchen_drawer_already_done")

	_sync_drawer_visual()


func _on_flag_changed(flag_name: String, value: Variant) -> void:
	super._on_flag_changed(flag_name, value)
	if flag_name == "drawer_%s_open" % drawer_slot or flag_name == "drawers_stairs_built":
		_sync_drawer_visual()


func _sync_drawer_visual() -> void:
	var should_be_open := GameState.has_flag("drawer_%s_open" % drawer_slot) or GameState.has_flag("drawers_stairs_built")
	if should_be_open == _is_pulled:
		return
	_is_pulled = should_be_open
	if open_texture != null:
		sprite.texture = open_texture if should_be_open else item_texture
	var target: Vector2 = _closed_pos + (Vector2(pull_offset_x, pull_offset_y) if should_be_open else Vector2.ZERO)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target, 0.25)


func _on_state_reset() -> void:
	_is_pulled = false
	position = _closed_pos
	if open_texture != null:
		sprite.texture = item_texture
	super._on_state_reset()
