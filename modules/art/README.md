# art

Models, materials, textures and shaders.

Part of: Shared base.

Test scene: `test/motion_blur_test.tscn`.

| Folder | What is in it | Made by |
| --- | --- | --- |
| `ground` | The 12 painted ground textures, with their height, which Terrain3D uses to give the ground real cracks and stones. | `build/build_textures.gd` |
| `foliage` | Trees, bushes, rocks and leaves. | `build/build_plants.gd` |
| `structures` | Ruins, houses and what stands in them, vehicles, signs and lamps. | `build/build_structures.gd` |

Run a script with `godot --path . --script res://modules/art/build/build_plants.gd`. `mesh_kit.gd` has the building blocks they share, and `painted.gdshader` gives everything the same painted look.

`blender/lowpoly.py` has the shapes used by the scripts that build the models. Each script names the command that runs it.
