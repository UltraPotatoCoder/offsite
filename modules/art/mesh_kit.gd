extends RefCounted
## Small building blocks for making models in code: tubes, boxes, rocks and leaf cards.
## Everything is flat shaded unless it says otherwise, to get the chunky painted look.
## Colours are stored per corner, and the "painted" shader adds brush marks on top.

const LEAF_CELLS := 4.0

## Corners per material name.
var _parts: Dictionary[String, Dictionary] = {}
var random := RandomNumberGenerator.new()
## Makes versions for far away: plain boxes, thin tubes and no ivy.
var simple := false


func _init(random_seed := 1) -> void:
	random.seed = random_seed


func triangle(part: String, a: Vector3, b: Vector3, c: Vector3, colour: Color,
		uvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), normals := PackedVector3Array()) -> void:
	var data := _part(part)
	if normals.is_empty():
		var normal := (c - a).cross(b - a).normalized()
		normals = PackedVector3Array([normal, normal, normal])
	data["vertices"].append_array([a, b, c])
	data["normals"].append_array(normals)
	data["colours"].append_array([colour, colour, colour])
	data["uvs"].append_array(uvs)


## Corners go round clockwise when seen from outside.
func quad(part: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	triangle(part, a, b, c, colour)
	triangle(part, a, c, d, colour)


## A box with its edges cut off, so they catch the light.
func box(part: String, place: Transform3D, size: Vector3, colour: Color, bevel := 0.04) -> void:
	if simple or bevel <= 0.0:
		block(part, place, size, colour)
		return
	var half := size / 2.0
	bevel = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.45)
	var inner := half - Vector3.ONE * bevel
	var edge := colour.lightened(0.10)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var p := Vector3.ZERO
				p[axis] = side * half[axis]
				p[u] = corner.x * inner[u]
				p[v] = corner.y * inner[v]
				corners.append(place * p)
			if side > 0.0:
				quad(part, corners[0], corners[1], corners[2], corners[3], colour)
			else:
				quad(part, corners[3], corners[2], corners[1], corners[0], colour)
		# The four edges that run along this axis.
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				var b := Vector3.ZERO
				a[u] = su * half[u]
				a[v] = sv * inner[v]
				b[u] = su * inner[u]
				b[v] = sv * half[v]
				var low := Vector3.ZERO
				low[axis] = -inner[axis]
				var high := -low
				if su * sv > 0.0:
					quad(part, place * (a + low), place * (a + high), place * (b + high), place * (b + low), edge)
				else:
					quad(part, place * (b + low), place * (b + high), place * (a + high), place * (a + low), edge)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				var a := place * (s * Vector3(half.x, inner.y, inner.z))
				var b := place * (s * Vector3(inner.x, half.y, inner.z))
				var c := place * (s * Vector3(inner.x, inner.y, half.z))
				if sx * sy * sz > 0.0:
					triangle(part, a, c, b, edge)
				else:
					triangle(part, a, b, c, edge)


## A plain box. "open" leaves out faces nobody can see: any of "x", "-x", "y", "-y", "z", "-z".
func block(part: String, place: Transform3D, size: Vector3, colour: Color, open: Array[String] = []) -> void:
	const NAMES := "xyz"
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			if ("-" if side < 0.0 else "") + NAMES[axis] in open:
				continue
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var p := Vector3.ZERO
				p[axis] = side
				p[(axis + 1) % 3] = corner.x
				p[(axis + 2) % 3] = corner.y
				corners.append(place * (p * size / 2.0))
			if side < 0.0:
				corners.reverse()
			quad(part, corners[0], corners[1], corners[2], corners[3], colour)


## A skin over a row of outlines, each with the same number of points, closed at both ends.
## The points go round counterclockwise when seen from the first end.
func loft(part: String, place: Transform3D, outlines: Array[PackedVector3Array], colour: Color) -> void:
	for i in outlines.size() - 1:
		var a := outlines[i]
		var b := outlines[i + 1]
		for k in a.size():
			var n := (k + 1) % a.size()
			quad(part, place * a[k], place * a[n], place * b[n], place * b[k], colour)
	for k in range(1, outlines[0].size() - 1):
		var first := outlines[0]
		var last := outlines[-1]
		triangle(part, place * first[0], place * first[k + 1], place * first[k], colour)
		triangle(part, place * last[0], place * last[k], place * last[k + 1], colour)


