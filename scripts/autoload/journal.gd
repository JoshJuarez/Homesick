extends CanvasLayer
## Journal: press J in any room to see every note picked up and every line of dialogue so far.
## Two tabs: "Notes" (list on the left, the note on paper on the right) and "Dialogue" (the full log,
## grouped by room). The game is paused while it is open. Art: LimeZu Modern UI (Style 1).
## Entries come from GameState.journal_notes / GameState.dialogue_log.

const SPEAKER_COLORS := {
	"Boy": "#3d6aa8",
	"Doctor": "#3c7d4a",
	"Memory": "#a8742a",
}

var is_open: bool = false

var _root: Control
var _tab := 0                       # 0 = notes, 1 = dialogue
var _selected := 0
var _tab_buttons: Array[Button] = []
var _notes_page: Control
var _dialogue_page: Control
var _note_list: VBoxContainer
var _note_scroll: ScrollContainer
var _note_title: Label
var _note_room: Label
var _note_image: TextureRect
var _note_body: RichTextLabel
var _note_thought: Label
var _note_empty: Label
var _log: RichTextLabel
var _toast: Control
var _toast_tween: Tween


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_build_toast()
	_root.visible = false
	GameState.journal_note_added.connect(_on_note_added)


# ---------------------------------------------------------------- open / close

## Only in a room, with nothing else on screen, and not during the ending.
func can_open() -> bool:
	var room := UiKit.current_room(get_tree())
	if room == null or UiKit.any_overlay():
		return false
	return not (room.player and room.player.cutscene_locked)


func open(tab: int = -1) -> void:
	if is_open:
		return
	if tab >= 0:
		_tab = tab
	is_open = true
	_selected = max(0, GameState.journal_notes.size() - 1)   # newest note first in view
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)
	get_tree().paused = true
	if _toast_tween:
		_toast_tween.kill()
	_toast.visible = false
	AudioManager.play_sfx("paper")
	_refresh()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_open:
		if key and key.pressed and not key.echo and key.keycode == KEY_J and can_open():
			get_viewport().set_input_as_handled()
			open()
		return
	# Everything goes to the journal while it is open.
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		return   # let the buttons / scroll wheel handle the mouse
	get_viewport().set_input_as_handled()
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_J, KEY_ESCAPE:
			close()
		KEY_Q, KEY_LEFT:
			_set_tab(0)
		KEY_E, KEY_RIGHT:
			_set_tab(1)
		KEY_TAB:
			_set_tab(1 - _tab)
		KEY_W, KEY_UP:
			_move(-1)
		KEY_S, KEY_DOWN:
			_move(1)


func _move(dir: int) -> void:
	if _tab == 0:
		var n := GameState.journal_notes.size()
		if n == 0:
			return
		_selected = clampi(_selected + dir, 0, n - 1)
		_refresh_notes()
	else:
		var bar := _log.get_v_scroll_bar()
		bar.value += dir * 60.0


func _set_tab(t: int) -> void:
	if t == _tab:
		return
	_tab = t
	AudioManager.play_sfx("paper")
	_refresh()


# ---------------------------------------------------------------- content

func _refresh() -> void:
	for i in _tab_buttons.size():
		_style_tab(_tab_buttons[i], i == _tab)
	_tab_buttons[0].text = "  Notes (%d)" % GameState.journal_notes.size()
	_notes_page.visible = _tab == 0
	_dialogue_page.visible = _tab == 1
	if _tab == 0:
		_refresh_notes()
	else:
		_refresh_log()


