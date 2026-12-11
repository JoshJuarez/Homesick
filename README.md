# Homesick

A 2D top-down narrative game (Godot 4.7). A man wakes from a coma and goes home; the house is
remembered at child scale, and each room's puzzle returns a memory until the truth comes out.

**Run:** open `project.godot` in Godot 4.7 and press Play (starts on the title screen).
**Controls:** WASD / Arrows move · E look / pick up / read · E, Space or Enter continue talking · W / S then E to choose an answer · walk into heavy things to push · move to climb down or crawl out · J journal (Q / E switch tab) · M map on/off · Esc pause.

## Project layout

```
assets/
  audio/            music/ + sfx/ (see audio/README.md for expected file names)
  sprites/
    lz/             every room/yard sprite, cut from LimeZu Modern Interiors + Exteriors
    player/         the main character (LimeZu kid layers + bandage) and its "_sad" version
    portraits/      dialogue portraits (mood portraits change as memories return)
    interactables/  birthday_drawing.png (the kid's drawing, a story item)
    notes/          images shown in the note viewer (birthday drawing)
    ui/             dialogue box, prompt badge, photo HUD art; ui/journal/ = LimeZu Modern UI pieces
    environment/    empty.png (invisible placeholder texture)
  third_party/
    limezu/         the purchased LimeZu packs (Interiors, Exteriors, Modern UI). NOT in git (licence forbids redistribution,
                    and it's ~900 MB). Each teammate downloads their own copy from
                    limezu.itch.io and unzips it here; Godot ignores this folder (.gdignore).
docs/               integration guide, credits, reference image
scenes/
  rooms/            room_0_hospital ... room_5_bedroom
  player/           player.tscn
  interactables/    reusable item / photo pickup / door scenes
  ui/               title, end screen, dialogue box, photo HUD
scripts/
  autoload/         GameState, DialogueManager, AudioManager, NoteViewer, Journal, PauseMenu
  data/             story_dialogue.gd (all dialogue)
  interactables/    item types (notes, push blocks, drawers, place spots...)
  player/           player.gd (movement, climbing, mood)
  rooms/            RoomBase + per-room scripts
  ui/               HUD, objectives, menus, controls list; ui_kit.gd = the ONE place for the
                    pixel font, labels, panel/paper styles, LimeZu UI pieces and the
                    "is a dialogue/note/menu open?" checks. Reuse it instead of copying.
shaders/            doll mood (sadness/burns), pixel outline
```

**Editing items in rooms:** set `sprite_offset`, `zone_size` and `zone_offset` on the item itself
(Inspector) instead of editing its child nodes — child edits on instanced items get lost on save.
Objective text lives in `scripts/ui/objectives.gd`.
