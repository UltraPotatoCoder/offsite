// Third step of draw_map.sh: adds roads, bridges, buildings and names on top of the land.
// Names are placed by hand below, in metres: x runs east, z runs south.
const fs = require('fs');
const folder = process.argv[2] + '/';
const map = JSON.parse(fs.readFileSync(folder + 'map.json'));
const px = metres => ((metres + 8192) / 4).toFixed(1);
const line = points => points.map((p, i) => (i ? 'L' : 'M') + px(p[0]) + ' ' + px(p[2])).join('');

const text = (x, z, name, size, { colour = '#fff', weight = 700, anchor = 'middle', turn = 0, italic = false, spacing = 0 } = {}) =>
	`<text x="${px(x)}" y="${px(z)}" font-size="${size}" fill="${colour}" font-weight="${weight}" text-anchor="${anchor}" letter-spacing="${spacing}" stroke-width="${size * 0.2}"${italic ? ' font-style="italic"' : ''} transform="rotate(${turn.toFixed(1)} ${px(x)} ${px(z)})">${name}</text>`;

// A name beside a road or river, turned along with it. "part" is how far along, 0 to 1.
function along(list, name, part, size, beside, look) {
	const points = map[list].find(one => one.name == name).points;
	const i = Math.floor(part * (points.length - 1));
	const from = points[Math.max(0, i - 28)], to = points[Math.min(points.length - 1, i + 28)];
	let angle = Math.atan2(to[2] - from[2], to[0] - from[0]);
	if (Math.cos(angle) < 0) angle += Math.PI;
	return text(points[i][0] - Math.sin(angle) * beside * 4, points[i][2] + Math.cos(angle) * beside * 4, name, size, { ...look, turn: angle * 180 / Math.PI });
}

// Paved roads first. Where two roads run together, only the first is drawn.
const taken = new Set();
const square = (p, x = 0, z = 0) => (Math.round(p[0] / 24) + x) + ',' + (Math.round(p[2] / 24) + z);
const roads = [...map.roads].sort((a, b) => b.paved - a.paved);
for (const road of roads) {
	const pieces = [];
	let piece = null;
	for (const p of road.points) {
		let double = false;
		for (const x of [-1, 0, 1]) for (const z of [-1, 0, 1]) double ||= taken.has(square(p, x, z));
		if (!piece && !double) pieces.push(piece = []);
		if (piece) piece.push(p);
		if (double) piece = null;
	}
	road.points.forEach(p => taken.add(square(p)));
	const way = pieces.filter(p => p.length > 1).map(line).join('');
	road.drawn = road.paved
		? `<path d="${way}" stroke="#2a2118" stroke-width="10"/><path d="${way}" stroke="#ffd45a" stroke-width="5.5"/>`
		: `<path d="${way}" stroke="#2a2118" stroke-width="6.5" stroke-dasharray="15 9"/><path d="${way}" stroke="#fff3dc" stroke-width="4" stroke-dasharray="15 9"/>`;
}

const bridges = [];
for (const road of map.roads) {
	let bridge = null;
	road.points.forEach((p, i) => {
		if (road.bridge[i] && !bridge) bridges.push(bridge = []);
		if (road.bridge[i]) bridge.push(p); else bridge = null;
	});
}
function drawBridge(points) {
	const a = points[0], b = points[points.length - 1];
	const half = Math.max(7, Math.hypot(b[0] - a[0], b[2] - a[2]) / 8);
	const rails = `M${-half - 5} -11l5 5H${half}l5 -5M${-half - 5} 11l5 -5H${half}l5 5`;
	const turn = Math.atan2(b[2] - a[2], b[0] - a[0]) * 180 / Math.PI;
	return `<g transform="translate(${px((a[0] + b[0]) / 2)} ${px((a[2] + b[2]) / 2)}) rotate(${turn})"><path d="${rails}" stroke="#1c1512" stroke-width="7"/><path d="${rails}" stroke="#ff5a3c" stroke-width="3.5"/></g>`;
}

const SHOWN = /^(shop|flats|long_flats|office|tower|ruined_tower|spire|fuel_station|water_tower|ferris_wheel|house|barn|silo|truck|viaduct_span|viaduct_broken)$/;
const buildings = map.places.filter(one => SHOWN.test(one.what)).map(one =>
	`<path d="M${one.corners.map(c => px(c[0]) + ' ' + px(c[1])).join('L')}Z" fill="${/viaduct/.test(one.what) ? '#b9b2a4' : /spire|tower/.test(one.what) ? '#e8dcc4' : '#cfc6b4'}" stroke="#2b2824" stroke-width=".8"/>`);
