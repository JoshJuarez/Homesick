extends InteractableItem
class_name PlaceSpot
## Where a carried object belongs (e.g. the toy car goes back on the toy shelf).
## Pick the object up first (it sets `carry_flag`), then press E here to put it back.

@export_group("Placing")
@export var carry_flag: String = ""
@export var placed_flag: String = ""
@export var placed_texture: Texture2D
@export var placed_offset: Vector2 = Vector2(0, -30)
@export var placed_scale: Vector2 = Vector2(4, 4)
@export var empty_text: String = "Something used to sit here."
@export var placed_text: String = "There. Right where it belongs."

var _placed_sprite: Sprite2D


func _ready() -> void:
	super._ready()
	_placed_sprite = Sprite2D.new()
	_placed_sprite.texture = placed_texture
	_placed_sprite.position = placed_offset
	_placed_sprite.scale = placed_scale
	_placed_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_placed_sprite)
	_placed_sprite.visible = GameState.has_flag(placed_flag)


func interact() -> void:
	interacted.emit(self)
	if GameState.has_flag(placed_flag):
		DialogueManager.start_inline_dialogue("place_spot_done", [_line(placed_text)])
		return
	if GameState.has_flag(carry_flag):
		GameState.set_flag(carry_flag, false)
		GameState.set_flag(placed_flag, true)
		_placed_sprite.visible = true
		_placed_sprite.scale = placed_scale * 1.3
		create_tween().tween_property(_placed_sprite, "scale", placed_scale, 0.2).set_trans(Tween.TRANS_BACK)
		AudioManager.play_sfx("place")
		DialogueManager.start_inline_dialogue("place_spot_placed", [_line(placed_text)])
		completed.emit(self)
	else:
		DialogueManager.start_inline_dialogue("place_spot_empty", [_line(empty_text)])


func _line(text: String) -> Dictionary:
	return {"speaker": "Boy", "portrait": "boy", "text": text}


func _on_state_reset() -> void:
	super._on_state_reset()
	if _placed_sprite:
		_placed_sprite.visible = false