## Ivy along an edge: leafy clumps on top and strands hanging down in front.
## "out" points away from the wall.
func ivy(from: Vector3, to: Vector3, out: Vector3, longest: float, thickness := 1.0) -> void:
	if simple:
		return
	const CLUMP := Vector2i(0, 2)
	const STRANDS := Vector2i(1, 2)
	var along := (to - from).normalized()
	var steps := maxi(int(from.distance_to(to) * thickness / 0.55), 1)
	for i in steps:
		var place := from.lerp(to, (i + random.randf()) / steps)
		# Ivy grows in patches.
		var patch := sin(place.x * 0.9 + place.z * 0.7 + 1.3) + 0.6 * sin(place.x * 0.37 - place.z * 0.53)
		if patch < random.randf_range(-1.2, 0.5):
			continue
		var tone := Color.WHITE * random.randf_range(0.72, 1.05)
		tone.a = 1.0
		var size := random.randf_range(0.45, 0.85)
		var tilt := along.rotated(out, random.randf_range(-0.5, 0.5))
		var up := (Vector3.UP * 0.7 + out * random.randf_range(0.1, 0.9)).normalized()
		card(CLUMP, place + out * 0.12 + Vector3.UP * 0.1, tilt * size, up * size, tone, place - out - Vector3.UP)
		var length := longest * random.randf_range(0.25, 1.0) * clampf(0.6 + 0.4 * patch, 0.3, 1.0)
		if length > 0.4:
			card(STRANDS, place + out * random.randf_range(0.10, 0.28) + Vector3.DOWN * length / 2.0,
					along * minf(length * 0.42, 0.8), Vector3.UP * length / 2.0, tone, place - out * 2.0)


## A round bar along a line of points. Normals are smooth around it.
func tube(part: String, points: PackedVector3Array, radii: PackedFloat32Array, sides: int, colour: Color,
		top_colour := Color(-1, 0, 0), capped := true) -> void:
	if top_colour.r < 0.0:
		top_colour = colour
	if simple:
		sides = clampi(sides / 2, 3, 6)
	var side := Vector3.RIGHT
	var rings: Array[PackedVector3Array] = []
	var outward: Array[PackedVector3Array] = []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if absf(side.dot(along)) > 0.95:
			side = Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.UP
		side = (side - along * side.dot(along)).normalized()
		var other := along.cross(side)
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for k in sides:
			var angle := TAU * k / sides
			var way := side * cos(angle) + other * sin(angle)
			ring.append(points[i] + way * radii[i])
			out.append(way)
		rings.append(ring)
		outward.append(out)
	for i in points.size() - 1:
		var low := colour.lerp(top_colour, float(i) / (points.size() - 1))
		for k in sides:
			var n := (k + 1) % sides
			var no_uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			triangle(part, rings[i][k], rings[i + 1][n], rings[i + 1][k], low, no_uv,
					PackedVector3Array([outward[i][k], outward[i + 1][n], outward[i + 1][k]]))
			triangle(part, rings[i][k], rings[i][n], rings[i + 1][n], low, no_uv,
					PackedVector3Array([outward[i][k], outward[i][n], outward[i + 1][n]]))
	if capped:
		for k in sides:
			var n := (k + 1) % sides
			triangle(part, points[-1], rings[-1][n], rings[-1][k], top_colour)
			triangle(part, points[0], rings[0][k], rings[0][n], colour)


func cylinder(part: String, from: Vector3, to: Vector3, radius: float, colour: Color, sides := 10, top_radius := -1.0) -> void:
	tube(part, PackedVector3Array([from, to]), PackedFloat32Array([radius, radius if top_radius < 0.0 else top_radius]), sides, colour)


## A ball cut flat by random planes, which gives a rock with clean faces.
func rock(part: String, place: Transform3D, size: Vector3, colour: Color, detail: int, cuts := 11) -> void:
	var planes: Array[Plane] = []
	for i in cuts:
		var way := Vector3(random.randfn(), random.randfn() * 0.8, random.randfn()).normalized()
		planes.append(Plane(way, random.randf_range(0.52, 0.86)))
	planes.append(Plane(Vector3.UP.rotated(Vector3.RIGHT, 0.15), 0.62))
	var faces := _ball(detail)
	for i in range(0, faces.size(), 3):
		var corners: Array[Vector3] = []
		for k in 3:
			var p := faces[i + k]
			for plane in planes:
				var over := plane.distance_to(p)
				if over > 0.0:
					p -= plane.normal * over
			corners.append(place * (p * size))
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]).length() < 0.0001:
			continue
		var tone := colour
		var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		tone = tone.lightened(0.10 * maxf(normal.y, 0.0)).darkened(0.14 * maxf(-normal.y, 0.0))
		triangle(part, corners[0], corners[1], corners[2], tone)


