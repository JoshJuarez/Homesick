extends CanvasLayer
class_name RoomHud
## Objective panel (top-left, under the photo pieces) and a mini map of the
## current room (top-right). Press M to show/hide the mini map.

const GOLD := Color(0.96, 0.8, 0.49)
const CREAM := Color(0.96, 0.92, 0.82)
const MAP_WIDTH := 230.0

var room: RoomBase
var _objective_panel: PanelContainer
var _room_label: Label
var _objective_label: Label
var _map_panel: PanelContainer
var _map: Control
var _target_node: Node2D
var _time: float = 0.0


func setup(owner_room: RoomBase) -> void:
	room = owner_room
	layer = 35
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE

	# --- Objective panel
	_objective_panel = PanelContainer.new()
	_objective_panel.position = Vector2(16, 96)
	_objective_panel.custom_minimum_size = Vector2(250, 0)
	_objective_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(_objective_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_objective_panel.add_child(box)
	var head := Label.new()
	head.text = "OBJECTIVE"
	_style_label(head, font, 13, GOLD)
	box.add_child(head)
	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.custom_minimum_size = Vector2(250, 0)
	_style_label(_objective_label, font, 16, CREAM)
	box.add_child(_objective_label)

	# --- Mini map
	_map_panel = PanelContainer.new()
	_map_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_map_panel.offset_right = -16
	_map_panel.offset_top = 16
	_map_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(_map_panel)
	var mbox := VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 6)
	_map_panel.add_child(mbox)
	_room_label = Label.new()
	_style_label(_room_label, font, 14, GOLD)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mbox.add_child(_room_label)
	_map = Control.new()
	var aspect := room.world_size.y / room.world_size.x
	_map.custom_minimum_size = Vector2(MAP_WIDTH, MAP_WIDTH * aspect)
	_map.draw.connect(_draw_map)
	mbox.add_child(_map)
	var key := Label.new()
	key.text = "[M] map"
	_style_label(key, font, 11, Color(0.7, 0.66, 0.6))
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mbox.add_child(key)
	_refresh()
	GameState.flag_changed.connect(func(_f, _v): _refresh())


func _process(delta: float) -> void:
	_time += delta
	var busy := DialogueManager.is_active or NoteViewer.is_open
	_objective_panel.visible = not busy and not _objective_label.text.is_empty()
	_map.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_M:
		_map_panel.visible = not _map_panel.visible


## Current step for this room: {"name", "text", "target"}.
func current_objective() -> Dictionary:
	var data: Dictionary = Objectives.ROOMS.get(room.name, {})
	if data.is_empty():
		return {}
	for step in data["steps"]:
		var until: Array = step["until"]
		var done := 0
		for f in until:
			if GameState.has_flag(f):
				done += 1
		if until.is_empty() or done < until.size():
			var text: String = str(step["text"]).replace("{n}", str(done)).replace("{total}", str(until.size()))
			return {"name": data["name"], "text": text, "target": _pick_target(step["targets"])}
	return {"name": data["name"], "text": "", "target": ""}


func _pick_target(targets: Array) -> String:
	for t in targets:
		if t.has("unless") and GameState.has_flag(t["unless"]):
			continue
		if t.has("if") and not GameState.has_flag(t["if"]):
			continue
		return t["node"]
	return ""


func _refresh() -> void:
	var info := current_objective()
	_room_label.text = info.get("name", "")
	_objective_label.text = info.get("text", "")
	var target_name: String = info.get("target", "")
	_target_node = null
	if not target_name.is_empty():
		_target_node = room.get_node_or_null("World/Props/" + target_name) as Node2D


func _to_map(world_pos: Vector2) -> Vector2:
	return world_pos / room.world_size * _map.size


func _draw_map() -> void:
	var size := _map.size
	# Room: floor, back wall strip, and solid furniture/walls
	_map.draw_rect(Rect2(Vector2.ZERO, size), Color(0.17, 0.15, 0.18))
	var wall_h := _to_map(Vector2(0, 280)).y
	if room.name != "Room1Yard":
		_map.draw_rect(Rect2(0, 0, size.x, wall_h), Color(0.3, 0.26, 0.3))
	for body in room.find_children("*", "StaticBody2D", true, false):
		if (body as CollisionObject2D).collision_layer & 1 == 0:
			continue
		for shape_node in body.get_children():
			var cs := shape_node as CollisionShape2D
			if cs == null or cs.disabled or not (cs.shape is RectangleShape2D):
				continue
			var r := (cs.shape as RectangleShape2D).size
			var tl := _to_map(cs.global_position - r / 2.0)
			var rr := Rect2(tl, r / room.world_size * size)
			if rr.size.x > size.x * 0.9 and rr.size.y < 6.0:
				continue
			_map.draw_rect(rr.intersection(Rect2(Vector2.ZERO, size)), Color(0.42, 0.37, 0.4))
	# Exits
	for portal in room.find_children("*", "RoomPortalInteractable", true, false):
		var p := _to_map((portal as Node2D).global_position)
		_map.draw_rect(Rect2(p - Vector2(6, 3), Vector2(12, 6)), Color(0.6, 0.45, 0.3))
	# Objective marker (pulsing)
	if _target_node and is_instance_valid(_target_node) and _target_node.is_visible_in_tree():
		var t := _to_map(_target_node.global_position)
		var pulse := 5.0 + sin(_time * 5.0) * 2.0
		_map.draw_circle(t, pulse + 3.0, Color(GOLD, 0.35))
		_map.draw_circle(t, 4.0, GOLD)
	# Player
	var pp := _to_map(room.player.global_position)
	_map.draw_circle(pp, 4.5, Color(0.1, 0.08, 0.08))
	_map.draw_circle(pp, 3.5, Color(0.55, 0.85, 1.0))
	_map.draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.42, 0.3), false, 2.0)


func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.07, 0.11, 0.85)
	s.border_color = Color(0.55, 0.42, 0.3)
	s.set_border_width_all(2)
	s.set_content_margin_all(10)
	return s


func _style_label(l: Label, font: Font, size_px: int, color: Color) -> void:
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
