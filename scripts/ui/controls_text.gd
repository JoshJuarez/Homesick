class_name ControlsText
extends RefCounted
## The one list of controls, shown on the title screen and in the pause menu.
## Change keys here (and in the README's Controls line) so every screen agrees.

const LINES := [
	["Move", "W A S D / Arrow keys"],
	["Look / pick up / read", "E"],
	["Continue talking", "E / Space / Enter"],
	["Choose an answer", "W / S, then E"],
	["Push heavy things", "walk into them"],
	["Climb down / crawl out", "just move"],
	["Journal", "J   (Q / E: switch tab)"],
	["Map on / off", "M"],
	["Pause", "Esc"],
]


## Two aligned columns (the game font is monospaced).
static func as_text() -> String:
	var width := 0
	for l in LINES:
		width = maxi(width, str(l[0]).length())
	var out: PackedStringArray = []
	for l in LINES:
		out.append("%s   %s" % [str(l[0]).rpad(width), l[1]])
	return "\n".join(out)
