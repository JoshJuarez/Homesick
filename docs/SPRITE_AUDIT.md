# Sprite audit (done)

Checking every sprite used in the game for (a) art cut off at the edges and (b) wrong size /
not lining up with the floor, walls, furniture it sits on, or its hitbox. One room at a time.
Tick a line when the room is fixed and re-checked in a 1:1 screenshot.

## Global
- [x] Pad trimmed sprites (1px top/left/right; bottoms unchanged) so the highlight outline is not clipped at texture edges

## Rooms
- [x] Hospital (room_0) — flowers + visitor log nudged onto cabinet; rest OK
- [x] Yard (room_1) — gate had no texture (restored gate.png + own ext id), latch + tub target moved onto the gate (x=1150), house baked shadow removed (house x -18 to keep door on path), photo off the crates
- [x] Living room (room_2) — couch swapped to full loveseat; rest OK
- [x] Kitchen (room_3)
- [x] Grandparents (room_4) — wardrobe = clean 2-door unit, bed keeps headboard, vase off door, painting off wardrobe
- [x] Bedroom (room_5) — teddy now lands on the pillow, toy truck on top of the shelf
- [x] Player / portraits / title + end screen — kid frames have headroom, nothing clipped

## Notes
- Cut-check batch 1 (sheet crops): FIX armchair (is a sofa end-piece), bookcase + bookshelf (1.5 units),
  couch (top 6px), fireplace (pipe), cane (is a table edge), boxes (right box). OK: bed_striped.
- Also seen in hospital 1:1 shot: hos_iv arm/bag cut on the right.
- Cut-check batch 2: FIX kid_bed (headboard top), kitchen_table (left + legs), knitting_basket (is a drawer piece),
  rug_pink (left edge), wardrobe (middle of a wide unit), hos_iv. OK: nightstand, tv.
- DONE recrops: armchair (basement red armchair), bookcase, bookshelf (single units), couch, fireplace (with pipe + base),
  kid_bed (headboard), kitchen_table, rug_pink, wardrobe (whole unit), hos_iv (arm+bag), cane (hospital stick),
  knitting_basket (bathroom basket w/ yarn). Rooms not rebuilt yet -> run build_rooms after batch 3.
- Batch 3 visual: OK window(s), shoes, note, teddy, vase, paintings, dresser, coat, shelf, glasses, hook, lunchbox,
  briefcase, photo, rugs, chart, flowers, nightstand, tv, key, latch, boxes, chairs.
  FIX: door_wood too SMALL (21px tall ~ kid height) -> find 30px+ door; toy_car is a car picture, not a toy.
- DONE: door_wood = hospital door recoloured to wood (29px tall, kid is 22px), toy_car = bedroom toy truck.
- Next: rebuild rooms, then per-room 1:1 alignment check (things on tables/walls, sizes, hitboxes).
- Living: couch -> full red loveseat (tan sofa right seat looked sliced).
- Kitchen: removed flat rectangular ash (looked like a box) from all rooms, painting moved off the grocery list,
  plant moved off the door. Fridge/stove/sink/chest/table/chairs/notes OK.

## Round 2 (user feedback 2026-12-11)
- [x] TV cut off (living room) — recropped with top bezel + stand
- [x] Tables + chairs: removed baked floor shadow (167,151,150) from all furniture sprites
- [x] Kitchen chairs: right-side chairs mirrored to face the table, 4 chairs (2 per side)
- [x] Kitchen sink — counter slice given its own outline on the sides + top
- [x] Bedroom bed (bed_striped) — recropped with headboard, stray lamp pixels removed
- [x] Lunchbox — replaced with the green lunchbox (grocery sheet), whole sprite
- [x] Player locked (no walking, no E) from the start of the ending until the end screen — tested holding a direction through the whole ending

## Round 3 (user feedback 2026-12-11, later)
- [x] Notes: glowing outline before pickup, disappear once read
- [x] Different glow colours per objective type + show them on the minimap
- [x] Player jitter: physics interpolation on, sprites snapped to whole pixels, camera moved to the physics step, diagonals reuse the side walk (no animation restarts), climb/hop tweens on physics step
- [x] Armchair snaps flush against the wall (y=352); shelf zone widened to match
- [x] Dialogue: "green lunchbox"
- [x] Photo 3 locked text: "It's too high up. I have to go on top of the drawers to grab it."
- [x] Drawer menu: show the drawer dialogue first, choices only after pressing E
- [x] Bed: kids bed checked complete in play; upstairs (grandparents) bed had a stray headboard panel -> replaced with a complete grey-green striped bed (gp_bed)
- [x] Player sprite mood now has the same 3 steps as the portrait (neutral / sad at 1+ / crying with tears at 3+ or ending); mood_2 portrait now actually cries
