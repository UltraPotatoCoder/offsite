"""Small helpers for building flat-faced models in Blender from a script.

Blender axes: +X is right, +Y is forward, +Z is up. After export that becomes
Godot's +X right, -Z forward, +Y up.
"""
import math
import random

import bpy
import bmesh
from mathutils import Matrix, Vector


def hex_colour(text):
    def channel(value):
        value /= 255.0
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
    return tuple(channel(int(text[i:i + 2], 16)) for i in (0, 2, 4)) + (1.0,)


def material(name, colour, roughness=0.7, metallic=0.0, alpha=1.0, glow=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = made.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = hex_colour(colour)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if alpha < 1.0:
        shader.inputs["Alpha"].default_value = alpha
        made.surface_render_method = "BLENDED"
    if glow > 0.0:
        shader.inputs["Emission Color"].default_value = hex_colour(colour)
        shader.inputs["Emission Strength"].default_value = glow
    return made


class Part:
    """One node of the finished model. Shapes are added in whole-model coordinates."""

    def __init__(self, name, parent=None, origin=(0, 0, 0), tilt=0.0):
        self.name = name
        self.frame = Matrix.Translation(origin) @ Matrix.Rotation(tilt, 4, "X")
        self.mesh = bmesh.new()
        self.materials = []
        self.parent = parent

    def add(self, points, faces, mat, bevel=0.0, smooth=False):
        """A smooth piece looks round, except over edges sharper than about 40 degrees."""
        piece = bmesh.new()
        made = [piece.verts.new(p) for p in points]
        for face in faces:
            piece.faces.new([made[i] for i in face])
        bmesh.ops.recalc_face_normals(piece, faces=piece.faces)
        if bevel > 0.0:
            sharp = [e for e in piece.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.5]
            bmesh.ops.bevel(piece, geom=sharp, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
        if mat not in self.materials:
            self.materials.append(mat)
        index = self.materials.index(mat)
        for face in piece.faces:
            face.material_index = index
            face.smooth = smooth
        if smooth:
            for edge in piece.edges:
                edge.smooth = len(edge.link_faces) == 2 and edge.calc_face_angle(0) < 0.7
        temporary = bpy.data.meshes.new("piece")
        piece.to_mesh(temporary)
        piece.free()
        self.mesh.from_mesh(temporary)
        bpy.data.meshes.remove(temporary)

    def box(self, centre, size, mat, bevel=0.01, turn=(0, 0, 0)):
        rotation = (Matrix.Rotation(turn[2], 3, "Z") @ Matrix.Rotation(turn[1], 3, "Y")
                @ Matrix.Rotation(turn[0], 3, "X"))
        points = [Vector(centre) + rotation @ Vector((x * size[0] / 2, y * size[1] / 2, z * size[2] / 2))
                for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        self.add(points, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)],
                mat, bevel)

    def tube(self, path, radius, mat, sides=6, smooth=False):
        """A pipe through the points. The radius may be one number or one per point."""
        path = [Vector(p) for p in path]
        radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(path)
        points, faces = [], []
        for i, point in enumerate(path):
            before = path[max(i - 1, 0)]
            after = path[min(i + 1, len(path) - 1)]
            along = (after - before).normalized()
            side = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((0, 1, 0))).normalized()
            other = along.cross(side)
            for s in range(sides):
                angle = math.tau * (s + 0.5) / sides
                points.append(point + (side * math.cos(angle) + other * math.sin(angle)) * radii[i])
        for i in range(len(path) - 1):
            for s in range(sides):
                n = (s + 1) % sides
                faces.append((i * sides + s, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + s))
        faces.append(tuple(range(sides)))
        faces.append(tuple((len(path) - 1) * sides + s for s in range(sides)))
        self.add(points, faces, mat, 0.0, smooth)

    def mirrored_tube(self, path, radius, mat, sides=6, smooth=False):
        self.tube(path, radius, mat, sides, smooth)
        self.tube([(-x, y, z) for x, y, z in path], radius, mat, sides, smooth)

    def ring(self, centre, profile, mat, segments=20, smooth=False):
        """Turns a closed outline of (x, radius) points around the sideways axis."""
        cx, cy, cz = centre
        points, faces, count = [], [], len(profile)
        for s in range(segments):
            angle = math.tau * s / segments
            for x, r in profile:
                points.append((cx + x, cy + r * math.cos(angle), cz + r * math.sin(angle)))
        for s in range(segments):
            n = (s + 1) % segments
            for p in range(count):
                q = (p + 1) % count
                faces.append((s * count + p, s * count + q, n * count + q, n * count + p))
        self.add(points, faces, mat, 0.0, smooth)

    def disc(self, centre, radius, width, mat, segments=14, chamfer=0.0):
        cx, cy, cz = centre
        outline = [(-width / 2, radius - chamfer), (width / 2, radius - chamfer)]
        if chamfer > 0.0:
            c = chamfer
            outline = [(-width / 2, radius - c), (-width / 2 + c, radius), (width / 2 - c, radius),
                    (width / 2, radius - c)]
        points, faces, count = [], [], len(outline)
        for s in range(segments):
            angle = math.tau * s / segments
            points += [(cx + x, cy + r * math.cos(angle), cz + r * math.sin(angle)) for x, r in outline]
        for s in range(segments):
            n = (s + 1) % segments
            faces += [(s * count + p, s * count + p + 1, n * count + p + 1, n * count + p) for p in range(count - 1)]
        faces.append(tuple(s * count for s in range(segments)))
        faces.append(tuple(s * count + count - 1 for s in range(segments)))
        self.add(points, faces, mat)

    def plate(self, outline, x_inner, x_outer, mat, shrink=0.0, bevel=0.006, both=False):
        """A panel seen from the side: (y, z) points pushed out from x_inner to x_outer.
        x_outer may be a list with one value per point, to curve the panel."""
        cy = sum(p[0] for p in outline) / len(outline)
        cz = sum(p[1] for p in outline) / len(outline)
        count = len(outline)
        outer = x_outer if isinstance(x_outer, (list, tuple)) else [x_outer] * count
        inner = x_inner if isinstance(x_inner, (list, tuple)) else [x_inner] * count
        for sign in ((1, -1) if both else (1,)):
            points = [(sign * inner[i], y, z) for i, (y, z) in enumerate(outline)]
            points += [(sign * outer[i], y + (cy - y) * shrink, z + (cz - z) * shrink)
                    for i, (y, z) in enumerate(outline)]
            hub = len(points)
            faces = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
            faces.append(tuple(range(count)))
            if isinstance(x_outer, (list, tuple)):
                points.append((sign * sum(outer) / count, cy, cz))
                faces += [(count + i, count + (i + 1) % count, hub) for i in range(count)]
                self.add(points, faces, mat)
            else:
                faces.append(tuple(range(count, 2 * count)))
                self.add(points, faces, mat, bevel)

    def loft(self, sections, mat, bevel=0.0, smooth=False):
        """Joins cross sections. Each is (y, [(x, z), ...]) for the right half, listed
        from the top middle to the bottom middle. A z may also be (z, y offset)."""
        points, faces = [], []
        rings = []
        for y, half in sections:
            right = [(x, y, z) if not isinstance(z, tuple) else (x, y + z[1], z[0]) for x, z in half]
            left = [(-x, py, pz) for x, py, pz in reversed(right) if x > 1e-6]
            rings.append(right + left)
        count = len(rings[0])
        for ring in rings:
            points += ring
        for r in range(len(rings) - 1):
            for p in range(count):
                q = (p + 1) % count
                faces.append((r * count + p, r * count + q, (r + 1) * count + q, (r + 1) * count + p))
        faces.append(tuple(range(count)))
        faces.append(tuple((len(rings) - 1) * count + p for p in range(count)))
        self.add(points, faces, mat, bevel, smooth)

    def build(self, made):
        """Moves the shapes into this node's own space and shades every face a little differently."""
        self.mesh.transform(self.frame.inverted())
        data = bpy.data.meshes.new(self.name)
        self.mesh.to_mesh(data)
        self.mesh.free()
        for mat in self.materials:
            data.materials.append(mat)
        colours = data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        picker = random.Random(self.name)
        for face in data.polygons:
            shade = 1.0 - picker.random() * 0.14
            if face.use_smooth:
                shade = 0.95
            for corner in face.loop_indices:
                height = (self.frame @ data.vertices[data.loops[corner].vertex_index].co).z
                value = shade * (0.72 + 0.28 * min(max(height / 0.9, 0.0), 1.0))
                colours.data[corner].color = (value, value, value, 1.0)
        node = bpy.data.objects.new(self.name, data)
        bpy.context.scene.collection.objects.link(node)
        if self.parent is not None:
            node.parent = made[self.parent.name]
            node.matrix_local = self.parent.frame.inverted() @ self.frame
        else:
            node.matrix_local = self.frame
        made[self.name] = node


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(parts, path, zero=(0, 0, 0)):
    """[zero] is the point in whole-model coordinates that becomes the scene's origin."""
    made = {}
    for part in parts:
        part.build(made)
        if part.parent is None:
            made[part.name].matrix_local = Matrix.Translation(-Vector(zero)) @ part.frame
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True,
            export_vertex_color="ACTIVE", export_animations=False)
    triangles = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
    print("%s: %d nodes, %d triangles" % (path, len(made), triangles))
