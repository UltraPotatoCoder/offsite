extends RefCounted
## The plan for the big map, in metres from the centre: x runs east, z runs south. The
## shape, the biomes and the rough heights come from painting.json instead.
##
## This is a first suggestion. The places are only ideas, and the
## names are made up. Change something here and run build_map.gd to rebuild from it.

## From spring to mouth. "width" is the distance from the middle to the bank. "joins" is
## the number of the river it runs into. With "level" the whole river stays at that height.
const RIVERS: Array[Dictionary] = [
	{
		"name": "Kings River", "width": [5.0, 30.0],
		"points": [
			Vector2(4460, 10120), Vector2(5880, 10120), Vector2(6410, 10920), Vector2(7300, 11010),
			Vector2(8020, 10830), Vector2(8910, 10920), Vector2(9670, 10830), Vector2(10430, 10800),
		],
	},
	{
		"name": "Long River", "width": [4.0, 28.0],
		"points": [
			Vector2(1330, 7810), Vector2(2000, 7410), Vector2(3040, 7100), Vector2(3800, 7870),
			Vector2(4080, 8800), Vector2(3950, 9730), Vector2(3320, 10430), Vector2(2660, 11040),
			Vector2(1810, 11400),
		],
	},
	{
		"name": "Mere River", "width": [4.0, 30.0],
		"points": [
			Vector2(4270, 6060), Vector2(4840, 6780), Vector2(6070, 6470), Vector2(6730, 5680),
			Vector2(6770, 4730), Vector2(7110, 3930), Vector2(7770, 4000), Vector2(8530, 4410),
			Vector2(9000, 4570),
		],
	},
	{
		"name": "Dale River", "width": [3.0, 12.0], "joins": 2,
		"points": [
			Vector2(4170, 1740), Vector2(5220, 1840), Vector2(5880, 2650), Vector2(6260, 3450),
			Vector2(7110, 3930),
		],
	},
	{
		"name": "Reed River", "width": [4.0, 20.0],
		"points": [
			Vector2(6350, 9020), Vector2(7390, 8870), Vector2(8340, 8280), Vector2(8820, 7560),
			Vector2(8970, 6850), Vector2(8910, 6150),
		],
	},
	{
		"name": "Coal River", "width": [3.0, 16.0],
		"points": [
			Vector2(3510, 40), Vector2(4270, -230), Vector2(5180, -190), Vector2(5600, -290),
			Vector2(5970, -360),
		],
	},
	{
		"name": "Border River", "width": [3.0, 15.0],
		"points": [
			Vector2(1620, -1850), Vector2(2660, -2290), Vector2(3700, -2350), Vector2(4460, -2860),
			Vector2(4840, -2890),
		],
	},
	{
		"name": "Iron River", "width": [3.0, 26.0],
		"points": [
			Vector2(1330, -1690), Vector2(960, -2560), Vector2(290, -3090), Vector2(-370, -3400),
			Vector2(-940, -3400), Vector2(-1130, -2790),
		],
	},
	{
		"name": "Pine River", "width": [4.0, 24.0],
		"points": [
			Vector2(-370, -5170), Vector2(480, -5620), Vector2(1430, -5620), Vector2(1770, -5000),
			Vector2(2380, -5000), Vector2(3040, -5170), Vector2(3510, -5170),
		],
	},
	{
		"name": "Salmon River", "width": [3.0, 13.0],
		"points": [
			Vector2(200, -7070), Vector2(1050, -7760), Vector2(2000, -8540), Vector2(2380, -9380),
			Vector2(2470, -10060),
		],
	},
	{
		"name": "The Long Lake", "width": [50.0, 100.0], "level": 0.0,
		"points": [
			Vector2(-940, -7070), Vector2(-620, -7520), Vector2(-180, -8120), Vector2(160, -8640),
			Vector2(480, -8990), Vector2(860, -9240),
		],
	},
	{
		"name": "Mill River", "width": [3.0, 22.0],
		"points": [
			Vector2(4460, 4730), Vector2(3610, 4890), Vector2(3040, 5050), Vector2(2660, 5050),
			Vector2(2470, 4730), Vector2(2090, 4570),
		],
	},
	{
		"name": "Fell River", "width": [3.0, 14.0],
		"points": [
			Vector2(3610, 1510), Vector2(3130, 760), Vector2(2700, 40), Vector2(2280, -130),
			Vector2(1620, 100),
		],
	},
	{
		"name": "Green River", "width": [5.0, 34.0],
		"points": [
			Vector2(-6810, 2320), Vector2(-6910, 3770), Vector2(-6810, 5050), Vector2(-7380, 6310),
			Vector2(-8040, 7190), Vector2(-8800, 7310), Vector2(-9750, 7410), Vector2(-10600, 7500),
		],
	},
	{
		"name": "Harbour River", "width": [3.0, 14.0],
		"points": [
			Vector2(-4250, 5780), Vector2(-4590, 5370), Vector2(-4060, 5020), Vector2(-3590, 5050),
			Vector2(-3020, 5110),
		],
	},
	{
		"name": "Barley River", "width": [3.0, 18.0],
		"points": [
			Vector2(-5670, 5840), Vector2(-4950, 6630), Vector2(-4920, 7720), Vector2(-5010, 8490),
			Vector2(-4920, 9110),
		],
	},
	{
		"name": "Linen River", "width": [3.0, 16.0],
		"points": [
			Vector2(-3590, 2260), Vector2(-3870, 1510), Vector2(-4060, 530), Vector2(-4290, -360),
			Vector2(-4540, -1120),
		],
	},
	{
		"name": "Dark River", "width": [3.0, 15.0],
		"points": [
			Vector2(-9180, 8960), Vector2(-7850, 8870), Vector2(-6810, 8900), Vector2(-6580, 9420),
			Vector2(-6430, 9880),
		],
	},
	{
		"name": "Tin River", "width": [3.0, 12.0],
		"points": [
			Vector2(1390, 12070), Vector2(1620, 13060), Vector2(1770, 13570), Vector2(1900, 13950),
		],
	},
]

