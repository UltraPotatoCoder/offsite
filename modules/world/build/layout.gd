extends RefCounted
## The hand-drawn part of the map, in metres from the centre: x runs east, z runs south.
## Change something here and run build_map.gd to rebuild the whole map from it.

enum Biome { VALLEY, PINE, DESERT, CANYON, WETLAND, SNOW, CITY }

const HOME := Vector2(0, 480)
const CITY := Vector2(-2350, 1050)

## x, z, reach, biome. The land belongs to whichever site is nearest for its reach.
const SITES: Array[Vector4] = [
	Vector4(0, 500, 1500, Biome.VALLEY),
	Vector4(-900, -900, 1300, Biome.VALLEY),
	Vector4(1300, 1900, 1500, Biome.VALLEY),
	Vector4(-400, 3100, 1400, Biome.VALLEY),
	Vector4(-5700, 1300, 1500, Biome.VALLEY),
	Vector4(-4900, -3500, 2100, Biome.PINE),
	Vector4(-2600, -3300, 1600, Biome.PINE),
	Vector4(-6500, -1200, 1300, Biome.PINE),
	Vector4(5300, 2600, 2000, Biome.DESERT),
	Vector4(3700, 5100, 1800, Biome.DESERT),
	Vector4(6500, 5400, 1800, Biome.DESERT),
	Vector4(4600, -2500, 1900, Biome.CANYON),
	Vector4(6500, -4600, 1900, Biome.CANYON),
	Vector4(6700, -700, 1300, Biome.CANYON),
	Vector4(-3600, 5600, 1900, Biome.WETLAND),
	Vector4(-900, 6000, 1400, Biome.WETLAND),
	Vector4(500, -5900, 1900, Biome.SNOW),
	Vector4(-3000, -6900, 1700, Biome.SNOW),
	Vector4(3300, -6900, 1500, Biome.SNOW),
	Vector4(-2350, 1050, 1000, Biome.CITY),
]

## From spring to mouth. "width" is the distance from the middle to the bank.
const RIVERS: Array[Dictionary] = [
	{
		"name": "Long River", "width": [5.0, 30.0], "ends_in_sea": true,
		"points": [
			Vector2(-3900, -5300), Vector2(-3100, -3900), Vector2(-1900, -2300), Vector2(-1000, -1100),
			Vector2(-420, -350), Vector2(-330, 250), Vector2(-420, 700), Vector2(-640, 1500),
			Vector2(-1000, 2300), Vector2(-2100, 2800), Vector2(-3300, 3300), Vector2(-3900, 4400),
			Vector2(-4300, 5600), Vector2(-4900, 7900),
		],
	},
	{
		"name": "Red River", "width": [5.0, 13.0], "joins": 0,
		"points": [
			Vector2(3500, -6300), Vector2(4200, -4900), Vector2(3500, -3600), Vector2(4500, -2300),
			Vector2(3500, -1100), Vector2(2400, -250), Vector2(1300, -350), Vector2(500, -500),
			Vector2(-420, -350),
		],
	},
	{
		"name": "Delta Arm", "width": [16.0, 26.0], "ends_in_sea": true, "leaves": 0,
		"points": [
			Vector2(-3900, 4400), Vector2(-2900, 5300), Vector2(-2300, 6300), Vector2(-2500, 7900),
		],
	},
	{
		"name": "Snowmelt", "width": [3.0, 8.0], "joins": 0,
		"points": [
			Vector2(700, -6300), Vector2(300, -4700), Vector2(-600, -3400), Vector2(-1900, -2300),
		],
	},
	{
		"name": "Dry Wash", "width": [10.0, 26.0], "ends_in_sea": true, "dry": true,
		"points": [
			Vector2(5700, -300), Vector2(5000, 1500), Vector2(4200, 3500), Vector2(3000, 5700),
			Vector2(2700, 7900),
		],
	},
]

## Places shaped by hand. RAISE lifts a hill ("height" metres, flat in the middle), PAVE
## makes a level concrete yard at the height of the nearest road, CLEAR keeps trees and
## rocks away, and LOWER cuts high ground down to about "height". "to" makes it a strip instead of a circle.
enum Spot { RAISE, PAVE, CLEAR, LOWER }
const SPOTS: Array[Dictionary] = [
	# The hill where players start, looking west over the river to the city.
	{ "kind": Spot.RAISE, "at": Vector2(-60, 480), "reach": 125.0, "height": 19.0 },
	# Room for the bike.
	{ "kind": Spot.CLEAR, "at": Vector2(-88, 478), "reach": 14.0 },
	# Opens the view from there to the city.
	{ "kind": Spot.LOWER, "at": Vector2(-760, 640), "to": Vector2(-1420, 930), "reach": 420.0, "height": 34.0 },
	{ "kind": Spot.CLEAR, "at": Vector2(-50, 480), "to": Vector2(-210, 500), "reach": 42.0 },
	{ "kind": Spot.CLEAR, "at": Vector2(-210, 500), "to": Vector2(-450, 560), "reach": 52.0 },
	# The broken overpass.
	{ "kind": Spot.CLEAR, "at": Vector2(-980, 399), "to": Vector2(-310, 506), "reach": 13.0 },
	# The fuel station beside the highway, with a cliff behind it.
	{ "kind": Spot.PAVE, "at": Vector2(62, 600), "to": Vector2(92, 600), "reach": 20.0 },
	{ "kind": Spot.CLEAR, "at": Vector2(50, 596), "to": Vector2(120, 590), "reach": 30.0 },
	{ "kind": Spot.RAISE, "at": Vector2(150, 545), "reach": 42.0, "height": 13.0 },
	# The Ferris wheel across the river.
	{ "kind": Spot.PAVE, "at": Vector2(-545, 522), "reach": 24.0 },
	{ "kind": Spot.CLEAR, "at": Vector2(-545, 522), "reach": 40.0 },
]

