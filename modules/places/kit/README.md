# kit

Parts for making buildings by hand, and the buildings made with them.

Part of: World side.

Test scenes (F6): `test/walk_test.tscn` has the five buildings beside a road, with a player and a bike. `test/kit_test.tscn` shows every part with its name.

| Folder or file | What is in it |
| --- | --- |
| `blueprints/` | The buildings as loose parts. Change these by hand in the editor. |
| `built/` | The finished models that the game uses. Made by Bake, so never change them by hand. |
| `palettes/` | Sets of colours. |
| `parts/` | How each part is drawn. Each function is one part. |
| `bake.gd` | Bakes all buildings again. Run it after changing a part: `godot --headless --path . --script res://modules/places/kit/bake.gd` |

The places with everything to search in them are one folder up: `small_station.tscn`, `big_station.tscn`, `workshop.tscn`, `supermarket.tscn` and `police_station.tscn`. Each needs about as much flat ground as its `BareGround` says.

## Change a building

1. Open its scene in `blueprints`.
2. Pick a part. Move it, or change what it is under **Part**. **Size** is in metres, with 0 for the usual size. **Variant** picks a kind, such as a whole, broken or boarded window. **Text** is what a sign says.
3. For other colours, pick another **Palette** on the top node, or set **Colour** on one part.
4. Press **Bake** on the top node, and save the scene.

Parts stand on 0 and face +z. Walls are in steps of 1 m, and meet in a `corner`. What has grown over a building is in its Plants node.

## Make a new building

Duplicate a blueprint, rename it, change it and press Bake. The model gets the name of the scene. Then duplicate one of the places one folder up, swap its Building, and move the containers.

The same building in other colours needs no new blueprint: add a line to `RECOLOURED` in `bake.gd`.

## Add a part

Add a static function to a script in `parts`, or a new script there. It shows up in the list by itself. `shapes.gd` has what to draw with. The comment above each function says what its kinds are.

## What it costs

A building is drawn as one model, however many parts it has: up to five pieces for close by, up to four for small things, which are gone at 60 m and cast no shadow, and up to five far away. All of them share the materials of `modules/art/structures`, so there are no new textures.
