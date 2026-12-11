class_name StoryDialogue
extends RefCounted
## Complete dialogue database for Homesick (Prologue, Rooms 1-5, and Ending).
##
## Each dialogue entry is an Array of line Dictionaries:
##   speaker: String ("Boy", "Doctor", "Memory", or "" for narration)
##   portrait: String ("boy", "boy_bandaged", "doctor", "memory", or "")
##   text: String (supports Godot RichTextLabel BBCode)
##   choices: Array[Dictionary] (optional: {"label": String, "next": String, "set_flag": ..., "action": ...})
##   set_flag: String or Dictionary (optional)
##   collect_photo: int (optional 1..5)
##   unlock_room: String (optional)
##   action: String (optional custom event emitted via DialogueManager.dialogue_action)

const DIALOGUES: Dictionary = {
	# =========================================================================
	# PROLOGUE: THE HOSPITAL
	# =========================================================================
	"prologue_intro": [
		{
			"speaker": "",
			"portrait": "",
			"text": "[i]White ceiling tiles swim above you. Everything sounds like it's underwater.[/i]",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "My head... [shake rate=12 level=4]it stings[/shake]. What are all these bandages?",
		},
		{
			"speaker": "Doctor",
			"portrait": "doctor",
			"text": "Easy—don't try to sit up too fast! You're awake... Nurse, get the chart!",
		},
		{
			"speaker": "Doctor",
			"portrait": "doctor",
			"text": "You suffered a severe head injury. You've been in a coma for a very long time.",
		},
		{
			"speaker": "Doctor",
			"portrait": "doctor",
			"text": "Listen, there's something else we need to tell you about the night of—",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "[color=#a6b6c8](His voice fades into static. A heavy ache pulls at my chest.)[/color]",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "I can't stay here. I want to go home. [color=#f4cc7c]I have to go home.[/color]",
			"set_flag": "prologue_awake",
		},
	],

	"prologue_bed": [
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "The sheets are stiff and cold. Why does my chest hurt worse than my head?",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "I need to find the exit and get back home.",
		},
	],

	"prologue_chart": [
		{
			"speaker": "",
			"portrait": "",
			"text": "A chart rests at the foot of the bed. Most of the ink looks smudged to your eyes...",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "[i]'...severe cranial trauma... prolonged coma...'[/i] There's a page beneath it, smeared with something dark.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "Never mind. Nothing here matters except getting home.",
			"set_flag": "prologue_chart_checked",
		},
	],

	"prologue_door": [
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "The hallway outside is quiet. Nobody's watching the door.",
			"choices": [
				{
					"label": "Slip out and go home",
					"next": "prologue_leave",
				},
				{
					"label": "Look around the room first",
					"next": "",
				},
			],
		},
	],

	"prologue_leave": [
		{
			"speaker": "Boy",
			"portrait": "boy_bandaged",
			"text": "Hold on... I'm coming home.",
			"set_flag": "prologue_complete",
			"action": "enter_room",
			"payload": "room_1_yard",
		},
	],

	# =========================================================================
	# ROOM 1: THE YARD
	# =========================================================================
	"room1_intro": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I'm home... but something doesn't feel right.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Like something's missing. Or... someone?",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Why is the hedge towering over me? Even the grass reaches up to my knees...",
			"set_flag": "room1_intro_seen",
		},
	],

	"yard_fence": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The hedge stretches up like a wall of leaves. How did this yard get so huge?",
		},
	],

	"yard_bucket": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A wooden bucket sitting on the dirt path. It's heavy, but I might be able to shove it.",
			"choices": [
				{
					"label": "Push the bucket over to the gate latch",
					"next": "yard_bucket_pushed",
				},
				{
					"label": "Leave it where it is",
					"next": "",
				},
			],
		},
	],

	"yard_bucket_pushed": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Hnnngh... There! Right beneath the high gate latch. Now I have something to stand on.",
			"set_flag": "bucket_pushed",
			"action": "move_bucket_to_gate",
		},
	],

	"yard_bucket_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The bucket is wedged steady under the latch. I can climb up on it to reach.",
		},
	],

	"yard_latch_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The metal gate latch is way out of reach above my head.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "If only I had something sturdy in the yard to stand on...",
		},
	],

	"yard_latch_reach": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Stepping onto the bucket... I can just reach the iron latch!",
		},
		{
			"speaker": "",
			"portrait": "",
			"text": "[color=#f4cc7c]*CLACK!*[/color] The gate swings open toward the old tool shed.",
			"set_flag": "gate_unlocked",
			"action": "unlock_shed",
		},
	],

	"yard_latch_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The gate's already unlatched. The path to the shed is open.",
		},
	],

	"yard_shed_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The tool shed sits behind the tall hedge. I need to unlatch the gate first.",
		},
	],

	"yard_shed_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I push open the creaking shed door. Dust floats in a thin strip of light.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Look! Something glints by the old crates—and there's a torn scrap of paper in the grass!",
			"set_flag": "shed_opened",
			"action": "reveal_yard_key_and_photo",
		},
	],

	"yard_shed_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Just cobwebs and rusted garden tools left inside the shed.",
		},
	],

	"yard_house_key": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A heavy silver house key. Why does it feel twice as big as it should in my hand?",
			"set_flag": "has_house_key",
		},
	],

	"photo_piece_1": [
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[color=#f4cc7c]You pick up Photo Piece #1.[/color] Sunlight over green grass... and the corner of a colorful banner.",
			"collect_photo": 1,
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Wait... for a second, the hedge didn't look quite as tall.",
		},
	],

	"yard_front_door_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The front door is locked tight. Even the doorknob sits way up at eye level.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I need to find the house key first.",
		},
	],

	"yard_front_door_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The silver key turns in the lock. The front door creaks inward into darkness.",
			"action": "enter_room",
			"payload": "room_2_living",
		},
	],

	# =========================================================================
	# ROOM 2: THE LIVING ROOM (DAD)
	# =========================================================================
	"room2_intro": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Everything inside is dark and blurry... like the light itself broke.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Thick shadows stain the walls. Broken glass crunches under my shoes, and the couch looks like a mountain.",
			"set_flag": "room2_intro_seen",
		},
	],

	"living_tv": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The big TV is dead and dark, its screen thick with grime. Dark soot—no, dark shadows—cling around the frame.",
		},
	],

	"living_shoes": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Enormous scuffed work shoes, kicked off in the middle of the floor. Both my feet could fit inside just one.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Someone strong used to lace these up before sunrise every day...",
			"set_flag": "found_dad_shoes",
		},
	],

	"living_coat": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A heavy wool coat hangs way above my head. I tug the hem and catch a faint scent of sawdust and pine.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Why does my throat tighten when I smell that?",
			"set_flag": "found_dad_coat",
		},
	],

	"living_couch": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "This couch is massive. Wait—there's something wedged in the dark space underneath it.",
			"choices": [
				{
					"label": "Crawl under the couch",
					"next": "living_couch_crawl",
				},
				{
					"label": "Step back",
					"next": "",
				},
			],
		},
	],

	"living_couch_crawl": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I squeeze under the couch frame through the dust... My fingers brush a hard handle!",
			"set_flag": "couch_crawled",
			"action": "reveal_briefcase",
		},
	],

	"living_couch_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Nothing else hidden beneath the mountain of a couch.",
		},
	],

	"living_briefcase": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A battered grey briefcase with a dent in one side. Folded pay stubs inside.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Whoever carried this worked himself tired for this house.",
			"set_flag": "found_dad_briefcase",
		},
	],

	"living_recliner": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A giant faded armchair sits right below that high wall shelf.",
			"choices": [
				{
					"label": "Climb onto the recliner armrest",
					"next": "living_recliner_climb",
				},
				{
					"label": "Leave it for now",
					"next": "",
				},
			],
		},
	],

	"living_recliner_climb": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I scramble up onto the soft cushion and pull myself onto the backrest. Now I can reach the high shelf!",
			"set_flag": "recliner_climbed",
		},
	],

	"living_recliner_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The recliner makes a sturdy perch right under the shelf.",
		},
	],

	"living_shelf_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Something glimmers on the high shelf, way above my head.",
			"set_flag": "seen_high_shelf",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Papa's big chair is heavy... but it's taller than me. And maybe I should look at the rest of his things first.",
		},
	],

	"living_shelf_need_items": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I can reach the shelf from the recliner, but my head feels foggy. Something in this room still needs to click.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "[color=#f4cc7c](Hint: Inspect the work shoes, hanging coat, and briefcase under the couch.)[/color]",
		},
	],

	"photo_piece_2": [
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[color=#f4cc7c]You pick up Photo Piece #2.[/color] A tall man laughing, hoisting a little kid onto his shoulders.",
			"collect_photo": 2,
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Papa... The living room doesn't seem quite as endless as it did a moment ago.",
		},
	],

	"living_shelf_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Just dust left along the shelf now.",
		},
	],

	"living_to_kitchen_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The kitchen door won't budge yet. There's a memory still waiting on the high shelf.",
		},
	],

	"living_to_kitchen_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The door swings into the kitchen.",
			"action": "enter_room",
			"payload": "room_3_kitchen",
		},
	],

	# =========================================================================
	# ROOM 3: THE KITCHEN (MOM)
	# =========================================================================
	"room3_intro": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The fridge stands dark and silent. The stove is cold, and the sink is bone-dry.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "It looks like no one has turned on the water in years. The counters loom high above me.",
			"set_flag": "room3_intro_seen",
		},
	],

	"kitchen_fridge": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "No hum. No cool air. It's dark inside and smells like dust.",
		},
	],

	"kitchen_oven": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The stove looks ordinary, just old and cold. [color=#e07a6e]A sudden flash of heat makes me flinch...[/color]",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Why do I feel so dizzy standing next to the gas stove?",
		},
	],

	"kitchen_sink": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I twist the faucet knob with both hands. Not a drop—only dry dust.",
		},
	],

	"kitchen_lunchbox": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A dented green lunchbox lying on the kitchen floor. Inside is a folded napkin with a little smiley face in pen.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Someone packed lunches here every single morning.",
			"set_flag": "found_mom_lunchbox",
		},
	],

	"kitchen_recipes": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Index cards covered in looping handwriting, dusted with dried flour.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "[i]'Vanilla Sponge — For His 7th Birthday.'[/i] My hands are shaking.",
			"set_flag": "found_mom_recipes",
		},
	],

	"kitchen_drawer_step_ok": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The drawer slides out cleanly and locks steady. One more step up toward the counter.",
		},
	],

	"kitchen_drawer_complete": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Bottom, middle, top—like a wooden staircase! Now I can climb right up and reach the wall.",
		},
	],

	"kitchen_drawer_wrong": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Wait—if I pull a higher drawer out before the lower ones, I can't climb up!",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I'll push them back in and start from the [color=#f4cc7c]bottom drawer[/color].",
		},
	],

	"kitchen_drawer_already_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The drawers are already lined up like sturdy steps to the counter.",
		},
	],

	"kitchen_apron_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Momma's utensil rack hangs high on the wall—far too high to jump for.",
			"set_flag": "seen_high_counter",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "If only there were steps up there... that tall chest of drawers looks sturdy.",
		},
	],

	"kitchen_apron": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Climbing the drawer steps, I reach her utensil rack. Her old whisk and ladle still hang there, and they smell faintly of vanilla and warm sugar...",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Momma...",
			"set_flag": "found_mom_apron",
		},
	],

	"photo_piece_3_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "There's a torn photo piece pinned high on the wall, but I need a way up there and to gather her keepsakes first.",
			"set_flag": "seen_high_counter",
		},
	],

	"photo_piece_3": [
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[color=#f4cc7c]You pick up Photo Piece #3.[/color] A smiling woman in a flour-dusted apron, carrying a cake lit with seven candles.",
			"collect_photo": 3,
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The counters don't loom quite so high anymore. Something in me is waking up.",
		},
	],

	"kitchen_to_upstairs_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The stairwell door at the back of the kitchen is stuck until I finish remembering what happened here.",
		},
	],

	"kitchen_to_upstairs_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I head up the long staircase toward the second floor.",
			"action": "enter_room",
			"payload": "room_4_grandparents",
		},
	],

	# =========================================================================
	# ROOM 4: THE GRANDPARENTS' ROOM (UPSTAIRS)
	# =========================================================================
	"room4_intro": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Those stairs felt endless. At the top is a quiet bedroom... but whose?",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Thick shadows pool in every corner. It's hard to tell what I'm looking at.",
			"set_flag": "room4_intro_seen",
		},
	],

	"gp_cane": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A thin walking cane propped against the wall. The grip is worn smooth from years of steady hands.",
			"set_flag": "found_gp_cane",
		},
	],

	"gp_glasses": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Little blue reading glasses sitting crooked on the nightstand. One lens has a spiderweb crack.",
			"set_flag": "found_gp_glasses",
		},
	],

	"gp_knitting": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A wicker basket overflowing with yarn and wooden needles. Inside is a half-knitted scarf, sized for a small child.",
			"set_flag": "found_gp_knitting",
		},
	],

	"gp_clock": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "An old pendulum clock. The hands are frozen at [color=#e07a6e]6:14[/color]. Silent.",
			"set_flag": "found_gp_clock",
		},
	],

	"gp_bed": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The bedframe casts a deep shadow across the floorboards. Wait... there's room underneath.",
			"choices": [
				{
					"label": "Hide and look under the bed",
					"next": "gp_bed_hide",
				},
				{
					"label": "Stand back up",
					"next": "",
				},
			],
		},
	],

	"gp_bed_hide": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Ducking beneath the bed, my eyes adjust to the gloom... I spot a narrow gap along the back of the closet!",
			"set_flag": "hid_under_bed",
		},
	],

	"gp_bed_done": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "From under the bed, that hidden gap inside the closet is unmistakable.",
		},
	],

	"gp_closet_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Just a heavy wardrobe, jammed shut. Maybe if I look from a lower angle—like under the bed—I'll see a way through.",
		},
	],

	"gp_closet_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I squeeze sideways through the narrow closet gap. Behind the hanging shawls, something warm glows in the dark!",
			"set_flag": "closet_gap_cleared",
			"action": "reveal_photo_4",
		},
	],

	"photo_piece_4": [
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[color=#f4cc7c]You pick up Photo Piece #4.[/color] Two gentle, wrinkled smiles standing right behind the birthday cake.",
			"collect_photo": 4,
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Grandma... Grandpa. Look at the hallway outside—the ceiling doesn't feel so far away anymore.",
		},
	],

	"upstairs_to_room5_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "There's one last door at the end of the hall, but I can't leave without what's hidden in this room.",
		},
	],

	"upstairs_to_room5_open": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I step down the hall toward the very last door.",
			"action": "enter_room",
			"payload": "room_5_bedroom",
		},
	],

	# =========================================================================
	# ROOM 5: THE LAST ROOM (HIS ROOM) & ENDING
	# =========================================================================
	"room5_intro": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "One last room at the end of the hall. My heart is pounding.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Wait... nothing here is towering over me. The doorknob, the dresser, the shelves—everything is [color=#f4cc7c]my size[/color].",
			"set_flag": "room5_intro_seen",
		},
	],

	"room5_toy_car": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A chipped red toy car. It fits perfectly in the palm of my hand.",
			"set_flag": "found_toy_car",
		},
	],

	"room5_plush_bear": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A worn stuffed bear missing a button eye. I remember tucking it under my arm when thunder rolled outside.",
			"set_flag": "found_plush_bear",
		},
	],

	"room5_drawing": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "A crayon drawing taped low on the wall. Five stick figures smiling around a cake with a crooked '7'.",
			"set_flag": "found_drawing",
		},
	],

	"photo_piece_5_locked": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The last piece of the photo sits on top of my dresser... Let me touch my old toys first.",
		},
	],

	"photo_piece_5": [
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[color=#f4cc7c]You pick up Photo Piece #5.[/color] A seven-year-old boy grinning in the center of the frame.",
			"collect_photo": 5,
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "All five pieces...",
			"action": "start_ending_dialogue",
		},
	],

	"ending_sequence": [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "These toys... they're mine. Or they used to be. This is my room. This is my house. I lived here.",
		},
		{
			"speaker": "Memory",
			"portrait": "memory",
			"text": "[i]The five torn pieces drift together in your hands: you, Papa, Momma, Grandma, and Grandpa—all smiling at your 7th birthday.[/i]",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "I remember now. It was my birthday.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Grandpa dropped the lighter next to the gas stove, and it exploded. It happened so fast.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The house was burning, the ceiling fan came down and hit my head, and the last thing I saw was Momma running to hold me.",
			"action": "ending_reveal_house",
		},
		{
			"speaker": "",
			"portrait": "",
			"text": "[i]The darkness lifts. The rooms shrink back to their true size—small, ordinary, and scarred.[/i]",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The shadows... they aren't shadows. They're burn marks. The whole house went up in flames.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "The house was never that big. I was just small.",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "Momma, Papa, Grandma, Grandpa... they weren't at the hospital...",
		},
		{
			"speaker": "",
			"portrait": "",
			"text": "[center][color=#f4cc7c]THE END[/color][/center]",
			"action": "trigger_ending",
		},
	],
}