const wash = `<path d="${line(map.rivers.find(r => r.dry).points)}" stroke="#7a5a30" stroke-width="5" stroke-dasharray="3 13" stroke-linecap="round" opacity=".85"/>`;

const biome = { weight: 800, spacing: 12 };
const road = { colour: '#ffe28a' }, water = { colour: '#a9e2ff', italic: true };
const names = [
	text(-5600, -4250, 'PINE FOREST', 150, biome), text(150, -6650, 'SNOW MOUNTAINS', 150, biome),
	text(5250, -3800, 'CANYON', 150, biome), text(5300, 5150, 'DESERT', 150, biome),
	text(-5000, 6500, 'WETLAND', 150, biome), text(1800, 2780, 'GREEN VALLEY', 120, { ...biome, spacing: 6 }),
	text(-5950, 2150, 'GREEN VALLEY', 100, { ...biome, spacing: 4 }), text(-2350, 1830, 'CITY', 150, biome),
	text(-7000, 7900, 'SEA', 100, { ...biome, colour: '#bfe3f5' }),
	along('roads', 'Highway', 0.72, 64, -20, road), along('roads', 'North Road', 0.14, 64, -22, road),
	along('roads', 'North Road', 0.79, 64, 74, road), along('roads', 'Canyon Road', 0.13, 64, 66, road),
	along('roads', 'Coast Road', 0.66, 64, -24, road), along('roads', 'West Road', 0.22, 64, -20, road),
	along('roads', 'Ford Track', 0.62, 54, -20), along('roads', 'Farm Track', 0.3, 54, -20),
	text(5780, -2260, 'Mine Track', 54, { turn: 34 }), along('roads', 'Dune Track', 0.45, 54, -22),
	along('roads', 'Reed Track', 0.72, 54, 62), along('roads', 'Rim Track', 0.3, 54, 62),
	along('rivers', 'Long River', 0.3, 64, -20, water), along('rivers', 'Long River', 0.64, 64, -28, water),
	along('rivers', 'Red River', 0.27, 64, -28, water), along('rivers', 'Delta Arm', 0.55, 60, -34, water),
	along('rivers', 'Snowmelt', 0.5, 60, 62, water), along('rivers', 'Dry Wash', 0.72, 54, -24, { colour: '#ffe7bd', italic: true }),
];

// Places near the start are close together, so their names stand to the side with a line.
const first = what => map.places.find(one => one.what == what).at;
const PLACES = [
	['Broken overpass', [-640, 453], -880, 190], ['Ferris wheel', first('ferris_wheel'), -880, 440], ['Lorry wreck', first('truck'), -880, 900],
	['Farm', first('barn'), 640, 250], ['Water tower', first('water_tower'), 640, 480],
	['Fuel station', first('fuel_station'), 640, 830], ['House', first('house'), 640, 1060],
];
for (const [name, at, x, z] of PLACES) {
	const left = x < at[0];
	names.push(`<path d="M${px(at[0])} ${px(at[1])}L${px(x + (left ? 25 : -25))} ${px(z - 65)}" stroke="#17120e" stroke-width="8"/><path d="M${px(at[0])} ${px(at[1])}L${px(x + (left ? 25 : -25))} ${px(z - 65)}" stroke="#fff" stroke-width="3.5"/><circle cx="${px(at[0])}" cy="${px(at[1])}" r="8" fill="#fff" stroke-width="4"/>`,
		text(x, z, name, 56, { anchor: left ? 'end' : 'start' }));
}

// Thin squares of 2 km.
const grid = [1, 2, 3, 4, 5, 6, 7].map(i => `<path d="M${i * 512} 0V4096M0 ${i * 512}H4096" stroke="#fff" stroke-opacity=".13" stroke-width="2"/>`);

fs.writeFileSync(folder + 'map.html', `<!doctype html><meta charset="utf-8"><style>* { margin: 0 } svg { display: block } text { paint-order: stroke }</style>
<svg xmlns="http://www.w3.org/2000/svg" width="4096" height="4096" font-family="Segoe UI, Arial" stroke-linejoin="round"><image href="land.png" width="4096" height="4096"/>
${grid.join('')}<g fill="none">${wash}${roads.reverse().map(one => one.drawn).join('')}</g>${buildings.join('')}<g fill="none">${bridges.map(drawBridge).join('')}</g><g stroke="#17120e">${names.join('')}</g></svg>`);
