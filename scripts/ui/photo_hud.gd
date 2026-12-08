extends Control
class_name PhotoHud
## Lightweight pixel HUD showing collected Photo Pieces (1-5) and perceived house scale.

const TEX_SLOT := preload("res://assets/sprites/ui/photo_hud_slot.png")
const TEX_PIECE := preload("res://assets/sprites/ui/photo_hud_piece.png")

@onready var slots_row: HBoxContainer = $Panel/Margin/VBox/SlotsRow
@onready var scale_label: Label = $Panel/Margin/VBox/ScaleLabel

var _slot_rects: Array[TextureRect] = []


func _ready() -> void:
	var pixel_font := SystemFont.new()
	pixel_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pixel_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	scale_label.add_theme_font_override("font", pixel_font)
	scale_label.add_theme_font_size_override("font_size", 13)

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

	var count := GameState.get_photo_piece_count()
	var scale_mult := GameState.get_house_scale_multiplier()
	scale_label.text = "MEMORIES %d/5  |  SCALE %.1fx" % [count, scale_mult]
