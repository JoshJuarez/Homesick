extends RoomBase
## Room 1: The Yard. Gate + bucket puzzle on top of the shared RoomBase behaviour.

@onready var gate_sprite: Sprite2D = $World/Fence/GateSprite
@onready var gate_blocker: CollisionShape2D = $Collision/GateBlocker
@onready var bucket: PushBlock = $World/Props/Bucket
@onready var gate_latch: InteractableItem = $World/Props/GateLatch


func _register_room_dialogue() -> void:
	# Hint shown when pressing E on the bucket before it has been pushed into place.
	DialogueManager.register_custom_dialogue("yard_bucket_hint", [
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "An overturned wooden bucket sitting in the tall grass. It's heavy...",
		},
		{
			"speaker": "Boy",
			"portrait": "boy",
			"text": "But if I lean into it and walk, I could shove it somewhere useful.",
			"choices": [
				{"label": "Leave it", "next": ""},
				{"label": "Drag it back to where it was", "next": "", "action": "reset_bucket"},
			],
		},
	])


func _room_ready() -> void:
	if GameState.has_flag("gate_unlocked"):
		_open_gate(false)


func _on_room_action(action_name: String, _payload: Variant) -> void:
	match action_name:
		"unlock_shed":
			_open_gate(true)
		"reset_bucket":
			bucket.reset_to_start()


func _open_gate(animate: bool) -> void:
	gate_blocker.set_deferred("disabled", true)
	# The gate and its latch both fade away once unlatched. The latch also has
	# hide_after_complete, so it stops being interactable when the dialogue ends.
	if animate:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(gate_sprite, "modulate:a", 0.0, 0.6)
		tween.tween_property(gate_latch, "modulate:a", 0.0, 0.6)
	else:
		gate_sprite.modulate.a = 0.0
		gate_latch.modulate.a = 0.0
