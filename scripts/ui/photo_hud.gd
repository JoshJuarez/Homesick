extends Control
class_name PhotoHud
## Lightweight pixel HUD showing collected Photo Pieces (1-5) and perceived house scale.

const TEX_SLOT := preload("res://assets/sprites/ui/photo_hud_slot.png")
const TEX_PIECE := preload("res://assets/sprites/ui/photo_hud_piece.png")

@onready var slots_row: HBoxContainer = $Panel/Margin/VBox/SlotsRow
@onready var scale_label: Label = $Panel/Margin/VBox/ScaleLabel

var _slot_rects: Array[TextureRect] = []


func _ready() -> void:
	UiKit.style_text(scale_label, 13)

	for child in slots_row.get_children():
		if child is TextureRect:
			_slot_rects.append(child)

	GameState.photo_piece_collected.connect(_on_photo_collected)
	GameState.state_reset.connect(_refresh)
	_refresh()


func _on_photo_collected(_piece_number: int, _total: int) -> void:
	_refresh()


func _refresh() -> void:
	for i in _slot_rects.size():
		var piece_num := i + 1
		var collected := GameState.has_photo_piece(piece_num)
		_slot_rects[i].texture = TEX_PIECE if collected else TEX_SLOT
		_slot_rects[i].modulate = Color.WHITE if collected else Color(0.85, 0.85, 0.9, 0.7)

	# Just the count: the house shrinking is something you see, not a number on screen.
	scale_label.text = "MEMORIES %d/5" % GameState.get_photo_piece_count()
