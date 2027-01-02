# ui

Menus and bars. The inventory screen is in [inventory](../inventory).

Part of: Shared base.

`session_menu.tscn` is the host and join screen, the pause menu and the F1 test menu.

`map/map_screen.tscn` is the map on M. It knows nothing about the game: a level puts it in, gives it a picture from above with north up, and sets `marks`, as `game/level.gd` does. The first mark is the player on this PC. The picture is in [world](../world).
