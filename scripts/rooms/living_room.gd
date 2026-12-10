extends RoomBase
## Room 2: The Living Room. Push Papa's recliner under the high shelf, climb it, reach the photo.


func _register_room_dialogue() -> void:
	DialogueManager.register_custom_dialogue("living_recliner_hint", [
		{"speaker": "Boy", "portrait": "boy", "text": "A giant armchair... on little wheels. I could push it under that high shelf."},
	])
	DialogueManager.register_custom_dialogue("living_recliner_placed", [
		{"speaker": "Boy", "portrait": "boy", "text": "There. Right under the shelf."},
	])