## Where the players start: the south beach beside the canyon. "heading" is 0 for north.
const START := { "at": Vector2(3100, 13165), "heading": 250.0 }

## "size" is 1 for a village and 3 for one of the three cities, which stand where the
## painting has them. The ground is evened out there.
const TOWNS: Array[Dictionary] = [
	{ "name": "Kingsmere", "at": Vector2(8020, 10800), "size": 1 },
	{ "name": "Forgewick", "at": Vector2(4650, 7780), "size": 1 },
	{ "name": "Millhaven", "at": Vector2(3770, 6120), "size": 3 },
	{ "name": "Portmere", "at": Vector2(2750, 4830), "size": 1 },
	{ "name": "Wolden", "at": Vector2(5410, 3610), "size": 1 },
	{ "name": "Blackstaithe", "at": Vector2(5120, -260), "size": 1 },
	{ "name": "Ironvale", "at": Vector2(-110, -1040), "size": 3 },
	{ "name": "Craghold", "at": Vector2(2190, -3400), "size": 1 },
	{ "name": "Greyharbour", "at": Vector2(4080, -7590), "size": 1 },
	{ "name": "Lochgate", "at": Vector2(290, -8640), "size": 1 },
	{ "name": "Gorgeport", "at": Vector2(3420, 10890), "size": 1 },
	{ "name": "Coalquay", "at": Vector2(2190, 10730), "size": 1 },
	{ "name": "Farhaven", "at": Vector2(480, 14040), "size": 1 },
	{ "name": "Reedmarch", "at": Vector2(10520, 7310), "size": 1 },
	{ "name": "Soundwater", "at": Vector2(5600, 12460), "size": 1 },
	{ "name": "Borderwick", "at": Vector2(2750, 140), "size": 1 },
	{ "name": "Chalkgate", "at": Vector2(10520, 11800), "size": 1 },
	{ "name": "Westwatch", "at": Vector2(670, 7970), "size": 1 },
	{ "name": "Nettleford", "at": Vector2(6070, 6370), "size": 1 },
	{ "name": "Eastermouth", "at": Vector2(-4480, 3570), "size": 3 },
	{ "name": "Slipway", "at": Vector2(-3120, 1090), "size": 1 },
	{ "name": "Oakwall", "at": Vector2(-5670, -230), "size": 1 },
	{ "name": "Saltquay", "at": Vector2(-8700, 5240), "size": 1 },
	{ "name": "Fordstone", "at": Vector2(-7950, 7220), "size": 1 },
	{ "name": "Southbay", "at": Vector2(-7850, 9510), "size": 1 },
	{ "name": "Firstlight", "at": Vector2(3000, 12900), "size": 1 },
]

