extends CanvasLayer
class_name RoomHud
## Objective panel (top-left, under the photo pieces) and a mini map of the
## current room (top-right). Press M to show/hide the mini map.

const GOLD := UiKit.GOLD
const CREAM := UiKit.CREAM
const MAP_WIDTH := 230.0
## Normal opacity of the corner panels, and how faint they get when the
## player walks underneath them (so you can see what's behind).
const MAP_ALPHA := 0.6
const OBJECTIVE_ALPHA := 0.85
const UNDER_ALPHA := 0.15

var room: RoomBase
var _objective_panel: PanelContainer
var _room_label: Label
var _objective_label: Label
var _map_panel: PanelContainer
var _map: Control
var _target_node: Node2D
## Names of every prop the current objective still needs (they glow green).
var _objective_targets: Dictionary = {}
var _time: float = 0.0
## Which objective step we're on and when it started (for the delayed glow hint).
var _step_index: int = -1
var _step_started: float = 0.0
var _hint_waiting: bool = false


func setup(owner_room: RoomBase) -> void:
	room = owner_room
	layer = 35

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
	UiKit.style_text(head, 13, GOLD)
	box.add_child(head)
	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.custom_minimum_size = Vector2(250, 0)
	UiKit.style_text(_objective_label, 16, CREAM)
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
	UiKit.style_text(_room_label, 14, GOLD)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mbox.add_child(_room_label)
	_map = Control.new()
	var aspect := room.world_size.y / room.world_size.x
	_map.custom_minimum_size = Vector2(MAP_WIDTH, MAP_WIDTH * aspect)
	_map.draw.connect(_draw_map)
	mbox.add_child(_map)
	var key := Label.new()
	key.text = "[J] journal   [M] map"
	UiKit.style_text(key, 11, Color(0.7, 0.66, 0.6))
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mbox.add_child(key)
	_map_panel.modulate.a = MAP_ALPHA
	_objective_panel.modulate.a = OBJECTIVE_ALPHA
	_refresh()
	GameState.flag_changed.connect(func(_f, _v): _refresh())


func _process(delta: float) -> void:
	_time += delta
	var busy := UiKit.reading()
	_objective_panel.visible = not busy and not _objective_label.text.is_empty()
	_fade_if_covering(_map_panel, MAP_ALPHA, delta)
	_fade_if_covering(_objective_panel, OBJECTIVE_ALPHA, delta)
	if _hint_waiting and _time - _step_started >= Objectives.HINT_FALLBACK_SECONDS:
		_refresh()
	_map.queue_redraw()


## Fade a corner panel almost away while the player is in that corner of the
## screen: under it, or below it where the prompts / doors / wall items he's
## heading for would be hidden behind it.
func _fade_if_covering(panel: Control, normal_alpha: float, delta: float) -> void:
	var screen := room.player.get_global_transform_with_canvas().origin
	var r := panel.get_global_rect()
	var covering := screen.x > r.position.x - 120.0 and screen.x < r.end.x + 120.0 and screen.y < r.end.y + 420.0
	var target := UNDER_ALPHA if covering else normal_alpha
	panel.modulate.a = move_toward(panel.modulate.a, target, delta * 4.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_M:
		_map_panel.visible = not _map_panel.visible


## Current step for this room: {"name", "text", "target"}.
func current_objective() -> Dictionary:
	var data: Dictionary = Objectives.ROOMS.get(room.name, {})
	if data.is_empty():
		return {}
	var steps: Array = data["steps"]
	for i in steps.size():
		var step: Dictionary = steps[i]
		var until: Array = step["until"]
		var done := 0
		for f in until:
			if GameState.has_flag(f):
				done += 1
		if until.is_empty() or done < until.size():
			var text: String = str(step["text"]).replace("{n}", str(done)).replace("{total}", str(until.size()))
			if i != _step_index:
				_step_index = i
				_step_started = _time
			# Hold back the green glow until the player has found the problem themselves.
			_hint_waiting = step.has("hint_after") and not GameState.has_flag(step["hint_after"]) \
				and _time - _step_started < Objectives.HINT_FALLBACK_SECONDS
			if _hint_waiting:
				return {"name": data["name"], "text": text, "target": "", "targets": []}
			return {"name": data["name"], "text": text, "target": _pick_target(step["targets"]), "targets": _open_targets(step["targets"])}
	return {"name": data["name"], "text": "", "target": ""}


## Every target of a step that still applies: not already done ("unless"),
## and switched on ("if", optional).
func _open_targets(targets: Array) -> Array:
	var out: Array = []
	for t in targets:
		if t.has("unless") and GameState.has_flag(t["unless"]):
			continue
		if t.has("if") and not GameState.has_flag(t["if"]):
			continue
		out.append(t["node"])
	return out


## True if this prop is something the current objective still needs.
func is_objective_target(node: Node) -> bool:
	if _objective_targets.has(node.name):
		return true
	# e.g. the bucket / armchair: the objective names the push block, the glow is on its Interact child
	var parent := node.get_parent()
	return parent != null and String(node.name) == "Interact" and _objective_targets.has(parent.name)


## The main target for the big map dot: the first one that still applies.
func _pick_target(targets: Array) -> String:
	var open := _open_targets(targets)
	return open[0] if not open.is_empty() else ""


func _refresh() -> void:
	var info := current_objective()
	_room_label.text = info.get("name", "")
	_objective_label.text = info.get("text", "")
	_objective_targets.clear()
	for n in info.get("targets", []):
		_objective_targets[n] = true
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
	# Everything that is glowing in the room shows up in the same colour on the map:
	# yellow = unread note, cyan = memory (photo piece), green = needed for the objective.
	for item in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(item) or not item.is_visible_in_tree() or not room.is_ancestor_of(item):
			continue
		var c: Color = item.current_glow_color() if item.has_method("current_glow_color") else Color(0, 0, 0, 0)
		if c.a <= 0.0:
			continue
		if item.has_method("hidden_on_map") and item.hidden_on_map():
			continue
		var p := _to_map(item.global_position)
		var big := item == _target_node
		var pulse := (5.0 if big else 3.0) + sin(_time * 5.0) * (2.0 if big else 1.0)
		_map.draw_circle(p, pulse + 2.0, Color(c, 0.35))
		_map.draw_circle(p, 3.5 if big else 2.5, c)
	# Player
	var pp := _to_map(room.player.global_position)
	_map.draw_circle(pp, 4.5, Color(0.1, 0.08, 0.08))
	_map.draw_circle(pp, 3.5, Color(1, 1, 1))
	_map.draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.42, 0.3), false, 2.0)


func _panel_style() -> StyleBoxFlat:
	return UiKit.flat_box(Color(0.09, 0.07, 0.11, 0.75), UiKit.WOOD_BORDER, 2, 10)
