"""Builds survivor.glb, the player character. Run with Blender 5.3:

    blender --background --python modules/player/models/build_survivor.py

There is no skeleton. Every limb is its own node that turns at its joint, so the game
can pose it from a script, let it fall as a ragdoll, and swap one piece of clothing:
head (Head, Hair, Helmet), torso (Hips, Chest, UpperArm*, LowerArm*), hands (Hand*),
legs (Thigh*, Shin*) and feet (Foot*).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "art", "blender"))
from lowpoly import Part, export, material, start  # noqa: E402

start()
SKIN = material("Skin", "b9835f", 0.8)
HAIR = material("Hair", "3a2a1f", 0.95)
EYES = material("Eyes", "1d1b1a", 0.5)
JACKET = material("Jacket", "5c5a41", 0.9)
SHIRT = material("Shirt", "a59b84", 0.9)
TROUSERS = material("Trousers", "3f4a58", 0.9)
LEATHER = material("Leather", "4a3323", 0.8)
SOLE = material("Sole", "25221f", 0.95)
PACK = material("Pack", "6b5a3e", 0.9)
METAL = material("Buckle", "9a9486", 0.4, 0.6)
HELMET = material("Helmet", "d3ccbd", 0.5)
VISOR = material("Visor", "1f2a30", 0.15, 0.2)
ACCENT = material("Accent", "b3261b", 0.8)


def level(z, x, y, half_width, half_depth):
    """One eight-sided outline of a limb or torso, at height z."""
    w, d = half_width, half_depth
    return [(x + a, y + b, z) for a, b in ((w * 0.5, d), (w, d * 0.45), (w, -d * 0.45), (w * 0.5, -d),
            (-w * 0.5, -d), (-w, -d * 0.45), (-w, d * 0.45), (-w * 0.5, d))]


def stack(part, levels, mat, bevel=0.0):
    points = [p for ring in levels for p in ring]
    n = len(levels[0])
    faces = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i)
            for r in range(len(levels) - 1) for i in range(n)]
    faces += [tuple(range(n)), tuple((len(levels) - 1) * n + i for i in range(n))]
    part.add(points, faces, mat, bevel)


hips = Part("Hips", None, (0, 0, 0.95))
stack(hips, [level(0.82, 0, 0, 0.12, 0.10), level(0.89, 0, -0.005, 0.175, 0.125), level(1.02, 0, 0, 0.165, 0.115),
        level(1.08, 0, 0, 0.155, 0.105)], TROUSERS)
stack(hips, [level(1.025, 0, 0, 0.172, 0.122), level(1.065, 0, 0, 0.168, 0.118)], LEATHER)
hips.box((0, 0.122, 1.045), (0.05, 0.014, 0.036), METAL, 0.004)

chest = Part("Chest", hips, (0, 0, 1.08))
stack(chest, [level(0.985, 0, 0, 0.190, 0.140), level(1.10, 0, 0, 0.178, 0.130), level(1.27, 0, 0.005, 0.205, 0.140),
        level(1.39, 0, 0, 0.215, 0.125), level(1.445, 0, -0.01, 0.13, 0.085)], JACKET)
# Open front with the shirt behind it, collar, pockets and scarf
chest.plate([(0.150, 1.00), (0.150, 1.27), (0.120, 1.42), (0.09, 1.42), (0.09, 1.00)], -0.032, 0.032, SHIRT, 0.0, 0.0)
for side in (1, -1):
    chest.box((side * 0.052, 0.140, 1.13), (0.034, 0.030, 0.27), JACKET, 0.006, (-0.03, 0, 0))
    chest.box((side * 0.115, 0.134, 1.24), (0.075, 0.022, 0.075), JACKET, 0.006, (0, 0, -side * 0.12))
    chest.box((side * 0.115, 0.136, 1.27), (0.080, 0.026, 0.022), LEATHER, 0.004, (0, 0, -side * 0.12))
    # Backpack straps
    chest.tube([(side * 0.115, -0.10, 1.10), (side * 0.165, 0.10, 1.16), (side * 0.135, 0.145, 1.30),
            (side * 0.115, 0.05, 1.435), (side * 0.10, -0.11, 1.40)], 0.013, LEATHER, 4)
stack(chest, [level(1.405, 0, 0.0, 0.115, 0.105), level(1.455, 0, 0.01, 0.110, 0.105), level(1.495, 0, 0.005, 0.080, 0.078)],
        ACCENT)
chest.box((0.045, 0.125, 1.375), (0.055, 0.02, 0.10), ACCENT, 0.006, (0.15, 0, 0.12))

pack = Part("Backpack", chest, (0, -0.13, 1.25))
pack.box((0, -0.205, 1.235), (0.27, 0.14, 0.32), PACK, 0.03)
pack.box((0, -0.290, 1.18), (0.19, 0.05, 0.15), PACK, 0.015)
pack.box((0, -0.215, 1.395), (0.28, 0.17, 0.045), LEATHER, 0.015)
pack.tube([(-0.16, -0.205, 1.45), (0.16, -0.205, 1.45)], 0.052, SHIRT, 8)
for side in (1, -1):
    pack.box((side * 0.075, -0.300, 1.30), (0.022, 0.018, 0.17), LEATHER, 0.003)

head = Part("Head", chest, (0, 0, 1.46))
head.tube([(0, -0.005, 1.43), (0, 0.005, 1.55)], 0.055, SKIN, 8)
head.loft([
    (-0.095, [(0, 1.74), (0.050, 1.73), (0.068, 1.65), (0.045, 1.57), (0, 1.56)]),
    (-0.030, [(0, 1.785), (0.066, 1.765), (0.086, 1.66), (0.066, 1.55), (0, 1.535)]),
    (0.050, [(0, 1.785), (0.066, 1.765), (0.086, 1.655), (0.068, 1.54), (0, 1.52)]),
    (0.100, [(0, 1.755), (0.054, 1.74), (0.070, 1.645), (0.048, 1.53), (0, 1.505)]),
    (0.116, [(0, 1.725), (0.040, 1.715), (0.052, 1.64), (0.030, 1.535), (0, 1.515)]),
], SKIN)
head.loft([(0.105, [(0, 1.665), (0.012, 1.66), (0.018, 1.61), (0, 1.602)]),
        (0.145, [(0, 1.625), (0.008, 1.622), (0.012, 1.612), (0, 1.608)])], SKIN)
for side in (1, -1):
    head.box((side * 0.034, 0.113, 1.655), (0.022, 0.012, 0.014), EYES, 0.0)
    head.box((side * 0.034, 0.115, 1.683), (0.038, 0.016, 0.011), HAIR, 0.0, (0, side * 0.10, 0))
    head.box((side * 0.086, 0.005, 1.645), (0.018, 0.034, 0.050), SKIN, 0.004)
# Short beard
head.loft([(0.015, [(0, 1.560), (0.074, 1.585), (0.078, 1.560), (0.060, 1.525), (0, 1.510)]),
        (0.100, [(0, 1.575), (0.056, 1.580), (0.060, 1.560), (0.044, 1.515), (0, 1.492)]),
        (0.126, [(0, 1.568), (0.034, 1.570), (0.036, 1.555), (0.028, 1.518), (0, 1.500)])], HAIR)
head.box((0, 0.128, 1.562), (0.036, 0.006, 0.007), SKIN, 0.0)

hair = Part("Hair", head, (0, 0, 1.70))
hair.loft([
    (-0.120, [(0, 1.755), (0.055, 1.74), (0.072, 1.66), (0.050, 1.565), (0, 1.555)]),
    (-0.045, [(0, 1.822), (0.074, 1.795), (0.098, 1.69), (0.090, 1.615), (0, 1.62)]),
    (0.030, [(0, 1.832), (0.076, 1.805), (0.097, 1.725), (0.090, 1.690), (0, 1.70)]),
    (0.105, [(0, 1.812), (0.062, 1.795), (0.078, 1.735), (0.066, 1.712), (0, 1.722)]),
    (0.132, [(0, 1.770), (0.040, 1.762), (0.048, 1.735), (0.040, 1.722), (0, 1.730)]),
], HAIR)

helmet = Part("Helmet", head, (0, 0, 1.60))
Z = 0.045
helmet.loft([(y, [(x, z + Z) for x, z in half]) for y, half in [
    (-0.135, [(0, 1.68), (0.055, 1.67), (0.075, 1.61), (0.055, 1.55), (0, 1.54)]),
    (-0.075, [(0, 1.755), (0.085, 1.735), (0.125, 1.63), (0.10, 1.50), (0, 1.48)]),
    (0.035, [(0, 1.775), (0.09, 1.75), (0.135, 1.63), (0.11, 1.47), (0, 1.45)]),
    (0.120, [(0, 1.735), (0.075, 1.71), (0.115, 1.62), (0.095, 1.455), (0, 1.44)]),
    (0.155, [(0, 1.685), (0.055, 1.67), (0.085, 1.62), (0.075, 1.465), (0, 1.45)])]], HELMET)
helmet.loft([(y, [(x, z + Z) for x, z in half]) for y, half in [
    (0.030, [(0, 1.69), (0.125, 1.68), (0.150, 1.63), (0.135, 1.575), (0, 1.565)]),
    (0.125, [(0, 1.69), (0.110, 1.68), (0.130, 1.63), (0.115, 1.575), (0, 1.565)]),
    (0.175, [(0, 1.675), (0.065, 1.665), (0.085, 1.625), (0.075, 1.580), (0, 1.572)])]], VISOR)
helmet.loft([(y, [(x, z + Z) for x, z in half]) for y, half in [
    (0.130, [(0, 1.560), (0.090, 1.555), (0.100, 1.52), (0.075, 1.460), (0, 1.445)]),
    (0.225, [(0, 1.535), (0.035, 1.530), (0.042, 1.505), (0.032, 1.475), (0, 1.468)])]], HELMET)
helmet.loft([(0.06, [(0, 1.830), (0.095, 1.800), (0.110, 1.770), (0, 1.795)]),
        (0.27, [(0, 1.810), (0.060, 1.795), (0.070, 1.783), (0, 1.795)])], ACCENT)
helmet.loft([(-0.138, [(0, 1.735), (0.022, 1.733), (0.022, 1.645), (0, 1.645)]),
        (-0.075, [(0, 1.808), (0.028, 1.803), (0.028, 1.745), (0, 1.745)]),
        (0.060, [(0, 1.828), (0.028, 1.823), (0.028, 1.745), (0, 1.745)])], ACCENT)

limbs = []
for name, s in (("Left", -1), ("Right", 1)):
    upper = Part("UpperArm" + name, chest, (s * 0.205, 0, 1.39))
    stack(upper, [level(1.435, s * 0.190, 0, 0.045, 0.050), level(1.38, s * 0.212, 0, 0.070, 0.075),
            level(1.25, s * 0.222, 0, 0.058, 0.064), level(1.10, s * 0.228, 0, 0.050, 0.055)], JACKET)
    lower = Part("LowerArm" + name, upper, (s * 0.228, 0, 1.12))
    stack(lower, [level(1.155, s * 0.228, 0, 0.048, 0.053), level(1.06, s * 0.230, 0.005, 0.054, 0.058),
            level(0.905, s * 0.232, 0.010, 0.040, 0.045)], JACKET)
    stack(lower, [level(0.925, s * 0.232, 0.010, 0.046, 0.051), level(0.890, s * 0.232, 0.010, 0.045, 0.050)], LEATHER)
    hand = Part("Hand" + name, lower, (s * 0.232, 0.01, 0.88))
    stack(hand, [level(0.895, s * 0.232, 0.010, 0.025, 0.032), level(0.840, s * 0.232, 0.014, 0.026, 0.046),
            level(0.775, s * 0.228, 0.020, 0.024, 0.040), level(0.745, s * 0.222, 0.022, 0.018, 0.028)], SKIN)
    hand.tube([(s * 0.226, 0.045, 0.865), (s * 0.214, 0.068, 0.81)], [0.015, 0.012], SKIN, 5)

    thigh = Part("Thigh" + name, hips, (s * 0.095, 0, 0.92))
    stack(thigh, [level(0.955, s * 0.095, 0, 0.070, 0.090), level(0.86, s * 0.100, 0, 0.088, 0.100),
            level(0.66, s * 0.105, 0.005, 0.074, 0.084), level(0.48, s * 0.108, 0.005, 0.060, 0.066)], TROUSERS)
    shin = Part("Shin" + name, thigh, (s * 0.108, 0.005, 0.50))
    stack(shin, [level(0.535, s * 0.108, 0.008, 0.058, 0.066), level(0.42, s * 0.110, -0.008, 0.064, 0.072),
            level(0.245, s * 0.112, -0.012, 0.060, 0.066)], TROUSERS)
    shin.box((s * 0.108, 0.070, 0.50), (0.075, 0.022, 0.095), PACK, 0.01)
    foot = Part("Foot" + name, shin, (s * 0.112, -0.012, 0.10))
    stack(foot, [level(0.275, s * 0.112, -0.012, 0.064, 0.072), level(0.17, s * 0.112, -0.010, 0.054, 0.064),
            level(0.09, s * 0.112, -0.005, 0.052, 0.075), level(0.03, s * 0.112, -0.005, 0.052, 0.078)], LEATHER)
    foot.loft([(-0.080, [(0, 0.095), (0.045, 0.09), (0.050, 0.03), (0, 0.03)]),
            (0.070, [(0, 0.125), (0.040, 0.11), (0.055, 0.03), (0, 0.03)]),
            (0.170, [(0, 0.085), (0.035, 0.075), (0.052, 0.03), (0, 0.03)]),
            (0.200, [(0, 0.062), (0.025, 0.055), (0.036, 0.03), (0, 0.03)])], LEATHER)
    foot.loft([(-0.088, [(0, 0.034), (0.052, 0.034), (0.052, 0.0), (0, 0.0)]),
            (0.080, [(0, 0.034), (0.060, 0.034), (0.060, 0.0), (0, 0.0)]),
            (0.206, [(0, 0.034), (0.040, 0.034), (0.040, 0.008), (0, 0.008)])], SOLE)
    # The loft helper builds around x = 0, so move the shoe under the leg.
    for vertex in foot.mesh.verts:
        if abs(vertex.co.x) <= 0.0601 and vertex.co.z < 0.13:
            vertex.co.x += s * 0.112
    limbs += [upper, lower, hand, thigh, shin, foot]

export([hips, chest, pack, head, hair, helmet] + limbs, os.path.join(HERE, "survivor.glb"))
