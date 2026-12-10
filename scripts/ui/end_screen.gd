extends MenuScreen
## End screen: closes the story, credits the team, and counts optional keepsakes.

const KEEPSAKES := ["visitorlog", "invitation", "papanote", "grocerylist", "knittingpattern"]
const CREDITS := "Made by  Joshua Juarez  ·  Jarif  ·  Farhan"


func _ready() -> void:
	var col := _build_base("THE END", "Momma. Papa. Grandma. Grandpa.  I remember now.")
	var found := 0
	for k in KEEPSAKES:
		if GameState.has_flag("keepsake_%s" % k):
			found += 1
	col.add_child(_label("Memories recovered: %d / 5        Keepsakes found: %d / %d" % [GameState.get_photo_piece_count(), found, KEEPSAKES.size()], 18, CREAM))
	col.add_child(_label(CREDITS, 18, GOLD))
	_add_button("Play again", func(): _go("res://scenes/ui/title_screen.tscn"))
	_add_button("Quit", func(): get_tree().quit())
	AudioManager.play_music("ending")