## Ruins between the home valley and the city, which show from the start hill.
const OUTSKIRTS: Array[Dictionary] = [
	{ "what": "tower", "at": Vector2(-1080, 690) },
	{ "what": "ruined_tower", "at": Vector2(-1010, 740) },
	{ "what": "office", "at": Vector2(-1130, 750) },
	{ "what": "flats", "at": Vector2(-960, 700) },
	{ "what": "flats", "at": Vector2(-1040, 640) },
	{ "what": "long_flats", "at": Vector2(-1150, 655) },
	{ "what": "ruined_tower", "at": Vector2(-1190, 610) },
	{ "what": "shop", "at": Vector2(-900, 660) },
	{ "what": "shop", "at": Vector2(-930, 760) },
	{ "what": "office", "at": Vector2(-1210, 800) },
]

## The city's streets are this far apart, on a grid turned by CITY_TURN.
const CITY_BLOCK := Vector2(130, 100)
const CITY_TURN := 0.2269
const CITY_REACH := 830.0

## The builder finds its own way between these points, around steep ground.
## Paved roads get a bridge over water. Dirt tracks ride through it.
const ROADS: Array[Dictionary] = [
	{
		"name": "Highway", "paved": true,
		"points": [
			Vector2(-1350, 900), Vector2(-420, 700), Vector2(60, 610), Vector2(420, 560),
			Vector2(1200, 900), Vector2(2300, 1600), Vector2(3700, 2300), Vector2(5200, 3000),
			Vector2(6500, 4300),
		],
	},
	{
		"name": "North Road", "paved": true,
		"points": [
			Vector2(420, 560), Vector2(500, -100), Vector2(250, -1500), Vector2(-300, -2600),
			Vector2(-1300, -3300), Vector2(-2600, -4300), Vector2(-2000, -5500), Vector2(-500, -5700),
			Vector2(900, -5500), Vector2(2300, -5300), Vector2(3300, -4400), Vector2(4200, -3400),
			Vector2(5000, -2900),
		],
	},
	{
		"name": "Canyon Road", "paved": true,
		"points": [
			Vector2(1200, 900), Vector2(1900, 100), Vector2(2700, -1200), Vector2(3900, -1800),
			Vector2(5000, -2900), Vector2(6000, -4100),
		],
	},
	{
		"name": "Coast Road", "paved": true,
		"points": [
			Vector2(-1900, 1900), Vector2(-1500, 2600), Vector2(-1400, 3700), Vector2(-1700, 4900),
			Vector2(-500, 5700), Vector2(1200, 5500), Vector2(2600, 5000), Vector2(4000, 4500),
			Vector2(5200, 3000),
		],
	},
	{
		"name": "West Road", "paved": true,
		"points": [
			Vector2(-3300, 1000), Vector2(-4500, 500), Vector2(-5000, -1100), Vector2(-4700, -2600),
			Vector2(-3700, -3600), Vector2(-2600, -4300),
		],
	},
	{
		"name": "Ford Track", "paved": false,
		"points": [
			Vector2(420, 560), Vector2(130, 330), Vector2(-330, 180), Vector2(-900, 100),
			Vector2(-1900, -700), Vector2(-3100, -1500), Vector2(-4700, -2600),
		],
	},
	{
		"name": "Farm Track", "paved": false,
		"points": [
			Vector2(1200, 5500), Vector2(900, 3800), Vector2(700, 2300), Vector2(1200, 900),
		],
	},
	{
		"name": "Mine Track", "paved": false,
		"points": [
			Vector2(3900, -1800), Vector2(3500, -3000), Vector2(4200, -3400),
		],
	},
	{
		"name": "Dune Track", "paved": false,
		"points": [Vector2(3700, 2300), Vector2(3500, 3600), Vector2(2600, 5000)],
	},
	{
		"name": "Reed Track", "paved": false,
		"points": [
			Vector2(-1700, 4900), Vector2(-2900, 5200), Vector2(-4200, 5500), Vector2(-5500, 5000),
		],
	},
	{
		"name": "Rim Track", "paved": false,
		"points": [
			Vector2(5200, 3000), Vector2(6200, 1400), Vector2(6500, -600), Vector2(5000, -2900),
		],
	},
]


## Where buildings stand in the city: { "at": Vector2, "size": Vector2, "chance": 0 to 1,
## "centre": 1 in the middle to 0 at the edge }. "size" is along and across the streets.
static func city_lots() -> Array[Dictionary]:
	const LOT := Vector2(44, 34)
	var lots: Array[Dictionary] = []
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var reach := ceili(CITY_REACH / 100.0)
	for x in range(-reach, reach):
		for z in range(-reach, reach):
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var spot := (Vector2(x, z) + Vector2(0.5, 0.5)) * CITY_BLOCK + corner * Vector2(28, 21)
				var chance := random.randf()
				var out := spot.length() / CITY_REACH
				if out + 0.35 * random.randf() - 0.2 > 1.0 or random.randf() < 0.18 or spot.length() < 70.0:
					continue
				# Turned the same way as the streets in terrain.comp.
				var place := CITY + spot.rotated(-CITY_TURN)
				lots.append({ "at": place, "size": LOT, "chance": chance, "centre": 1.0 - out })
	return lots
