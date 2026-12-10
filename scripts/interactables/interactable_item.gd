extends Area2D
class_name InteractableItem
## Reusable 2D Side-View Interactable Item for Homesick.
## Drop into any room scene, set `dialogue_id` and progression flags in the Inspector,
## and players can walk up and press [E] to trigger pixel dialogue, chain puzzles, and reveals.

signal interacted(item: InteractableItem)
signal locked_attempted(item: InteractableItem)
signal completed(item: InteractableItem)

const OUTLINE_SHADER := preload("res://shaders/pixel_outline.gdshader")

@export_group("Identity")
@export var item_id: String = ""
@export var display_name: String = "Inspect"
@export var item_texture: Texture2D
@export var sprite_scale: Vector2 = Vector2(3, 3)
## Where the sprite sits relative to this node. Keep the node at the object's
## base (where it touches the floor) and move only the sprite up with this.
@export var sprite_offset: Vector2 = Vector2.ZERO
## Size/offset of the "press E" zone. (0,0) keeps the default zone.
@export var zone_size: Vector2 = Vector2.ZERO
@export var zone_offset: Vector2 = Vector2.ZERO

@export_group("Dialogue")
@export var dialogue_id: String = ""
@export var completed_dialogue_id: String = ""
@export var locked_dialogue_id: String = ""

@export_group("Progression & Chain Logic")
@export var required_flags: Array[String] = []
@export var sets_flag_on_interact: String = ""
@export var completed_check_flag: String = ""
@export var reveal_on_flag: String = ""
@export var hide_after_complete: bool = false
@export var one_shot: bool = false
@export var grants_photo_piece: int = 0

@export_group("Visuals")
@export var prompt_offset: Vector2 = Vector2(0, -52)
@export var bob_when_visible: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var prompt_container: Node2D = $PromptAnchor
@onready var prompt_label: Label = $PromptAnchor/PromptPanel/HBox/ActionLabel

var _player_in_range: bool = false
var _player_ref: Node2D = null
var _is_completed: bool = false
var _has_triggered: bool = false
var _bob_time: float = 0.0
var _sprite_base_pos: Vector2 = Vector2.ZERO
var _prompt_base_pos: Vector2 = Vector2.ZERO
var _outline_mat: ShaderMaterial
## True only while the dialogue this item started is on screen, so a completed
## item stays visible for its own dialogue but never pops back for anyone else's.
var _showing_own_dialogue: bool = false


func _ready() -> void:
	add_to_group("interactables")
	_setup_sprite_and_shader()
	_setup_prompt_ui()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameState.flag_changed.connect(_on_flag_changed)
	GameState.state_reset.connect(_on_state_reset)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)

	_refresh_visibility_from_state()


func _setup_sprite_and_shader() -> void:
	if item_texture != null:
		sprite.texture = item_texture
	sprite.scale = sprite_scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sprite_offset != Vector2.ZERO:
		sprite.position = sprite_offset
	_sprite_base_pos = sprite.position
	if zone_size != Vector2.ZERO:
		var zone := RectangleShape2D.new()
		zone.size = zone_size
		collision_shape.shape = zone
		collision_shape.position = zone_offset

	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_outline_mat.set_shader_parameter("outline_enabled", false)
	sprite.material = _outline_mat


func _setup_prompt_ui() -> void:
	prompt_container.position = prompt_offset
	_prompt_base_pos = prompt_offset
	prompt_container.visible = false

	var pixel_font := SystemFont.new()
	pixel_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pixel_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	prompt_label.add_theme_font_override("font", pixel_font)
	prompt_label.add_theme_font_size_override("font_size", 13)
	prompt_label.text = display_name