## Special places. Nothing is built there yet.
const LANDMARKS: Array[Dictionary] = [
	{ "name": "Ski lodge and cable car", "at": Vector2(1330, -7420) },
	{ "name": "Castle on a rock", "at": Vector2(-1030, -5510) },
	{ "name": "Dam and lake", "at": Vector2(3420, -950) },
	{ "name": "Slate mine", "at": Vector2(860, 6060) },
	{ "name": "Stone circle", "at": Vector2(4740, 11710) },
	{ "name": "Airfield", "at": Vector2(7390, 5680) },
	{ "name": "Sea power plant", "at": Vector2(11180, 8650) },
	{ "name": "Lighthouse at the far end", "at": Vector2(-2260, 14930) },
	{ "name": "Lighthouse of the north", "at": Vector2(2000, -12680) },
	{ "name": "Race road island", "at": Vector2(-280, 2230) },
	{ "name": "Broken sea bridge", "at": Vector2(-2080, 470) },
	{ "name": "Sunken tunnel", "at": Vector2(10140, 12160) },
	{ "name": "Basalt steps", "at": Vector2(-4060, -890) },
	{ "name": "Radio masts", "at": Vector2(4460, 2490) },
	{ "name": "Army base", "at": Vector2(1520, 9110) },
	{ "name": "Container port", "at": Vector2(10330, 9270) },
	{ "name": "Motorway knot", "at": Vector2(4930, 7410) },
	{ "name": "Prison on the moor", "at": Vector2(770, 13510) },
	{ "name": "Cliff edge monastery", "at": Vector2(-10600, 8830) },
	{ "name": "Round tower", "at": Vector2(-6720, 5210) },
	{ "name": "Sea stacks", "at": Vector2(-3400, -8820) },
	{ "name": "Oil yard", "at": Vector2(200, -9600) },
]

## Places shaped by hand. RAISE lifts a hill ("height" metres, flat in the middle), PAVE
## makes a level yard at the height of the nearest road, CLEAR keeps trees and rocks away,
## and LOWER cuts high ground down to about "height". "to" makes it a strip, not a circle.
enum Spot { RAISE, PAVE, CLEAR, LOWER }
const SPOTS: Array[Dictionary] = [
	# Passes, so that the main roads can cross the mountains.
	# The high pass.
	{ "kind": Spot.LOWER, "at": Vector2(670, -5620), "to": Vector2(100, -6550), "reach": 460.0, "height": 150.0 },
	# The high pass.
	{ "kind": Spot.LOWER, "at": Vector2(100, -6550), "to": Vector2(480, -7420), "reach": 420.0, "height": 150.0 },
	# The border pass.
	{ "kind": Spot.LOWER, "at": Vector2(1810, -950), "to": Vector2(1200, -2020), "reach": 420.0, "height": 95.0 },
	# The moor pass.
	{ "kind": Spot.LOWER, "at": Vector2(4270, 4190), "to": Vector2(5070, 3810), "reach": 380.0, "height": 70.0 },
]

