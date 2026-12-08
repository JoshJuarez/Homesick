# Homesick — Dialogue & Interactables Guide (Godot 4.7)

This module provides **2D pixelated dialogue boxes**, **story dialogue data** (Prologue, Rooms 1–5, and Ending), **reusable 2D side-view interactables**, and **chain-puzzle / Photo Piece progression** with zero external plugin dependencies.

---

## Quick Preview

Open the project in **Godot 4.7** and press **Play (`F5`)** to run [`scenes/demo/interactables_showcase.tscn`](scenes/demo/interactables_showcase.tscn):
- **Move:** `A / D` or `Left / Right`
- **Jump:** `W / Up / Space`
- **Interact:** `E` (or `F`) near any highlighted item
- **Advance Dialogue / Confirm Choice:** `E`, `Space`, `Enter`, or Left Click
- **Select Choice:** `W / S` or `Up / Down` or Mouse

Use the top-right room buttons to jump straight to any room (`Prologue`, `1:Yard`, `2:Living`, `3:Kitchen`, `4:GParents`, `5:Bedroom`, `Reset`).

---

## Architecture

### 1. Autoloads (`project.godot`)
- **`GameState`** ([`scripts/autoload/game_state.gd`](scripts/autoload/game_state.gd))
  - Tracks story flags (`set_flag`, `has_flag`, `has_all_flags`), room unlocks (`unlock_room`, `is_room_unlocked`), Kitchen drawer sequence (`try_open_drawer`), and collected Photo Pieces `1..5` (`collect_photo_piece`).
  - Emits `memory_scale_changed(memory_level, scale_factor)` from `2.2x` down to `1.0x` as memories return.
- **`DialogueManager`** ([`scripts/autoload/dialogue_manager.gd`](scripts/autoload/dialogue_manager.gd))
  - Call `DialogueManager.start_dialogue("dialogue_id")` from anywhere, or `DialogueManager.start_inline_dialogue("my_id", [...])`.
  - Emits `dialogue_started`, `dialogue_ended`, `choice_chosen`, and `dialogue_action(action_name, payload)`.

### 2. Pixel Dialogue Box (`scenes/ui/dialogue_box.tscn`)
Drop `scenes/ui/dialogue_box.tscn` inside a `CanvasLayer` in any room scene. It auto-registers with `DialogueManager` and includes:
- Pixelated 9-patch frame, nameplate, and portrait slot (`boy`, `boy_bandaged`, `doctor`, `memory`)
- Typewriter text reveal with BBCode support and procedural retro blip audio (`enable_text_blips` toggle in Inspector)
- Branching choice buttons (`W/S`, `Up/Down`, or Mouse)

### 3. Modular Interactables (`scenes/interactables/`)
Drop `interactable_item.tscn`, `photo_piece_pickup.tscn`, or `room_portal.tscn` into your room scenes and configure in the Inspector:
- `display_name`: Text on the floating `[E]` prompt badge
- `item_texture`: Sprite texture (with automatic 1px pixel outline highlight when in range)
- `dialogue_id` / `completed_dialogue_id` / `locked_dialogue_id`
- `required_flags`: Flags needed before the item unlocks
- `sets_flag_on_interact`: Flag automatically set on interaction
- `reveal_on_flag`: Keeps the item hidden until a prior puzzle step sets this flag
- `grants_photo_piece`: `1..5` to award a Photo Piece and update `PhotoHud`

Specialized puzzle scripts included:
- [`scripts/interactables/pushable_interactable.gd`](scripts/interactables/pushable_interactable.gd) (Yard Bucket sliding to the gate latch)
- [`scripts/interactables/drawer_interactable.gd`](scripts/interactables/drawer_interactable.gd) (Kitchen `bottom -> middle -> top` drawer stair puzzle)
- [`scripts/interactables/room_portal_interactable.gd`](scripts/interactables/room_portal_interactable.gd) (Doors/stairs gated by room unlocks & flags)

---

## Editing or Adding Dialogue

All story text lives in [`scripts/data/story_dialogue.gd`](scripts/data/story_dialogue.gd) inside `StoryDialogue.DIALOGUES`. Each line dictionary supports:
- `speaker`: `"Boy"`, `"Doctor"`, `"Memory"`, or `""`
- `portrait`: `"boy"`, `"boy_bandaged"`, `"doctor"`, `"memory"`, or `""`
- `text`: Dialogue string (Godot BBCode supported)
- `choices`: Optional array of `{"label": "...", "next": "dialogue_id"}`
- `set_flag`, `collect_photo`, `unlock_room`, `action`, `payload`: Optional side effects