func _refresh_notes() -> void:
	for c in _note_list.get_children():
		c.queue_free()
	var notes: Array = GameState.journal_notes
	_note_empty.visible = notes.is_empty()
	_note_title.get_parent().visible = not notes.is_empty()
	if notes.is_empty():
		return
	_selected = clampi(_selected, 0, notes.size() - 1)
	for i in notes.size():
		var b := Button.new()
		b.text = str(notes[i]["title"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(0, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", UiKit.pixel_font())
		b.add_theme_font_size_override("font_size", 15)
		_style_entry(b, i == _selected)
		b.pressed.connect(func(): _selected = i; _refresh_notes())
		_note_list.add_child(b)
	var note: Dictionary = notes[_selected]
	_note_title.text = str(note["title"])
	var room := str(note.get("room", ""))
	_note_room.text = ("Found in: " + room) if not room.is_empty() else ""
	_note_body.text = str(note["body"])
	_note_body.visible = not str(note["body"]).is_empty()
	var img_path := str(note.get("image", ""))
	_note_image.texture = load(img_path) if not img_path.is_empty() and ResourceLoader.exists(img_path) else null
	_note_image.visible = _note_image.texture != null
	_note_thought.text = str(note.get("thought", ""))
	_note_thought.visible = not _note_thought.text.is_empty()
	# keep the selected entry in view
	await get_tree().process_frame
	if _selected < _note_list.get_child_count():
		_note_scroll.ensure_control_visible(_note_list.get_child(_selected))


func _refresh_log() -> void:
	var out := ""
	var last_room := "<start>"
	for e in GameState.dialogue_log:
		var room := str(e["room"])
		if room != last_room:
			if last_room != "<start>":
				out += "\n"
			out += "[center][color=#8a5a2b]-  %s  -[/color][/center]\n" % (room if not room.is_empty() else "...")
			last_room = room
		var text := _clean(str(e["text"]))
		if e.get("choice", false):
			out += "[indent][color=#7a6a58]> %s[/color][/indent]\n" % text
		elif str(e["speaker"]).is_empty():
			out += "[color=#6b5d4f][i]%s[/i][/color]\n" % text
		else:
			var sp := str(e["speaker"])
			out += "[b][color=%s]%s:[/color][/b] %s\n" % [SPEAKER_COLORS.get(sp, "#5a4636"), sp.to_upper(), text]
	if out.is_empty():
		out = "[center][color=#7a6a58][i]Nothing yet. Talk to people and look around.[/i][/color][/center]"
	_log.text = out
	await get_tree().process_frame
	_log.scroll_to_line(_log.get_line_count())


## Drop animated text effects ([shake], [wave]...) so the log reads calmly; keep italics/bold.
func _clean(s: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?(shake|wave|tornado|rainbow|fade|pulse|color|font_size|speed|pause)[^\\]]*\\]")
	return re.sub(s, "", true)


func _on_note_added(entry: Dictionary) -> void:
	_show_toast(str(entry["title"]))


# ---------------------------------------------------------------- building

func _style_tab(b: Button, on: bool) -> void:
	UiKit.style_wood_button(b, on, 17)
	var icon_name := ("icon_mail" if b == _tab_buttons[0] else "icon_list") + ("_on" if on else "")
	b.icon = UiKit.ui_tex(icon_name)


## A note in the list: wooden button, lighter page on hover.
func _style_entry(b: Button, on: bool) -> void:
	UiKit.style_wood_button(b, on, 14)
	if not on:
		var hover := UiKit.nine("entry_on", 9)
		hover.content_margin_left = 14
		hover.content_margin_right = 14
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_color_override("font_hover_color", UiKit.INK)


func _build() -> void:
	var parts := UiKit.overlay_root(self)
	_root = parts[0]
	var center: CenterContainer = parts[1]

	# Wooden window
	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(980, 600)
	var frame := UiKit.nine("frame_wood", 24)
	frame.set_content_margin_all(30)
	window.add_theme_stylebox_override("panel", frame)
	center.add_child(window)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	window.add_child(col)

	# Header row 1: "JOURNAL" banner centred on the window, close button on the right
	var header := Control.new()
	header.custom_minimum_size = Vector2(0, 70)
	col.add_child(header)

	var banner_center := CenterContainer.new()
	banner_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	header.add_child(banner_center)
	var banner := PanelContainer.new()
	banner.custom_minimum_size = Vector2(300, 0)
	# banner art: thick beam on top, plank below, posts on the sides (3x pixels)
	var bsb := StyleBoxTexture.new()
	bsb.texture = UiKit.ui_tex("banner")
	bsb.texture_margin_left = 27
	bsb.texture_margin_right = 27
	bsb.texture_margin_top = 18
	bsb.texture_margin_bottom = 9
	bsb.content_margin_left = 40
	bsb.content_margin_right = 40
	bsb.content_margin_top = 20
	bsb.content_margin_bottom = 10
	banner.add_theme_stylebox_override("panel", bsb)
	banner_center.add_child(banner)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	banner.add_child(title_row)
	var book := TextureRect.new()
	book.texture = UiKit.ui_tex("book")
	book.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	book.custom_minimum_size = Vector2(32, 36)
	book.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(book)
	var t := UiKit.label("JOURNAL", 24, UiKit.INK)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(t)

	var close_btn := TextureButton.new()
	close_btn.texture_normal = UiKit.ui_tex("icon_close")
	close_btn.texture_hover = UiKit.ui_tex("icon_close_hover")
	close_btn.anchor_left = 1.0
	close_btn.anchor_right = 1.0
	close_btn.anchor_top = 0.5
	close_btn.anchor_bottom = 0.5
	close_btn.offset_left = -48
	close_btn.offset_top = -24
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	# Header row 2: the two tabs, centred
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	col.add_child(tabs)
	for i in 2:
		var b := Button.new()
		b.text = "  Notes" if i == 0 else "  Dialogue"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(210, 50)
		b.add_theme_font_override("font", UiKit.pixel_font())
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(_set_tab.bind(i))
		_tab_buttons.append(b)
		tabs.add_child(b)

	# Page area
	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.custom_minimum_size = Vector2(0, 340)
	col.add_child(pages)

	# --- Notes tab: list + paper
	_notes_page = HBoxContainer.new()
	_notes_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_notes_page.add_theme_constant_override("separation", 16)
	pages.add_child(_notes_page)

	_note_scroll = ScrollContainer.new()
	_note_scroll.custom_minimum_size = Vector2(300, 0)
	_note_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_notes_page.add_child(_note_scroll)
	_note_list = VBoxContainer.new()
	_note_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_list.add_theme_constant_override("separation", 6)
	_note_scroll.add_child(_note_list)

	var paper := PanelContainer.new()
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var psb := UiKit.paper_box()
	paper.add_theme_stylebox_override("panel", psb)
	_notes_page.add_child(paper)

	var paper_stack := Control.new()
	paper.add_child(paper_stack)
	_note_empty = UiKit.label("No notes yet.\nLook for glowing yellow papers.", 17, UiKit.INK_SOFT)
	_note_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	paper_stack.add_child(_note_empty)

	var nscroll := ScrollContainer.new()
	nscroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	nscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper_stack.add_child(nscroll)
	var nbox := VBoxContainer.new()
	nbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nbox.add_theme_constant_override("separation", 10)
	nscroll.add_child(nbox)
	_note_title = UiKit.label("", 22, UiKit.INK)
	_note_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nbox.add_child(_note_title)
	_note_room = UiKit.label("", 13, UiKit.INK_SOFT)
	_note_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nbox.add_child(_note_room)
	_note_image = TextureRect.new()
	_note_image.custom_minimum_size = Vector2(0, 200)
	_note_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_note_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_note_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	nbox.add_child(_note_image)
	_note_body = RichTextLabel.new()
	_note_body.bbcode_enabled = true
	_note_body.fit_content = true
	_note_body.scroll_active = false
	_note_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_rich_text(_note_body, 17, UiKit.INK)
	nbox.add_child(_note_body)
	_note_thought = UiKit.label("", 16, Color(0.3, 0.36, 0.5))
	_note_thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nbox.add_child(_note_thought)

	# --- Dialogue tab: one long log on paper
	_dialogue_page = PanelContainer.new()
	_dialogue_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue_page.add_theme_stylebox_override("panel", psb)
	pages.add_child(_dialogue_page)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_active = true
	_log.scroll_following = false
	UiKit.style_rich_text(_log, 16, UiKit.INK)
	_log.add_theme_constant_override("line_separation", 6)
	_dialogue_page.add_child(_log)

	# Footer key hints
	var hint := UiKit.label("[Q]/[E] switch tab     [W]/[S] scroll     [J]/[Esc] close", 14, UiKit.INK_SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)


## Small "added to journal" pop-up in the bottom-right when a new note is read.
func _build_toast() -> void:
	_toast = PanelContainer.new()
	var sb := UiKit.nine("tab_off", 9)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	_toast.add_theme_stylebox_override("panel", sb)
	_toast.anchor_left = 1.0
	_toast.anchor_right = 1.0
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.offset_right = -24
	_toast.offset_bottom = -24
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_toast.add_child(row)
	var book := TextureRect.new()
	book.texture = UiKit.ui_tex("book")
	book.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(book)
	var l := UiKit.label("Added to journal  [J]", 15, UiKit.CREAM)
	l.name = "Text"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	_toast.visible = false


func _show_toast(_title: String) -> void:
	_toast.visible = true
	_toast.modulate.a = 0.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(func(): _toast.visible = false)