## The builder finds its own way between these points, around steep ground. Paved roads get
## a bridge over water. Dirt tracks ride through rivers.
const ROADS: Array[Dictionary] = [
	{
		"name": "North Highway", "paved": true,
		"points": [
			Vector2(8020, 10800), Vector2(7680, 8650), Vector2(7110, 7250), Vector2(6070, 6370),
			Vector2(5780, 4890), Vector2(5410, 3610), Vector2(5410, 1680), Vector2(5120, -260),
			Vector2(4740, -1620), Vector2(3890, -3130), Vector2(2190, -3400),
		],
	},
	{
		"name": "West Highway", "paved": true,
		"points": [
			Vector2(8020, 10800), Vector2(6640, 9420), Vector2(4650, 7780), Vector2(3800, 6150),
			Vector2(3770, 6120), Vector2(3100, 2810), Vector2(2750, 140), Vector2(1770, -950),
			Vector2(1240, -1950), Vector2(-110, -1040),
		],
	},
	{
		"name": "Gorge Road", "paved": true,
		"points": [
			Vector2(8020, 10800), Vector2(6160, 10800), Vector2(4650, 10640), Vector2(3420, 10890),
			Vector2(3040, 10340), Vector2(2190, 10730), Vector2(670, 10030), Vector2(-1030, 9730),
		],
	},
	{
		"name": "Coast Road", "paved": true,
		"points": [
			Vector2(3420, 10890), Vector2(2380, 12310), Vector2(1520, 13150), Vector2(480, 14040),
			Vector2(-1030, 14250), Vector2(-2170, 14840),
		],
	},
	{
		"name": "South Road", "paved": true,
		"points": [
			Vector2(1520, 13150), Vector2(3610, 12910), Vector2(5600, 12460), Vector2(7870, 12550),
			Vector2(10520, 11800), Vector2(8020, 10800),
		],
	},
	{
		"name": "Marsh Road", "paved": true,
		"points": [
			Vector2(8020, 10800), Vector2(9290, 9730), Vector2(10240, 8960), Vector2(10520, 7310),
			Vector2(9100, 7160), Vector2(8060, 6940), Vector2(6070, 6370),
		],
	},
	{
		"name": "Moor Road", "paved": true,
		"points": [
			Vector2(2750, 4830), Vector2(3770, 6120), Vector2(4550, 4090), Vector2(5410, 3610),
			Vector2(6450, 3130), Vector2(7390, 2320),
		],
	},
	{
		"name": "Belt Road", "paved": true,
		"points": [
			Vector2(-110, -1040), Vector2(2190, -3400),
		],
	},
	{
		"name": "High Road", "paved": true,
		"points": [
			Vector2(2190, -3400), Vector2(1710, -3970), Vector2(1620, -5070), Vector2(670, -5680),
			Vector2(100, -6550), Vector2(390, -7310), Vector2(960, -7940), Vector2(290, -8640),
			Vector2(-180, -9600), Vector2(390, -10410), Vector2(2000, -12210),
		],
	},
	{
		"name": "Granite Road", "paved": true,
		"points": [
			Vector2(1620, -5070), Vector2(2750, -5680), Vector2(3700, -6550), Vector2(4080, -7590),
			Vector2(2750, -8820), Vector2(1620, -9170), Vector2(290, -8640),
		],
	},
	{
		"name": "Glen Road", "paved": true,
		"points": [
			Vector2(-110, -1040), Vector2(-470, -4310), Vector2(-1220, -5680), Vector2(-1320, -6550),
			Vector2(-840, -7590), Vector2(290, -8640),
		],
	},
	{
		"name": "Slate Road", "paved": true,
		"points": [
			Vector2(670, 10030), Vector2(100, 8960), Vector2(670, 7970), Vector2(860, 6780),
			Vector2(480, 5680), Vector2(2000, 5460), Vector2(2750, 4830),
		],
	},
	{
		"name": "Sea Bridge Road", "paved": true,
		"points": [
			Vector2(2750, 140), Vector2(860, -130), Vector2(-1030, 40), Vector2(-3120, 1090),
		],
	},
	{
		"name": "Bridge Link", "paved": true,
		"points": [
			Vector2(-110, -1040), Vector2(-1030, 40),
		],
	},
	{
		"name": "Linen Road", "paved": true,
		"points": [
			Vector2(-3120, 1090), Vector2(-3780, 2490), Vector2(-3870, 3770), Vector2(-4480, 3570),
		],
	},
	{
		"name": "Green Road", "paved": true,
		"points": [
			Vector2(-4480, 3570), Vector2(-5580, 4890), Vector2(-6720, 4830), Vector2(-7850, 5140),
			Vector2(-8700, 5240),
		],
	},
	{
		"name": "Barley Road", "paved": true,
		"points": [
			Vector2(-4480, 3570), Vector2(-4820, 6000), Vector2(-5770, 7410), Vector2(-7090, 8490),
			Vector2(-7850, 9510),
		],
	},
	{
		"name": "Salt Road", "paved": true,
		"points": [
			Vector2(-7850, 9510), Vector2(-8040, 8340), Vector2(-7950, 7220), Vector2(-8520, 6310),
			Vector2(-8700, 5240), Vector2(-8610, 3610), Vector2(-7760, 2160), Vector2(-7000, 1020),
			Vector2(-5670, -230), Vector2(-4820, 40), Vector2(-3120, 1090),
		],
	},
	{
		"name": "Ridge Track", "paved": false,
		"points": [
			Vector2(3770, 6120), Vector2(4270, 3450), Vector2(4270, 2320), Vector2(3890, 1190),
			Vector2(3890, 200), Vector2(3510, -1120), Vector2(3130, -2120),
		],
	},
	{
		"name": "Fell Track", "paved": false,
		"points": [
			Vector2(2750, 140), Vector2(2380, 1020), Vector2(2560, 1840), Vector2(3100, 2810),
		],
	},
	{
		"name": "Westwatch Track", "paved": false,
		"points": [
			Vector2(2750, 7100), Vector2(1810, 7560), Vector2(670, 7970),
		],
	},
	{
		"name": "North Track", "paved": false,
		"points": [
			Vector2(290, -8640), Vector2(-1030, -9170), Vector2(-1790, -9700), Vector2(-1410, -11130),
			Vector2(-280, -12210), Vector2(2000, -12210),
		],
	},
	{
		"name": "Ski Track", "paved": false,
		"points": [
			Vector2(390, -7310), Vector2(1330, -7420), Vector2(2190, -7240), Vector2(4080, -7590),
		],
	},
	{
		"name": "Island Track", "paved": false,
		"points": [
			Vector2(-1320, -6550), Vector2(-2080, -7420), Vector2(-2360, -8010), Vector2(-3310, -8290),
			Vector2(-3690, -8640),
		],
	},
	{
		"name": "Moorland Track", "paved": false,
		"points": [
			Vector2(1520, 13150), Vector2(770, 13510), Vector2(480, 14040),
		],
	},
	{
		"name": "Chalk Track", "paved": false,
		"points": [
			Vector2(5600, 12460), Vector2(4840, 11710), Vector2(4650, 10640),
		],
	},
	{
		"name": "West Cliff Track", "paved": false,
		"points": [
			Vector2(-7850, 9510), Vector2(-9370, 9730), Vector2(-10500, 9270), Vector2(-9940, 8490),
			Vector2(-7950, 7220),
		],
	},
	{
		"name": "Bog Track", "paved": false,
		"points": [
			Vector2(-6720, 4830), Vector2(-6720, 6150), Vector2(-5770, 7410),
		],
	},
	{
		"name": "Lake Track", "paved": false,
		"points": [
			Vector2(-8700, 5240), Vector2(-10130, 4570), Vector2(-9750, 3450), Vector2(-8610, 3610),
		],
	},
	{
		"name": "Dune Run Track", "paved": false,
		"points": [
			Vector2(7330, 11050), Vector2(7330, 11600),
		],
	},
	{
		"name": "Snakepit Track", "paved": false,
		"points": [
			Vector2(-9290, 9740), Vector2(-9250, 9440),
		],
	},
	{
		"name": "Beach Track", "paved": false,
		"points": [
			Vector2(3600, 12870), Vector2(3000, 12900), Vector2(3100, 13120),
		],
	},
	{
		"name": "Race Road", "paved": true,
		"points": [
			Vector2(-280, 2490), Vector2(-620, 2420), Vector2(-370, 1940), Vector2(-10, 2000),
			Vector2(-180, 2390),
		],
	},
]
