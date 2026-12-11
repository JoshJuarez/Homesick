class_name UiKit
extends RefCounted
## The one place for shared UI building blocks, so every screen looks and
## behaves the same: the pixel font, labels, panel/paper styles, the LimeZu
## Modern UI pieces (journal, pause menu), and the "is something on screen
## that should freeze play?" checks.

const GOLD := Color(0.96, 0.8, 0.49)
const CREAM := Color(0.96, 0.92, 0.82)
const INK := Color(0.2, 0.15, 0.12)
const INK_SOFT := Color(0.45, 0.36, 0.28)
const PAPER := Color(0.91, 0.87, 0.77)
const WOOD_BORDER := Color(0.55, 0.42, 0.3)
const UI_DIR := "res://assets/sprites/ui/journal/"

static var _font: SystemFont


## The game's crisp monospaced font (built once, shared everywhere).
static func pixel_font() -> SystemFont:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monaco", "Monospace"])
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.hinting = TextServer.HINTING_NONE
	return _font


## Give any Label (or Button) the pixel font at a size, and a colour if one is given
## (leave it out to keep the colour set in the scene).
static func style_text(c: Control, size: int, color: Variant = null) -> void:
	c.add_theme_font_override("font", pixel_font())
	c.add_theme_font_size_override("font_size", size)
	if color is Color:
		c.add_theme_color_override("font_color", color)


static func label(text: String, size: int, color: Color, centered: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	style_text(l, size, color)
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Same font on every slot of a RichTextLabel (colour optional, as above).
static func style_rich_text(r: RichTextLabel, size: int, color: Variant = null) -> void:
	for slot in ["normal_font", "italics_font", "bold_font", "bold_italics_font"]:
		r.add_theme_font_override(slot, pixel_font())
	for slot in ["normal_font_size", "italics_font_size", "bold_font_size", "bold_italics_font_size"]:
		r.add_theme_font_size_override(slot, size)
	if color is Color:
		r.add_theme_color_override("default_color", color)


## Flat box with a border: HUD panels, hint bar, title buttons, controls list.
static func flat_box(bg: Color, border: Color = WOOD_BORDER, border_width: int = 2, margin: float = -1.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	if margin >= 0.0:
		s.set_content_margin_all(margin)
	return s


## Cream paper with a brown edge: notes and journal pages.
static func paper_box(border_width: int = 3, margin: float = 20.0) -> StyleBoxFlat:
	return flat_box(PAPER, WOOD_BORDER, border_width, margin)


# --- LimeZu Modern UI pieces --------------------------------------------------

static func ui_tex(name: String) -> Texture2D:
	return load(UI_DIR + name + ".png")


## Nine-patch style from one of the cut UI pieces (3x pixels).
static func nine(name: String, margin: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = ui_tex(name)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(margin + 4)
	return sb


## Wooden button: highlighted (light page, dark ink) or not (tan, cream text).
static func style_wood_button(b: Button, on: bool, side_margin: float = -1.0) -> void:
	var sb := nine("tab_on" if on else "tab_off", 9)
	if side_margin >= 0.0:
		sb.content_margin_left = side_margin
		sb.content_margin_right = side_margin
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, sb)
	var col := INK if on else CREAM
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(s, col)


## Full-screen root for an overlay: dim background + a centred container.
static func overlay_root(parent: Node) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.04, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	return [root, center]


# --- "Is something on screen?" -----------------------------------------------

## The room the player is in, or null on the title / end screens.
static func current_room(tree: SceneTree) -> RoomBase:
	return tree.current_scene as RoomBase


## A dialogue line or a note close-up is showing (play is frozen, prompts hide).
static func reading() -> bool:
	return DialogueManager.is_active or NoteViewer.is_open


## Any overlay at all: reading, the journal or the pause menu.
static func any_overlay() -> bool:
	return reading() or Journal.is_open or PauseMenu.is_open
