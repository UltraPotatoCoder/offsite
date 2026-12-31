# climate

Day and night, weather and seasons.

Part of: World side.

Test scene: `test/climate_test.tscn`. It runs a whole day in one minute.

A day lasts 48 real minutes. The host keeps the clock and sends it to everyone every few seconds. `LOOKS` in `climate.gd` sets the colours of the sky, sun and haze for each time of day. Weather and seasons come in later steps.