func _process(delta: float) -> void:
	if not visible:
		return

	_bob_time += delta * 3.5
	if bob_when_visible:
		sprite.position.y = _sprite_base_pos.y + roundf(sin(_bob_time) * 3.0)

	var show_highlight: bool = _player_in_range and not DialogueManager.is_active and not NoteViewer.is_open and _is_nearest_interactable() and _can_interact()
	prompt_container.visible = show_highlight
	if _outline_mat:
		_outline_mat.set_shader_parameter("outline_enabled", show_highlight)
	if show_highlight:
		prompt_container.position.y = _prompt_base_pos.y + roundf(sin(_bob_time * 1.4) * 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _player_in_range:
		return
	if DialogueManager.is_active or NoteViewer.is_open:
		return
	if not _can_interact():
		return
	if event.is_action_pressed("interact"):
		if _is_nearest_interactable():
			get_viewport().set_input_as_handled()
			interact()


func _can_interact() -> bool:
	if not reveal_on_flag.is_empty() and not GameState.has_flag(reveal_on_flag):
		return false
	if one_shot and _has_triggered:
		return false
	if hide_after_complete and _is_completed:
		return false
	return true


func _is_nearest_interactable() -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return true
	var my_dist := global_position.distance_squared_to(_player_ref.global_position)
	for other in get_tree().get_nodes_in_group("interactables"):
		if other == self or not (other is InteractableItem):
			continue
		var item := other as InteractableItem
		if not item.visible or not item._player_in_range or not item._can_interact():
			continue
		var other_dist := item.global_position.distance_squared_to(_player_ref.global_position)
		if other_dist < my_dist - 0.1:
			return false
	return true


func interact() -> void:
	if not _requirements_met():
		locked_attempted.emit(self)
		if not locked_dialogue_id.is_empty():
			DialogueManager.start_dialogue(locked_dialogue_id)
		return

	_has_triggered = true
	interacted.emit(self)

	var chosen_dialogue := _pick_dialogue_id()
	if not chosen_dialogue.is_empty():
		_showing_own_dialogue = DialogueManager.start_dialogue(chosen_dialogue)

	if not sets_flag_on_interact.is_empty():
		GameState.set_flag(sets_flag_on_interact, true)

	if grants_photo_piece > 0:
		GameState.collect_photo_piece(grants_photo_piece)

	_mark_completed_if_applicable()


func _requirements_met() -> bool:
	return GameState.has_all_flags(required_flags)


func _pick_dialogue_id() -> String:
	var flag_done := (
		(not sets_flag_on_interact.is_empty() and GameState.has_flag(sets_flag_on_interact))
		or (not completed_check_flag.is_empty() and GameState.has_flag(completed_check_flag))
	)
	if (_is_completed or flag_done) and not completed_dialogue_id.is_empty():
		return completed_dialogue_id
	return dialogue_id


func _mark_completed_if_applicable() -> void:
	if grants_photo_piece > 0 or not sets_flag_on_interact.is_empty() or one_shot:
		_is_completed = true
		completed.emit(self)
		if hide_after_complete and not _showing_own_dialogue:
			_apply_hidden_state()


func _on_dialogue_ended(_finished_id: String) -> void:
	_showing_own_dialogue = false
	_refresh_visibility_from_state()


func _on_flag_changed(_flag_name: String, _value: Variant) -> void:
	_refresh_visibility_from_state()


func _refresh_visibility_from_state() -> void:
	var revealed := reveal_on_flag.is_empty() or GameState.has_flag(reveal_on_flag)
	if grants_photo_piece > 0 and GameState.has_photo_piece(grants_photo_piece):
		_is_completed = true
	elif not sets_flag_on_interact.is_empty() and GameState.has_flag(sets_flag_on_interact):
		_is_completed = true
	elif not completed_check_flag.is_empty() and GameState.has_flag(completed_check_flag):
		_is_completed = true

	var should_hide := (not revealed) or (hide_after_complete and _is_completed and not _showing_own_dialogue)
	visible = not should_hide
	set_deferred("monitoring", not should_hide)
	if collision_shape:
		collision_shape.set_deferred("disabled", should_hide)


func _apply_hidden_state() -> void:
	visible = false
	set_deferred("monitoring", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)


func _on_state_reset() -> void:
	_is_completed = false
	_has_triggered = false
	_showing_own_dialogue = false
	_refresh_visibility_from_state()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body is CharacterBody2D:
		_player_in_range = true
		_player_ref = body


func _on_body_exited(body: Node2D) -> void:
	if body == _player_ref or body.is_in_group("player") or body is CharacterBody2D:
		_player_in_range = false
		_player_ref = null
		prompt_container.visible = false
		if _outline_mat:
			_outline_mat.set_shader_parameter("outline_enabled", false)
