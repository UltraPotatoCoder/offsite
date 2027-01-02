# ui

Menus and bars. The inventory screen is in [inventory](../inventory).

Part of: Shared base.

`session_menu.tscn` is the start screen with Continue, New game and Join, the pause menu and the F1 test menu.

`health_bar.tscn` shows health, food and water, and what is wrong with you. `message_line.tscn` shows whatever `Events.player_told` sends. `fade_screen.tscn` makes the screen dark with a text, for sleeping and dying: call `cover(text, seconds, while_dark)`.

`map/map_screen.tscn` is the map on M. It knows nothing about the game: a level puts it in, gives it a picture from above with north up, and sets `marks`, as `game/level.gd` does. The first mark is the player on this PC. The picture is in [world](../world).