## One picture of the leaf atlas on a flat card. The light treats it as part of a round
## crown around "crown", so the whole tree shades softly.
func card(cell: Vector2i, centre: Vector3, right: Vector3, up: Vector3, colour: Color, crown: Vector3,
		part := "leaves") -> void:
	var corners := [centre - right - up, centre - right + up, centre + right + up, centre + right - up]
	var uv := Vector2(cell) / LEAF_CELLS
	var step := Vector2.ONE / LEAF_CELLS
	var pad := step * 0.004
	var uvs := [uv + Vector2(pad.x, step.y - pad.y), uv + pad, uv + Vector2(step.x - pad.x, pad.y), uv + step - pad]
	var normals: Array[Vector3] = []
	for corner: Vector3 in corners:
		normals.append(((corner - crown).normalized() + Vector3.UP * 0.35).normalized())
	for order: Array in [[0, 1, 2], [0, 2, 3]]:
		triangle(part, corners[order[0]], corners[order[1]], corners[order[2]], colour,
				PackedVector2Array([uvs[order[0]], uvs[order[1]], uvs[order[2]]]),
				PackedVector3Array([normals[order[0]], normals[order[1]], normals[order[2]]]))


## A leaf card bent along its length, for fronds. "path" runs from the stem to the tip.
func frond(cell: Vector2i, path: PackedVector3Array, half_width: float, colour: Color, crown: Vector3) -> void:
	var uv := Vector2(cell) / LEAF_CELLS
	var step := Vector2.ONE / LEAF_CELLS
	for i in path.size() - 1:
		var along := (path[i + 1] - path[i]).normalized()
		var side := along.cross(Vector3.UP).normalized() * half_width
		var a := path[i] - side
		var b := path[i + 1] - side
		var c := path[i + 1] + side
		var d := path[i] + side
		var low := uv.y + step.y * (1.0 - float(i) / (path.size() - 1))
		var high := uv.y + step.y * (1.0 - float(i + 1) / (path.size() - 1))
		var normal := (side.cross(along).normalized() + Vector3.UP + (path[i] - crown).normalized() * 0.5).normalized()
		var normals := PackedVector3Array([normal, normal, normal])
		triangle("leaves", a, b, c, colour, PackedVector2Array([Vector2(uv.x, low), Vector2(uv.x, high), Vector2(uv.x + step.x, high)]), normals)
		triangle("leaves", a, c, d, colour, PackedVector2Array([Vector2(uv.x, low), Vector2(uv.x + step.x, high), Vector2(uv.x + step.x, low)]), normals)


## Makes the mesh. Each part gets the material of the same name, in the order given.
func build(materials: Dictionary[String, Material]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for part in materials:
		if not _parts.has(part):
			continue
		var data := _parts[part]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data["vertices"]
		arrays[Mesh.ARRAY_NORMAL] = data["normals"]
		arrays[Mesh.ARRAY_COLOR] = data["colours"]
		arrays[Mesh.ARRAY_TEX_UV] = data["uvs"]
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.index()
		tool.optimize_indices_for_cache()
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[part])
		mesh.surface_set_name(mesh.get_surface_count() - 1, part)
	return mesh


func _part(part: String) -> Dictionary:
	if not _parts.has(part):
		_parts[part] = {
			"vertices": PackedVector3Array(), "normals": PackedVector3Array(),
			"colours": PackedColorArray(), "uvs": PackedVector2Array(),
		}
	return _parts[part]


## Triangles of a ball, three corners each.
static func _ball(detail: int) -> PackedVector3Array:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var c: Array[Vector3] = [
		Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0),
		Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g),
		Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1),
	]
	var faces := PackedVector3Array()
	for index: int in [0, 5, 11, 0, 1, 5, 0, 7, 1, 0, 10, 7, 0, 11, 10, 1, 9, 5, 5, 4, 11, 11, 2, 10, 10, 6, 7, 7, 8, 1,
			3, 4, 9, 3, 2, 4, 3, 6, 2, 3, 8, 6, 3, 9, 8, 4, 5, 9, 2, 11, 4, 6, 10, 2, 8, 7, 6, 9, 1, 8]:
		faces.append(c[index].normalized())
	for pass_ in detail:
		var finer := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var ab := (faces[i] + faces[i + 1]).normalized()
			var bc := (faces[i + 1] + faces[i + 2]).normalized()
			var ca := (faces[i + 2] + faces[i]).normalized()
			finer.append_array([faces[i], ab, ca, ab, faces[i + 1], bc, ca, bc, faces[i + 2], ab, bc, ca])
		faces = finer
	return faces
