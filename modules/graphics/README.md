# graphics

The video settings: what each player chooses for their own PC, and the screen to choose it on.

Part of: Shared base.

**The game does not use it yet.** Press F6 in `test/graphics_map.tscn` to play the real game with it: Esc, then Video settings.

| File | What it does |
| --- | --- |
| `video_options.gd` | The list of settings, their choices, and what Low, Medium and High choose. |
| `graphics.gd` | Keeps the values, saves them in `user://video.cfg`, and applies them. |
| `video_menu.tscn` | The settings screen. It builds its rows from the list. |
| `test/graphics_check.tscn` | Checks every setting in the real game, without a picture: `godot --headless res://modules/graphics/test/graphics_check.tscn` |

High is today's look, and a new player starts with it. Each setting works straight away. Nothing goes over the network, and nothing you can bump into changes, so friends can use different settings.

## Put it in the game

`test/graphics_map.gd` shows it all:

1. A `Graphics` node that stays while the game runs, and a `VideoMenu` with its `graphics` set.
2. When a level is there, connect `trees_changed` and `grass_changed` to `set_reach` on the world's `Scatter` and `Grass`, and then call `show_in` with the environment, the sun and moon, and the terrain. Call `leave` when the level goes.
3. A button in the pause menu that calls `open`.

The button "FSR 2.2 on or off" in the F1 menu changes the same things, and can go then.

## Add a setting

Add it to `LIST` in `video_options.gd`, with a value for each preset, and say what it does in `_apply` in `graphics.gd`. Anything new that costs the graphics card a lot should follow a setting here, so that Low stays fast.
