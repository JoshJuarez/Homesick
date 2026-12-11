class_name Objectives
extends RefCounted
## Per-room objective steps, shown in order until each one's flags are all set.
## Edit the text here to tweak what the player is told.
##   text:    objective line; "{n}/{total}" counts finished `until` flags
##   until:   flags that complete this step (empty = never; e.g. "leave the room")
##   targets: where the mini map marker points. First entry that isn't already
##            done ("unless" flag) and whose "if" flag (optional) is set wins.
##   hint_after: (optional) the green glow / map dot for this step stays hidden until
##            this flag is set (the player has looked at the obstacle), or until
##            HINT_FALLBACK_SECONDS pass without progress, so the puzzle is found, not handed over.

const HINT_FALLBACK_SECONDS := 45.0

const ROOMS := {
	"Room0Hospital": {
		"name": "Hospital  -  Room 214",
		"steps": [
			{"text": "Read the chart at the foot of the bed", "until": ["prologue_chart_checked"], "targets": [{"node": "MedicalChart"}]},
			{"text": "Find a way out. Go home.", "until": [], "targets": [{"node": "HospitalDoor"}]},
		],
	},
	"Room1Yard": {
		"name": "The Yard",
		"steps": [
			{"text": "The gate latch is too high. Find something to stand on.", "until": ["bucket_pushed"], "targets": [{"node": "Bucket"}]},
			{"text": "Climb up and open the gate latch", "until": ["gate_unlocked"], "targets": [{"node": "GateLatch"}]},
			{"text": "Search the old shed", "until": ["shed_opened"], "targets": [{"node": "ShedDoor"}]},
			{"text": "Take what you found in the shed ({n}/{total})", "until": ["has_house_key", "photo_1_collected"], "targets": [{"node": "HouseKey", "unless": "has_house_key"}, {"node": "PhotoPiece1", "unless": "photo_1_collected"}]},
			{"text": "Unlock the front door and go inside", "until": [], "targets": [{"node": "FrontDoor"}]},
		],
	},
	"Room2Living": {
		"name": "Living Room",
		"steps": [
			{"text": "Something glints on the high shelf, far above your head.", "until": ["recliner_placed"], "hint_after": "seen_high_shelf", "targets": [{"node": "Recliner"}]},
			{"text": "Climb onto the armchair", "until": ["recliner_climbed"], "targets": [{"node": "Recliner"}]},
			{"text": "Find what's left of someone in this room ({n}/{total})", "until": ["found_dad_shoes", "found_dad_coat", "found_dad_briefcase"], "targets": [{"node": "WorkShoes", "unless": "found_dad_shoes"}, {"node": "HangingCoat", "unless": "found_dad_coat"}, {"node": "TallCouch", "unless": "couch_crawled"}, {"node": "Briefcase", "unless": "found_dad_briefcase"}]},
			{"text": "Reach the high shelf", "until": ["photo_2_collected"], "targets": [{"node": "HighShelf"}]},
			{"text": "Go through to the kitchen", "until": [], "targets": [{"node": "KitchenDoor"}]},
		],
	},
	"Room3Kitchen": {
		"name": "Kitchen",
		"steps": [
			{"text": "Her things hang high on the wall, out of reach. Find a way up.", "until": ["drawers_stairs_built"], "hint_after": "seen_high_counter", "targets": [{"node": "DrawerBottom", "unless": "drawer_bottom_open"}, {"node": "DrawerMiddle", "unless": "drawer_middle_open"}, {"node": "DrawerTop"}]},
			{"text": "Find what's left of someone in this room ({n}/{total})", "until": ["found_mom_apron", "found_mom_lunchbox", "found_mom_recipes"], "targets": [{"node": "ApronHook", "unless": "found_mom_apron"}, {"node": "Lunchbox", "unless": "found_mom_lunchbox"}, {"node": "RecipeCards", "unless": "found_mom_recipes"}]},
			{"text": "Take the photo piece from high on the wall", "until": ["photo_3_collected"], "targets": [{"node": "PhotoPiece3"}]},
			{"text": "Head upstairs", "until": [], "targets": [{"node": "StairsDoor"}]},
		],
	},
	"Room4Grandparents": {
		"name": "Upstairs Bedroom",
		"steps": [
			{"text": "Look around... maybe from a lower angle", "until": ["hid_under_bed"], "targets": [{"node": "GrandparentsBed"}]},
			{"text": "The wardrobe is jammed. Everything here stopped at once.", "until": ["clock_set"], "targets": [{"node": "OldClock"}]},
			{"text": "Squeeze through the gap in the wardrobe", "until": ["closet_gap_cleared"], "targets": [{"node": "ClosetGap"}]},
			{"text": "Pick up the photo piece", "until": ["photo_4_collected"], "targets": [{"node": "PhotoPiece4"}]},
			{"text": "Go to the last room at the end of the hall", "until": [], "targets": [{"node": "HallDoor"}]},
		],
	},
	"Room5Bedroom": {
		"name": "The Last Room",
		"steps": [
			{"text": "Put the toys back where they belong ({n}/{total})", "until": ["placed_toy_car", "placed_plush_bear"], "targets": [{"node": "ToyShelf", "if": "carry_toy_car"}, {"node": "KidBed", "if": "carry_plush_bear"}, {"node": "ToyCar", "unless": "found_toy_car"}, {"node": "PlushBear", "unless": "found_plush_bear"}]},
			{"text": "Look at the drawing on the wall", "until": ["found_drawing"], "targets": [{"node": "BirthdayDrawing"}]},
			{"text": "Take the last photo piece", "until": ["photo_5_collected"], "targets": [{"node": "PhotoPiece5"}]},
		],
	},
}

