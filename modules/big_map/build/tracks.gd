extends RefCounted
## The dirt bike tracks. Each is a loop of straights and corners, one after the other, from
## a point 16 m before the start line on. The lengths have to add up so that the end meets the start.
##
## Jumps stand on a straight, "at" metres from its start. A TABLE can be ridden over slowly,
## a GAP has a hole between its "up" and its "down", and ROLLERS are a row of round bumps.
## Corners turn by "turn" degrees, to the right when it is positive, and "bank" is how steep
## the outside leans in.

enum Jump { TABLE, GAP, ROLLERS }

## "heading" is 0 for north and 90 for east. "keep" is how much of the dunes stays below the
## track, and "side" is how far its edges reach out to meet them.
const TRACKS: Array[Dictionary] = [
	# Long and fast, with big jumps and wide banked corners.
	{
		"name": "Dune Run", "at": Vector2(7330, 11640), "heading": 90.0, "half_width": 6.0,
		"keep": 0.4, "side": 14.0,
		"pieces": [
			{ "straight": 270.0, "jumps": [
				{ "kind": Jump.TABLE, "at": 50.0, "height": 3.0, "up": 16.0, "top": 18.0, "down": 22.0 },
				{ "kind": Jump.GAP, "at": 135.0, "height": 3.2, "up": 17.0, "top": 20.0, "down": 24.0, "floor": -0.8 },
			] },
			{ "turn": 75.0, "radius": 45.0, "bank": 0.3 },
			{ "straight": 130.0, "jumps": [
				{ "kind": Jump.TABLE, "at": 25.0, "height": 2.2, "up": 12.0, "top": 26.0, "down": 16.0 },
			] },
			{ "turn": -55.0, "radius": 60.0, "bank": 0.22 },
			{ "straight": 200.0, "jumps": [
				{ "kind": Jump.GAP, "at": 30.0, "height": 2.6, "up": 14.0, "top": 16.0, "down": 20.0, "floor": 0.2 },
				{ "kind": Jump.ROLLERS, "at": 105.0, "height": 1.3, "count": 4, "length": 16.0 },
			] },
			{ "turn": 165.0, "radius": 30.0, "bank": 0.42 },
			{ "straight": 330.0, "jumps": [
				{ "kind": Jump.TABLE, "at": 45.0, "height": 3.6, "up": 18.0, "top": 24.0, "down": 26.0 },
				{ "kind": Jump.TABLE, "at": 135.0, "height": 1.8, "up": 11.0, "top": 4.0, "down": 14.0 },
				{ "kind": Jump.GAP, "at": 190.0, "height": 3.4, "up": 18.0, "top": 22.0, "down": 26.0, "floor": -1.2 },
			] },
			{ "turn": -70.0, "radius": 50.0, "bank": 0.25 },
			{ "straight": 120.0, "jumps": [
				{ "kind": Jump.ROLLERS, "at": 20.0, "height": 1.5, "count": 3, "length": 18.0 },
				{ "kind": Jump.TABLE, "at": 85.0, "height": 1.4, "up": 8.0, "top": 3.0, "down": 11.0 },
			] },
			{ "turn": 110.0, "radius": 36.0, "bank": 0.35 },
			{ "straight": 293.1, "jumps": [
				{ "kind": Jump.TABLE, "at": 40.0, "height": 2.8, "up": 14.0, "top": 16.0, "down": 20.0 },
				{ "kind": Jump.ROLLERS, "at": 115.0, "height": 1.6, "count": 3, "length": 20.0 },
				{ "kind": Jump.GAP, "at": 195.0, "height": 3.0, "up": 16.0, "top": 18.0, "down": 22.0, "floor": -0.6 },
			] },
			{ "turn": 75.0, "radius": 40.0, "bank": 0.32 },
			{ "straight": 187.2, "jumps": [
				{ "kind": Jump.TABLE, "at": 40.0, "height": 2.4, "up": 13.0, "top": 14.0, "down": 18.0 },
				{ "kind": Jump.ROLLERS, "at": 110.0, "height": 1.1, "count": 4, "length": 14.0 },
			] },
			{ "turn": 60.0, "radius": 55.0, "bank": 0.25 },
		],
	},
	# Short and tight, like a stadium: eight rows of jumps and a berm at each end.
	{
		"name": "The Snakepit", "at": Vector2(-9200, 9235), "heading": 97.0, "half_width": 5.0,
		"keep": 0.12, "side": 8.0,
		"pieces": [
			{ "straight": 185.0, "jumps": [
				{ "kind": Jump.TABLE, "at": 36.0, "height": 2.0, "up": 9.0, "top": 10.0, "down": 12.0 },
				{ "kind": Jump.GAP, "at": 80.0, "height": 2.2, "up": 10.0, "top": 12.0, "down": 13.0, "floor": 0.3 },
				{ "kind": Jump.ROLLERS, "at": 128.0, "height": 0.9, "count": 3, "length": 11.0 },
			] },
			{ "turn": 180.0, "radius": 12.0, "bank": 0.4 },
			{ "straight": 145.0, "jumps": [
				{ "kind": Jump.ROLLERS, "at": 16.0, "height": 1.0, "count": 2, "length": 13.0 },
				{ "kind": Jump.TABLE, "at": 54.0, "height": 2.6, "up": 11.0, "top": 14.0, "down": 15.0 },
				{ "kind": Jump.TABLE, "at": 108.0, "height": 1.2, "up": 6.0, "top": 2.0, "down": 8.0 },
			] },
			{ "turn": -180.0, "radius": 14.0, "bank": 0.4 },
			{ "straight": 160.0, "jumps": [
				{ "kind": Jump.ROLLERS, "at": 20.0, "height": 0.65, "count": 9, "length": 9.0 },
				{ "kind": Jump.TABLE, "at": 114.0, "height": 1.6, "up": 8.0, "top": 6.0, "down": 10.0 },
			] },
			{ "turn": 180.0, "radius": 16.0, "bank": 0.4 },
			{ "straight": 160.0, "jumps": [
				{ "kind": Jump.GAP, "at": 20.0, "height": 2.2, "up": 10.0, "top": 15.0, "down": 14.0, "floor": 0.3 },
				{ "kind": Jump.GAP, "at": 74.0, "height": 2.0, "up": 9.0, "top": 12.0, "down": 12.0, "floor": 0.3 },
				{ "kind": Jump.TABLE, "at": 122.0, "height": 1.2, "up": 6.0, "top": 2.0, "down": 8.0 },
			] },
			{ "turn": -180.0, "radius": 12.0, "bank": 0.4 },
			{ "straight": 130.0, "jumps": [
				{ "kind": Jump.TABLE, "at": 18.0, "height": 1.6, "up": 8.0, "top": 18.0, "down": 10.0 },
				{ "kind": Jump.TABLE, "at": 66.0, "height": 2.4, "up": 10.0, "top": 12.0, "down": 13.0 },
			] },
			{ "turn": 180.0, "radius": 14.0, "bank": 0.4 },
			{ "straight": 170.0, "jumps": [
				{ "kind": Jump.ROLLERS, "at": 22.0, "height": 1.1, "count": 3, "length": 13.0 },
				{ "kind": Jump.TABLE, "at": 76.0, "height": 3.2, "up": 13.0, "top": 18.0, "down": 18.0 },
			] },
			{ "turn": 90.0, "radius": 15.0, "bank": 0.35 },
			{ "straight": 106.0, "jumps": [
				{ "kind": Jump.ROLLERS, "at": 16.0, "height": 0.9, "count": 5, "length": 14.0 },
			] },
			{ "turn": 90.0, "radius": 15.0, "bank": 0.35 },
		],
	},
]
