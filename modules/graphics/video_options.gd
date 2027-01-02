class_name VideoOptions
## The video settings a player can choose, in the order they are shown.
##
## Each one is a list of choices, and its value is the place in that list, starting at 0.
## "presets" holds the value for Low, Medium and High. Settings without it are about the
## screen or about taste, so the presets leave them alone. What a value does is in graphics.gd.
##
## Only add choices at the end or raise VERSION, because players have these numbers saved.

const VERSION := 1
const PRESETS: Array[String] = ["Low", "Medium", "High"]
const HIGH := 2

const LIST: Dictionary[StringName, Dictionary] = {
	&"window": {
		"label": "Window", "choices": ["Window", "Full screen"], "start": 0,
		"hint": "Full screen uses the whole screen.",
	},
	&"vsync": {
		"label": "V-Sync", "choices": ["Off", "On"], "start": 1,
		"hint": "Stops the picture from tearing. Holds the frame rate to what your screen can show.",
	},
	&"frame_limit": {
		"label": "Frame rate limit", "choices": ["None", "30", "60", "90", "120", "144"], "start": 0,
		"hint": "Keeps a laptop cooler and quieter.",
	},
	&"scale": {
		"label": "Resolution", "choices": ["59% with FSR", "67% with FSR", "77% with FSR", "Full"],
		"presets": [0, 2, 3],
		"hint": "Draws fewer pixels and lets FSR fill in the rest. This helps a slow graphics card most.",
	},
	&"smoothing": {
		"label": "Edge smoothing", "choices": ["Off", "2x", "4x"], "presets": [0, 1, 2],
		"hint": "Makes edges less jagged. Only used at full resolution, because FSR smooths edges itself.",
	},
	&"shadows": {
		"label": "Shadows", "choices": ["Off", "Low", "Medium", "High"], "presets": [1, 2, 3],
		"hint": "How far shadows reach, and on High also soft edges and small shadows under grass and stones.",
	},
	&"occlusion": {
		"label": "Ambient occlusion", "choices": ["Off", "On"], "presets": [0, 1, 1],
		"hint": "Soft darkening in corners and under things.",
	},
	&"fog": {
		"label": "Light shafts", "choices": ["Off", "On"], "presets": [0, 0, 1],
		"hint": "Sunlight that shows in the air nearby. The haze far away always stays.",
	},
	&"ground": {
		"label": "Ground detail", "choices": ["Flat", "Medium", "High"], "presets": [0, 1, 2],
		"hint": "Real depth in ruts and stones near you. It never changes how the bike rides.",
	},
	&"grass": {
		"label": "Grass distance", "choices": ["Off", "65 m", "110 m", "220 m"], "presets": [1, 2, 3],
		"hint": "How far from you grass grows.",
	},
	&"trees": {
		"label": "Tree detail", "choices": ["Low", "Medium", "High"], "presets": [0, 1, 2],
		"hint": "How far away trees and rocks keep their detailed models. You always see the same trees.",
	},
}

## How many degrees you see from left to right on a wide screen (16:9).
const NARROWEST := 80.0
const WIDEST := 110.0
const START_VIEW := 107.0


## The values that a preset gives, without the settings it leaves alone.
static func preset(number: int) -> Dictionary[StringName, int]:
	var values: Dictionary[StringName, int] = {}
	for option in LIST:
		if LIST[option].has("presets"):
			values[option] = LIST[option]["presets"][number]
	return values


## What a new player starts with: today's look, the High preset.
static func start_values() -> Dictionary[StringName, int]:
	var values := preset(HIGH)
	for option in LIST:
		if LIST[option].has("start"):
			values[option] = LIST[option]["start"]
	return values
