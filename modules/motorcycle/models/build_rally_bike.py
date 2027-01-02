"""Builds rally_bike.glb. Run with Blender 5.3:

    blender --background --python modules/motorcycle/models/build_rally_bike.py

Each Part becomes its own node, so parts can be swapped or repainted in the game.
"""
import math
import os
import sys

import bpy  # noqa: F401, it makes mathutils available

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "art", "blender"))
from mathutils import Matrix, Vector  # noqa: E402
from lowpoly import Part, export, material, start  # noqa: E402

FRONT_HUB = (0, 0.80, 0.35)
REAR_HUB = (0, -0.80, 0.345)
HEADSTOCK = (0, 0.47, 1.12)
SWING_PIVOT = (0, -0.20, 0.42)
RAKE = math.atan2(FRONT_HUB[1] - HEADSTOCK[1], HEADSTOCK[2] - FRONT_HUB[2])

start()
RED = material("PaintMain", "b3261b", 0.45)
WHITE = material("PaintSecond", "dfdacd", 0.5)
BLACK = material("Plastic", "33363a", 0.75)
SEAT = material("Seat", "26282b", 0.9)
ENGINE = material("Engine", "4a4d50", 0.55, 0.4)
METAL = material("Metal", "a3a6a6", 0.4, 0.6)
GOLD = material("ForkTube", "b98a3c", 0.35, 0.5)
RUBBER = material("Rubber", "2a2a2b", 0.95)
SCREEN = material("Windscreen", "55646b", 0.2, 0.0, 0.62)
LAMP = material("Headlight", "e8d9b0", 0.3, 0.0, 1.0, 0.35)
TAIL = material("TailLight", "a8160f", 0.4, 0.0, 1.0, 0.4)
AMBER = material("Indicator", "e08a24", 0.5)
GLASS = material("DashGlass", "14191c", 0.25)


def along_fork(t, x):
    """A point on a fork leg, 0 at the hub and 1 at the headstock."""
    return (x, FRONT_HUB[1] + (HEADSTOCK[1] - FRONT_HUB[1]) * t,
            FRONT_HUB[2] + (HEADSTOCK[2] - FRONT_HUB[2]) * t)


def curve(points, steps):
    """Puts more points on a line, so that it bends smoothly through the ones given."""
    made = []
    for i in range(len(points) - 1):
        a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for s in range(steps):
            t = s / steps
            made.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t ** 2
                    + (3 * q - p - 3 * r + u) * t ** 3) for p, q, r, u in zip(a, b, c, d)))
    return made + [tuple(points[-1])]


def rounder(sections, steps=2):
    """Loft sections with more points, both along the shape and around it."""
    count = len(sections[0][1])
    lines = [curve([(y, *half[p]) for y, half in sections], steps) for p in range(count)]
    made = []
    for s in range(len(lines[0])):
        half = curve([line[s][1:] for line in lines], steps)
        # The first and the last point are on the middle line.
        half = [(0.0 if i in (0, len(half) - 1) else max(x, 0.004), z) for i, (x, z) in enumerate(half)]
        made.append((lines[0][s][0], half))
    return made


def bolts(part, centre, radius, count, side, size=0.008, mat=None):
    """A circle of bolt heads that face sideways."""
    for i in range(count):
        a = math.tau * (i + 0.5) / count
        part.disc((centre[0] + side * 0.003, centre[1] + radius * math.cos(a), centre[2] + radius * math.sin(a)), size,
                0.010, mat or METAL, 6)


def wheel(name, parent, hub, radius, width, tilt, disc_side):
    part = Part(name, parent, hub, tilt)
    w = width / 2
    part.ring(hub, [(-w, radius - 0.070), (-w * 0.95, radius - 0.045), (-w * 0.78, radius - 0.026),
            (-w * 0.42, radius - 0.014), (w * 0.42, radius - 0.014), (w * 0.78, radius - 0.026),
            (w * 0.95, radius - 0.045), (w, radius - 0.070), (w * 0.85, radius - 0.092), (w * 0.6, radius - 0.105),
            (-w * 0.6, radius - 0.105), (-w * 0.85, radius - 0.092)], RUBBER, 36, True)
    # A raised line on the side of the tyre
    for side in (1, -1):
        part.ring(hub, [(side * w * 0.90, radius - 0.082), (side * (w + 0.004), radius - 0.076),
                (side * (w + 0.004), radius - 0.070), (side * w * 0.93, radius - 0.066)], RUBBER, 36, True)
    # Knobs: pairs in the middle, and one on each shoulder in between
    for i in range(28):
        angle = math.tau * i / 28
        for x in ((-0.25, 0.25) if i % 2 else (-0.78, 0.78)):
            r = radius - (0.013 if i % 2 else 0.029)
            lean = 0.0 if i % 2 else (0.55 if x > 0 else -0.55)
            turn = Matrix.Translation(hub) @ Matrix.Rotation(angle - math.pi / 2, 4, "X") @ Matrix.Translation(
                    (x * w, 0, r)) @ Matrix.Rotation(lean, 4, "Y")
            # Each knob gets a little narrower to the outside
            corners = [turn @ Vector((cx * w * (0.24 - 0.03 * up), cy * (0.026 - 0.004 * up), up * 0.016))
                    for cx in (-1, 1) for cy in (-1, 1) for up in (-1, 1)]
            part.add(corners, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], RUBBER)
    part.ring(hub, [(-w * 0.66, radius - 0.090), (-w * 0.58, radius - 0.090), (-w * 0.45, radius - 0.108),
            (w * 0.45, radius - 0.108), (w * 0.58, radius - 0.090), (w * 0.66, radius - 0.090),
            (w * 0.60, radius - 0.112), (w * 0.40, radius - 0.127), (-w * 0.40, radius - 0.127),
            (-w * 0.60, radius - 0.112)], BLACK, 36, True)
    part.disc(hub, 0.034, 0.17, METAL, 12, 0.008)
    for side in (1, -1):
        part.disc((hub[0] + side * 0.055, hub[1], hub[2]), 0.052, 0.018, METAL, 14, 0.005)
    for i in range(24):
        side = 1 if i % 2 else -1
        turn = 2.4 if i % 4 < 2 else -2.4
        a, b = math.tau * i / 24, math.tau * (i + turn) / 24
        end = (side * 0.008, hub[1] + (radius - 0.118) * math.cos(b), hub[2] + (radius - 0.118) * math.sin(b))
        start_at = (side * 0.055, hub[1] + 0.045 * math.cos(a), hub[2] + 0.045 * math.sin(a))
        part.tube([start_at, end], 0.0038, METAL, 4)
        near = tuple(e + (p - e) * 0.10 for p, e in zip(start_at, end))
        part.tube([near, end], 0.0065, GOLD, 4)
    part.tube([(0.012, hub[1] + radius - 0.125, hub[2]), (0.012, hub[1] + radius - 0.165, hub[2])], 0.005, BLACK, 5)
    for side in disc_side:
        part.ring((side * 0.082, hub[1], hub[2]), [(-0.004, 0.145), (0.004, 0.145), (0.004, 0.100), (-0.004, 0.100)],
                METAL, 30)
        # Dark holes through the brake disc
        for i in range(20):
            a = math.tau * i / 20
            r = 0.132 if i % 2 else 0.114
            part.disc((side * 0.082, hub[1] + r * math.cos(a), hub[2] + r * math.sin(a)), 0.006, 0.0095, BLACK, 6)
        for i in range(5):
            a = math.tau * i / 5
            part.tube([(side * 0.076, hub[1] + 0.03 * math.cos(a), hub[2] + 0.03 * math.sin(a)),
                    (side * 0.082, hub[1] + 0.105 * math.cos(a), hub[2] + 0.105 * math.sin(a))], 0.009, ENGINE, 4)
        bolts(part, (side * 0.084, hub[1], hub[2]), 0.104, 5, side, 0.007)
    return part


# --- Frame, with the red trellis at the back ---------------------------------------
frame = Part("Frame")
frame.box((0, 0.44, 1.02), (0.09, 0.09, 0.20), BLACK, 0.015, (RAKE, 0, 0))
frame.mirrored_tube([(0.05, 0.44, 1.06), (0.13, 0.20, 0.86), (0.14, -0.14, 0.76), (0.13, -0.22, 0.44)], 0.018, BLACK)
frame.mirrored_tube([(0.05, 0.45, 0.96), (0.15, 0.27, 0.60), (0.14, 0.18, 0.40)], 0.018, BLACK)
frame.mirrored_tube([(0.13, 0.20, 0.86), (0.15, 0.27, 0.60), (0.14, -0.14, 0.76)], 0.013, BLACK)
frame.mirrored_tube([(0.135, -0.12, 0.76), (0.13, -0.45, 0.80), (0.09, -0.90, 0.915)], 0.018, RED)
frame.mirrored_tube([(0.13, -0.21, 0.52), (0.13, -0.47, 0.70), (0.10, -0.80, 0.865)], 0.016, RED)
frame.mirrored_tube([(0.13, -0.21, 0.52), (0.13, -0.33, 0.785), (0.13, -0.47, 0.70), (0.12, -0.60, 0.83)], 0.012, RED)
frame.box((0, -0.60, 0.79), (0.17, 0.34, 0.04), BLACK, 0.01, (-0.24, 0, 0))
for side in (1, -1):
    frame.box((side * 0.20, -0.13, 0.365), (0.13, 0.055, 0.025), METAL, 0.006)
    for i in range(4):
        frame.box((side * (0.155 + i * 0.030), -0.13, 0.381), (0.008, 0.050, 0.010), ENGINE, 0.0)
    frame.box((side * 0.135, -0.16, 0.40), (0.02, 0.10, 0.11), BLACK, 0.006)
    frame.disc((side * 0.148, -0.19, 0.43), 0.014, 0.012, METAL, 6)
# Carriers for the side bags: a loop on each side and its two mounts
frame.mirrored_tube([(0.15, -0.44, 0.805), (0.268, -0.47, 0.84), (0.268, -0.80, 0.84), (0.268, -0.82, 0.66),
        (0.268, -0.52, 0.60), (0.268, -0.47, 0.64), (0.268, -0.47, 0.84)], 0.008, BLACK)
frame.mirrored_tube([(0.10, -0.82, 0.885), (0.268, -0.80, 0.84)], 0.008, BLACK)
# The gear lever on the left and the brake pedal on the right
frame.tube([(-0.165, -0.02, 0.375), (-0.190, 0.12, 0.372), (-0.235, 0.125, 0.372)], 0.008, METAL)
frame.tube([(-0.205, 0.124, 0.372), (-0.245, 0.125, 0.372)], 0.013, RUBBER)
frame.tube([(0.165, -0.15, 0.345), (0.215, -0.02, 0.335), (0.215, 0.10, 0.350)], 0.008, METAL)
frame.box((0.222, 0.115, 0.354), (0.050, 0.045, 0.012), METAL, 0.003)
# The battery and the airbox, seen through the frame under the seat
frame.box((0, -0.36, 0.665), (0.19, 0.16, 0.14), BLACK, 0.014)
frame.box((0, -0.36, 0.742), (0.16, 0.12, 0.020), ENGINE, 0.006)

# --- Engine and the parts around it ------------------------------------------------
engine = Part("Engine")
engine.plate([(0.24, 0.36), (0.27, 0.48), (0.14, 0.57), (-0.10, 0.58), (-0.22, 0.50), (-0.22, 0.36), (-0.10, 0.30),
        (0.14, 0.29)], -0.13, 0.13, ENGINE, 0.0, 0.02)
for side in (1, -1):
    engine.disc((side * 0.145, 0.05, 0.44), 0.105, 0.05, BLACK if side > 0 else ENGINE, 10, 0.018)
    engine.disc((side * 0.140, -0.12, 0.43), 0.075, 0.045, ENGINE, 8, 0.015)
    engine.disc((side * 0.172, 0.05, 0.44), 0.045, 0.012, METAL, 12, 0.003)
    engine.disc((side * 0.179, 0.05, 0.44), 0.020, 0.006, ENGINE, 6)
    bolts(engine, (side * 0.168, 0.05, 0.44), 0.088, 8, side)
    bolts(engine, (side * 0.160, -0.12, 0.43), 0.060, 6, side, 0.007)
    engine.box((side * 0.134, 0.20, 0.42), (0.012, 0.09, 0.07), ENGINE, 0.006, (0.2, 0, 0))
# Oil filter in front, oil filler on the right, water pump on the left
engine.tube([(0.07, 0.20, 0.35), (0.07, 0.275, 0.365)], 0.033, WHITE, 12, True)
engine.tube([(0.125, -0.06, 0.545), (0.150, -0.06, 0.575)], [0.020, 0.018], BLACK, 8)
engine.disc((-0.150, 0.17, 0.47), 0.036, 0.040, ENGINE, 10, 0.008)
# Coolant hoses from the pump to the radiator and back
engine.tube(curve([(-0.155, 0.19, 0.485), (-0.160, 0.27, 0.53), (-0.135, 0.33, 0.58), (-0.110, 0.365, 0.62)], 3), 0.014,
        RUBBER, 7, True)
engine.tube(curve([(0.105, 0.35, 0.80), (0.125, 0.27, 0.78), (0.110, 0.15, 0.70), (0.085, 0.09, 0.66)], 3), 0.014,
        RUBBER, 7, True)


def cylinder(base, angle, length):
    for i in range(7):
        t = 0.05 + length * i / 7
        engine.box((0, base[0] + math.sin(angle) * t, base[1] + math.cos(angle) * t),
                (0.205, 0.185, 0.013), METAL if i % 2 == 0 else ENGINE, 0.003, (-angle, 0, 0))
    middle = 0.05 + length * 0.42
    engine.box((0, base[0] + math.sin(angle) * middle, base[1] + math.cos(angle) * middle),
            (0.165, 0.145, length), BLACK, 0.0, (-angle, 0, 0))
    top = 0.05 + length + 0.035
    engine.box((0, base[0] + math.sin(angle) * top, base[1] + math.cos(angle) * top), (0.22, 0.20, 0.08), BLACK, 0.02,
            (-angle, 0, 0))
    # The ribs on the head cover, its bolts, and a spark plug cap on each side
    for i in (-1, 0, 1):
        t = top + 0.042
        y = i * 0.055
        engine.box((0, base[0] + math.sin(angle) * t + math.cos(angle) * y,
                base[1] + math.cos(angle) * t - math.sin(angle) * y), (0.17, 0.016, 0.010), ENGINE, 0.003, (-angle, 0, 0))
    for side in (1, -1):
        bolts(engine, (side * 0.110, base[0] + math.sin(angle) * top, base[1] + math.cos(angle) * top), 0.045, 4, side,
                0.007)
        low = 0.05 + length * 0.85
        y, z = base[0] + math.sin(angle) * low, base[1] + math.cos(angle) * low
        engine.tube(curve([(side * 0.095, y, z), (side * 0.116, y, z + 0.01), (side * 0.110, y - 0.03, z + 0.05),
                (side * 0.08, y - 0.06, z + 0.09)], 2), 0.007, RUBBER, 5)


cylinder((0.12, 0.48), 1.05, 0.16)
cylinder((-0.05, 0.53), -0.28, 0.17)
engine.loft([(-0.20, [(0, 0.315), (0.13, 0.315), (0.13, 0.27), (0, 0.255)]),
        (0.14, [(0, 0.30), (0.16, 0.33), (0.13, 0.225), (0, 0.215)]),
        (0.32, [(0, 0.40), (0.15, 0.42), (0.11, 0.30), (0, 0.285)]),
        (0.37, [(0, 0.47), (0.10, 0.47), (0.08, 0.40), (0, 0.39)])], BLACK)
engine.box((0, 0.375, 0.70), (0.27, 0.045, 0.28), BLACK, 0.012, (0.30, 0, 0))
# The radiator: its core, thin slats in front, and the tanks at both ends
for i in range(12):
    z = -0.115 + i * 0.021
    engine.box((0, 0.375 - math.sin(0.30) * z + 0.026, 0.70 + math.cos(0.30) * z), (0.215, 0.012, 0.006), METAL, 0.0,
            (0.30, 0, 0))
for side in (1, -1):
    engine.box((side * 0.128, 0.378, 0.70), (0.026, 0.060, 0.285), ENGINE, 0.008, (0.30, 0, 0))
# Crash bars
engine.mirrored_tube([(0.10, 0.36, 0.93), (0.235, 0.33, 0.82), (0.245, 0.24, 0.56), (0.17, 0.12, 0.33)], 0.014, BLACK, 8, True)
engine.mirrored_tube([(0.245, 0.27, 0.64), (0.215, 0.02, 0.62), (0.14, -0.15, 0.64)], 0.012, BLACK, 8, True)

# --- Exhaust ------------------------------------------------------------------------
exhaust = Part("Exhaust")
exhaust.tube(curve([(0.05, 0.33, 0.56), (0.13, 0.40, 0.46), (0.17, 0.27, 0.32), (0.19, -0.05, 0.31),
        (0.185, -0.25, 0.42), (0.185, -0.38, 0.55)], 3), 0.022, METAL, 10, True)
exhaust.tube([(0.185, -0.36, 0.53), (0.19, -0.42, 0.575), (0.20, -0.75, 0.735), (0.20, -0.79, 0.755)],
        [0.03, 0.062, 0.062, 0.045], METAL, 14, True)
exhaust.tube([(0.20, -0.785, 0.753), (0.20, -0.825, 0.772)], [0.03, 0.03], BLACK, 10, True)
exhaust.tube([(0.20, -0.826, 0.7725), (0.20, -0.827, 0.773)], [0.022, 0.022], GLASS, 10)
for t in (0.06, 0.90):
    y, z = -0.42 - 0.33 * t, 0.575 + 0.16 * t
    exhaust.tube([(0.19 + 0.01 * t, y, z), (0.19 + 0.01 * t, y - 0.018, z + 0.0087)], 0.0645, ENGINE, 14, True)
exhaust.tube([(0.190, -0.30, 0.475), (0.188, -0.315, 0.490)], 0.027, ENGINE, 8)
exhaust.tube([(0.19, -0.62, 0.72), (0.135, -0.62, 0.80)], 0.010, BLACK)
# The heat shield, with slots
exhaust.plate([(-0.43, 0.63), (-0.40, 0.55), (-0.66, 0.65), (-0.69, 0.74)], 0.245, 0.262, BLACK)
for i in range(4):
    exhaust.box((0.262, -0.465 - i * 0.055, 0.617 + i * 0.024), (0.004, 0.012, 0.062), METAL, 0.0, (0.35, 0, 0))

# --- Tank and bodywork ---------------------------------------------------------------
tank = Part("Tank")
tank.loft(rounder([
    (-0.10, [(0, 0.92), (0.065, 0.915), (0.105, 0.86), (0.11, 0.80), (0.08, 0.77), (0, 0.77)]),
    (0.00, [(0, 1.03), (0.095, 1.01), (0.165, 0.93), (0.17, 0.80), (0.12, 0.72), (0, 0.72)]),
    (0.12, [(0, 1.115), (0.125, 1.09), (0.225, 0.99), (0.23, 0.79), (0.16, 0.68), (0, 0.68)]),
    (0.27, [(0, 1.145), (0.13, 1.12), (0.228, 1.01), (0.230, 0.80), (0.155, 0.69), (0, 0.69)]),
    (0.41, [(0, 1.11), (0.100, 1.095), (0.165, 1.01), (0.160, 0.86), (0.10, 0.78), (0, 0.78)]),
]), WHITE, 0.0, True)
# The filler cap: a metal ring, the lid, and its lock
tank.tube([(0, 0.20, 1.115), (0, 0.203, 1.142)], [0.056, 0.053], METAL, 16)
tank.tube([(0, 0.203, 1.140), (0, 0.205, 1.156)], [0.044, 0.038], BLACK, 12)
tank.box((0, 0.205, 1.158), (0.050, 0.014, 0.012), BLACK, 0.003)
tank.disc((0.0, 0.222, 1.157), 0.005, 0.016, METAL, 6)
for i in range(6):
    a = math.tau * i / 6
    tank.tube([(0.050 * math.cos(a), 0.202 + 0.050 * math.sin(a), 1.140),
            (0.050 * math.cos(a), 0.202 + 0.050 * math.sin(a), 1.147)], 0.005, ENGINE, 6)

panels = Part("SidePanels")
# The big red shroud, its white flash and the dark lower corner
panels.plate([(0.64, 1.015), (0.44, 1.03), (0.27, 0.965), (0.205, 0.80), (0.27, 0.66), (0.37, 0.61), (0.47, 0.75)],
        [0.10, 0.12, 0.17, 0.17, 0.15, 0.13, 0.10], [0.135, 0.20, 0.252, 0.258, 0.245, 0.215, 0.170], RED, 0.0, 0.0, True)
panels.plate([(0.475, 0.955), (0.32, 0.93), (0.265, 0.80), (0.33, 0.80)], 0.20, [0.214, 0.262, 0.270, 0.250],
        WHITE, 0.0, 0.0, True)
panels.plate([(0.255, 0.755), (0.375, 0.755), (0.385, 0.66), (0.325, 0.655)], 0.19, [0.266, 0.232, 0.226, 0.250],
        BLACK, 0.0, 0.0, True)
# Dark stripe low on the tank and the small panel under the seat
panels.plate([(0.20, 0.755), (0.06, 0.83), (-0.06, 0.79), (-0.02, 0.72), (0.14, 0.66)], 0.13,
        [0.262, 0.246, 0.190, 0.172, 0.228], BLACK, 0.0, 0.0, True)
panels.plate([(-0.06, 0.80), (-0.28, 0.79), (-0.26, 0.64), (-0.14, 0.60)], 0.12, 0.155, BLACK, 0.12, 0.008, True)

# The bolts that hold the shroud
for y, z, x in ((0.585, 0.985, 0.158), (0.300, 0.955, 0.250), (0.345, 0.640, 0.232)):
    for side in (1, -1):
        panels.disc((side * x, y, z), 0.010, 0.014, METAL, 6)
for side in (1, -1):
    panels.disc((side * 0.153, -0.20, 0.765), 0.008, 0.014, METAL, 6)

# --- Nose, headlight and screen, which stay with the body as on the photo ------------
nose = Part("Nose")
nose.loft([
    (0.44, [(0, 1.13), (0.09, 1.12), (0.135, 1.05), (0.12, 0.97), (0, 0.95)]),
    (0.60, [(0, 1.135), (0.095, 1.12), (0.135, 1.05), (0.105, 0.94), (0, 0.92)]),
    (0.72, [(0, 1.115), (0.085, 1.10), (0.115, 1.04), (0.085, 0.93), (0, 0.91)]),
    (0.775, [(0, 1.08), (0.065, 1.07), (0.085, 1.02), (0.06, 0.945), (0, 0.93)]),
], RED, 0.006)
nose.loft([(0.765, [(0, 1.075), (0.058, 1.065), (0.075, 1.02), (0.052, 0.95), (0, 0.937)]),
        (0.795, [(0, 1.06), (0.050, 1.05), (0.064, 1.015), (0.044, 0.962), (0, 0.95)])], WHITE)
nose.loft([(0.79, [(0, 1.050), (0.042, 1.042), (0.053, 1.012), (0.036, 0.972), (0, 0.960)]),
        (0.799, [(0, 1.048), (0.040, 1.040), (0.051, 1.012), (0.034, 0.974), (0, 0.962)])], BLACK)
for x, z, size in ((0, 1.020, 0.024), (0.029, 1.000, 0.014), (-0.029, 1.000, 0.014), (0, 0.981, 0.014)):
    nose.tube([(x, 0.796, z), (x, 0.806, z)], size + 0.003, METAL, 12)
    nose.tube([(x, 0.803, z), (x, 0.809, z), (x, 0.812, z)], [size, size * 0.85, size * 0.4], LAMP, 12)
# A seam along the nose, and its bolts
nose.mirrored_tube([(0.134, 0.45, 1.052), (0.1355, 0.60, 1.052), (0.116, 0.72, 1.042)], 0.004, BLACK, 4)
for side in (1, -1):
    for y in (0.49, 0.66):
        nose.disc((side * (0.128 if y < 0.6 else 0.122), y, 1.075), 0.007, 0.012, METAL, 6)
nose.mirrored_tube([(0.12, 0.55, 1.02), (0.20, 0.56, 1.00)], 0.008, BLACK, 5)
for side in (1, -1):
    nose.box((side * 0.215, 0.57, 1.0), (0.05, 0.055, 0.032), AMBER, 0.008)

screen = Part("Windscreen")
rows = [(0.75, 1.085, 0.10, 0.12), (0.735, 1.20, 0.135, 0.12), (0.69, 1.34, 0.115, 0.095), (0.655, 1.435, 0.065, 0.055)]
points, faces = [], []
for y, z, half, back in rows:
    points += [(-half, y - back, z), (-half * 0.5, y - back * 0.18, z), (half * 0.5, y - back * 0.18, z),
            (half, y - back, z)]
for r in range(len(rows) - 1):
    for c in range(3):
        faces.append((r * 4 + c, r * 4 + c + 1, r * 4 + c + 5, r * 4 + c + 4))
points += [(x, y - 0.010, z) for x, y, z in points]
faces += [tuple(16 + i for i in reversed(face)) for face in faces]
edge = [0, 1, 2, 3, 7, 11, 15, 14, 13, 12, 8, 4]
faces += [(edge[i], edge[(i + 1) % 12], 16 + edge[(i + 1) % 12], 16 + edge[i]) for i in range(12)]
screen.add(points, faces, SCREEN)
for side in (1, -1):
    for y, x, z in ((0.645, 0.112, 1.15), (0.618, 0.104, 1.30)):
        screen.tube([(side * x, y - 0.012, z), (side * x, y + 0.014, z + 0.003)], 0.007, METAL, 6)

# The dash. The game puts the numbers on it: its origin is the middle of the glass, which
# faces the rider.
DASH = (0, 0.585, 1.240)
DASH_TILT = -0.50
dash = Part("Dashboard", None, DASH, DASH_TILT)


def on_dash(x, out, up):
    """A point on the dash: to the right, out towards the rider, and up along the glass."""
    return (x, DASH[1] - out * math.cos(DASH_TILT) - up * math.sin(DASH_TILT),
            DASH[2] - out * math.sin(DASH_TILT) + up * math.cos(DASH_TILT))


dash.mirrored_tube([(0.06, 0.60, 1.10), (0.055, 0.625, 1.225)], 0.009, BLACK, 6)
dash.box(on_dash(0, -0.018, 0), (0.200, 0.030, 0.120), BLACK, 0.008, (DASH_TILT, 0, 0))
dash.box(on_dash(0, -0.002, 0.002), (0.172, 0.004, 0.092), GLASS, 0.0, (DASH_TILT, 0, 0))
# A rim around the glass, higher at the top to keep the sun off
dash.box(on_dash(0, 0.010, 0.056), (0.200, 0.034, 0.008), BLACK, 0.002, (DASH_TILT, 0, 0))
dash.box(on_dash(0, 0.001, -0.052), (0.200, 0.012, 0.010), BLACK, 0.002, (DASH_TILT, 0, 0))
for side in (1, -1):
    dash.box(on_dash(side * 0.094, 0.003, 0), (0.010, 0.016, 0.108), BLACK, 0.002, (DASH_TILT, 0, 0))
    dash.box(on_dash(side * 0.060, 0.004, -0.0535), (0.022, 0.014, 0.006), ENGINE, 0.002, (DASH_TILT, 0, 0))
# The ignition lock with its key, and the wires behind
dash.tube([(0.0, 0.535, 1.140), (0.0, 0.515, 1.175)], 0.016, METAL, 10)
dash.box((0.0, 0.508, 1.188), (0.005, 0.020, 0.030), METAL, 0.002, (0.5, 0, 0))
dash.tube(curve([(0.03, 0.620, 1.22), (0.035, 0.650, 1.18), (0.025, 0.630, 1.12)], 3), 0.006, RUBBER, 5)

# --- Seat and tail ---------------------------------------------------------------------
seat = Part("Seat")
seat.loft(rounder([
    (0.01, [(0, 0.955), (0.055, 0.94), (0.085, 0.88), (0.08, 0.80), (0, 0.79)]),
    (-0.13, [(0, 0.895), (0.085, 0.885), (0.115, 0.84), (0.11, 0.775), (0, 0.77)]),
    (-0.32, [(0, 0.885), (0.115, 0.875), (0.15, 0.835), (0.14, 0.785), (0, 0.78)]),
    (-0.46, [(0, 0.905), (0.115, 0.895), (0.145, 0.86), (0.135, 0.81), (0, 0.80)]),
    (-0.52, [(0, 0.945), (0.105, 0.935), (0.13, 0.89), (0.125, 0.83), (0, 0.82)]),
    (-0.80, [(0, 0.985), (0.080, 0.975), (0.10, 0.94), (0.095, 0.90), (0, 0.89)]),
]), SEAT, 0.0, True)
# Seams across the seat, and the strap for the passenger
for y, half, top in ((-0.10, 0.100, 0.902), (-0.22, 0.118, 0.889), (-0.34, 0.132, 0.885)):
    seat.tube(curve([(-half, y, top - 0.028), (-half * 0.6, y, top - 0.003), (0, y, top + 0.0015),
            (half * 0.6, y, top - 0.003), (half, y, top - 0.028)], 2), 0.004, BLACK, 5)
seat.tube(curve([(-0.118, -0.60, 0.910), (-0.085, -0.60, 0.956), (0, -0.60, 0.970), (0.085, -0.60, 0.956),
        (0.118, -0.60, 0.910)], 2), 0.009, BLACK, 5)
tail = Part("Tail")
tail.plate([(-0.40, 0.80), (-0.62, 0.885), (-0.93, 0.965), (-0.99, 0.935), (-0.72, 0.835)], 0.105,
        [0.166, 0.160, 0.120, 0.106, 0.152], WHITE, 0.0, 0.0, True)
tail.plate([(-0.74, 0.985), (-0.93, 0.995), (-1.03, 0.955), (-0.98, 0.915), (-0.78, 0.91)], -0.07, 0.07, RED, 0.0, 0.012)
tail.box((0, -1.033, 0.935), (0.135, 0.03, 0.045), BLACK, 0.006, (0.2, 0, 0))
for x in (-0.042, 0, 0.042):
    tail.box((x, -1.046, 0.936), (0.036, 0.018, 0.030), TAIL, 0.005, (0.2, 0, 0))
# The plate light, and a small luggage rack under the roll
tail.box((0, -1.098, 0.775), (0.05, 0.030, 0.018), BLACK, 0.004, (-0.28, 0, 0))
for y, z, half in ((-0.72, 0.992, 0.125), (-0.80, 1.000, 0.118), (-0.88, 1.008, 0.110)):
    tail.tube([(-half, y, z - 0.004), (half, y, z - 0.004)], 0.008, BLACK)
for x in (-0.055, 0.055):
    for z in (0.66, 0.745):
        tail.tube([(x, -1.115 + (z - 0.70) * 0.29, z), (x, -1.125 + (z - 0.70) * 0.29, z)], 0.005, ENGINE, 6)
tail.tube([(0, -0.96, 0.92), (0, -1.06, 0.80), (0, -1.10, 0.72)], [0.026, 0.02, 0.015], BLACK, 6)
tail.box((0, -1.115, 0.70), (0.15, 0.012, 0.13), METAL, 0.004, (-0.28, 0, 0))
tail.mirrored_tube([(0, -1.03, 0.83), (0.11, -1.04, 0.84)], 0.007, BLACK, 5)
for side in (1, -1):
    tail.box((side * 0.13, -1.045, 0.84), (0.05, 0.035, 0.032), AMBER, 0.007)
tail.mirrored_tube([(0.13, -0.50, 0.90), (0.155, -0.60, 0.96), (0.115, -0.88, 1.015), (0, -0.92, 1.02)], 0.011, BLACK)

# --- Steering: bars, high fender, fork -------------------------------------------------
steering = Part("Steering", None, HEADSTOCK, RAKE)
for t in (1.0, 0.80):
    x, y, z = along_fork(t, 0)
    steering.box((0, y + 0.02, z), (0.25, 0.10, 0.045), BLACK, 0.012, (RAKE, 0, 0))
steering.mirrored_tube([along_fork(0.42, 0.095), along_fork(1.03, 0.095)], 0.029, GOLD, 12, True)
steering.tube([(-0.20, 0.36, 1.225), (-0.09, 0.43, 1.195), (0.09, 0.43, 1.195), (0.20, 0.36, 1.225)], 0.015, BLACK)
steering.mirrored_tube([(0.18, 0.375, 1.22), (0.41, 0.30, 1.235)], 0.013, BLACK)
steering.mirrored_tube([(0.29, 0.338, 1.228), (0.42, 0.297, 1.236)], 0.020, RUBBER, 7)
steering.mirrored_tube([(0.05, 0.44, 1.14), (0.05, 0.43, 1.20)], 0.018, METAL)
steering.mirrored_tube([(0.24, 0.40, 1.215), (0.38, 0.385, 1.22)], 0.007, METAL, 4)
# Fork caps, the bolts on the bar clamp, and the pad on the bars
steering.mirrored_tube([along_fork(1.03, 0.095), along_fork(1.055, 0.095)], [0.024, 0.018], METAL, 8)
for x in (-0.066, -0.034, 0.034, 0.066):
    steering.tube([(x, 0.428, 1.205), (x, 0.424, 1.222)], 0.006, METAL, 6)
steering.mirrored_tube([(0.415, 0.2985, 1.2358), (0.428, 0.2945, 1.2365)], 0.017, METAL, 8)
steering.tube([(-0.085, 0.428, 1.222), (0.085, 0.428, 1.222)], 0.019, RED, 8)
for side in (1, -1):
    # Switches beside each grip, the lever's clamp, and the knob at the end of the lever
    steering.box((side * 0.262, 0.350, 1.230), (0.042, 0.040, 0.046), BLACK, 0.006, (0, 0, -side * 0.28))
    steering.box((side * 0.258, 0.326, 1.240), (0.016, 0.012, 0.012), RED if side > 0 else AMBER, 0.003)
    steering.box((side * 0.232, 0.378, 1.222), (0.026, 0.050, 0.034), METAL, 0.005)
    steering.tube([(side * 0.380, 0.3855, 1.220), (side * 0.388, 0.384, 1.2205)], 0.011, METAL, 6)
    # Hand guard braces, and the cables that bend down to the frame
    steering.tube([(side * 0.425, 0.296, 1.236), (side * 0.425, 0.380, 1.225)], 0.009, METAL, 6)
    steering.tube(curve([(side * 0.225, 0.395, 1.215), (side * 0.170, 0.470, 1.200), (side * 0.100, 0.500, 1.120),
            (side * 0.050, 0.475, 1.000)], 4), 0.006, RUBBER, 5, True)
# The brake fluid reservoir on the right
steering.tube([(0.205, 0.392, 1.225), (0.205, 0.386, 1.262)], 0.020, BLACK, 10)
steering.tube([(0.205, 0.386, 1.262), (0.205, 0.3855, 1.268)], 0.022, METAL, 10)
# The brake hose down the left fork leg
steering.tube(curve([(0.205, 0.40, 1.225), (0.150, 0.52, 1.150), (0.130, 0.555, 0.980), (0.128, 0.610, 0.800)], 4), 0.006,
        RUBBER, 5, True)
for side in (1, -1):
    steering.plate([(0.415, 1.275), (0.365, 1.285), (0.36, 1.18), (0.405, 1.165)], side * 0.25, side * 0.43, BLACK, 0.12, 0.01)
    steering.tube([(side * 0.23, 0.36, 1.23), (side * 0.25, 0.37, 1.34), (side * 0.285, 0.345, 1.415)], 0.007, BLACK, 5)
    steering.box((side * 0.30, 0.34, 1.435), (0.115, 0.028, 0.075), BLACK, 0.012, (-0.12, side * 0.12, -side * 0.12))
    steering.box((side * 0.30, 0.325, 1.434), (0.095, 0.006, 0.057), METAL, 0.004, (-0.12, side * 0.12, -side * 0.12))
steering.loft([
    (0.42, [(0, 0.800), (0.045, 0.795), (0.070, 0.765), (0, 0.785)]),
    (0.62, [(0, 0.885), (0.070, 0.875), (0.095, 0.835), (0, 0.868)]),
    (0.86, [(0, 0.885), (0.072, 0.872), (0.095, 0.835), (0, 0.868)]),
    (1.05, [(0, 0.820), (0.052, 0.808), (0.068, 0.780), (0, 0.804)]),
    (1.16, [(0, 0.750), (0.020, 0.745), (0.026, 0.732), (0, 0.738)]),
], BLACK, 0.0)
steering.loft([
    (0.90, [(0, 0.884), (0.045, 0.876), (0.050, 0.872), (0, 0.872)]),
    (1.05, [(0, 0.829), (0.035, 0.822), (0.040, 0.812), (0, 0.812)]),
    (1.13, [(0, 0.782), (0.016, 0.778), (0.018, 0.768), (0, 0.768)]),
], WHITE)

lower = Part("ForkLower", steering, FRONT_HUB, RAKE)
lower.mirrored_tube([along_fork(-0.04, 0.095), along_fork(0.10, 0.095), along_fork(0.42, 0.095)], [0.030, 0.034, 0.038],
        RED, 12, True)
lower.mirrored_tube([along_fork(0.405, 0.095), along_fork(0.435, 0.095)], [0.041, 0.037], BLACK, 12)
lower.tube([(-0.125, 0.80, 0.35), (0.125, 0.80, 0.35)], 0.020, METAL, 8)
lower.tube([(-0.136, 0.80, 0.35), (0.136, 0.80, 0.35)], 0.012, ENGINE, 6)
for side in (1, -1):
    x, y, z = along_fork(0.22, side * 0.088)
    lower.box((x, y - 0.075, z - 0.03), (0.045, 0.06, 0.10), METAL, 0.01, (RAKE, 0, 0))
    for i in (-1, 1):
        lower.disc((x + side * 0.024, y - 0.078 - i * 0.012, z - 0.03 + i * 0.026), 0.013, 0.010, ENGINE, 8)
    lower.plate([along_fork(0.02, 0)[1:], along_fork(0.36, 0)[1:], (along_fork(0.36, 0)[1] + 0.05, along_fork(0.36, 0)[2]),
            (along_fork(0.05, 0)[1] + 0.055, along_fork(0.05, 0)[2])], side * 0.12, side * 0.137, RED, 0.08, 0.006)
front = wheel("FrontWheel", lower, FRONT_HUB, 0.35, 0.115, RAKE, (1, -1))

# --- Swingarm and rear wheel -----------------------------------------------------------
swing = Part("Swingarm", None, SWING_PIVOT)
for side in (1, -1):
    swing.plate([(-0.17, 0.46), (-0.17, 0.375), (-0.60, 0.315), (-0.88, 0.32), (-0.88, 0.375), (-0.55, 0.415)],
            side * 0.105, side * 0.145, ENGINE, 0.04, 0.008)
swing.box((0, -0.26, 0.415), (0.24, 0.10, 0.07), ENGINE, 0.012)
swing.tube([(-0.155, -0.80, 0.345), (0.155, -0.80, 0.345)], 0.022, METAL, 6)
# The shock absorber: the damper, and a red spring around it
swing.tube([(0, -0.30, 0.43), (0, -0.24, 0.62)], 0.020, METAL, 10)
swing.tube([(0, -0.302, 0.425), (0, -0.298, 0.438)], 0.037, BLACK, 10)
swing.tube([(0, -0.242, 0.612), (0, -0.238, 0.625)], 0.037, BLACK, 10)
coil = []
for i in range(5 * 10 + 1):
    t, a = i / 50, math.tau * i / 10
    coil.append((0.030 * math.cos(a), -0.298 + 0.057 * t + 0.030 * math.sin(a), 0.442 + 0.166 * t))
swing.tube(coil, 0.007, RED, 5)
# Chain and guard on the left
for z_front, z_back in ((0.475, 0.425), (0.375, 0.265)):
    for i in range(24):
        t = (i + 0.5) / 24
        swing.box((-0.09, -0.17 - 0.63 * t, z_front + (z_back - z_front) * t), (0.018 if i % 2 else 0.012, 0.022, 0.014),
                METAL if i % 2 else ENGINE, 0.0, (math.atan2(z_front - z_back, 0.63), 0, 0))
# Chain adjusters and axle nuts, and the rear brake on the right
for side in (1, -1):
    swing.box((side * 0.126, -0.875, 0.348), (0.034, 0.030, 0.045), METAL, 0.004)
    swing.disc((side * 0.158, -0.80, 0.345), 0.026, 0.014, METAL, 6)
swing.box((0.088, -0.715, 0.435), (0.045, 0.085, 0.055), METAL, 0.010, (-0.75, 0, 0))
swing.tube(curve([(0.110, -0.690, 0.450), (0.130, -0.55, 0.435), (0.135, -0.35, 0.440), (0.130, -0.21, 0.440)], 3), 0.005,
        RUBBER, 5)
swing.plate([(-0.22, 0.50), (-0.22, 0.475), (-0.74, 0.43), (-0.74, 0.46)], -0.075, -0.11, BLACK, 0.0, 0.004)
rear = wheel("RearWheel", swing, REAR_HUB, 0.345, 0.16, 0.0, (1,))
rear.ring((-0.09, -0.80, 0.345), [(-0.006, 0.085), (0.006, 0.085), (0.006, 0.055), (-0.006, 0.055)], ENGINE, 16)
rear.disc((-0.088, -0.80, 0.345), 0.060, 0.010, ENGINE, 12)
# Teeth on the sprocket
for i in range(22):
    a = math.tau * i / 22
    rear.box((-0.09, -0.80 + 0.087 * math.cos(a), 0.345 + 0.087 * math.sin(a)), (0.008, 0.010, 0.012), ENGINE, 0.0,
            (a - math.pi / 2, 0, 0))
bolts(rear, (-0.094, -0.80, 0.345), 0.045, 6, -1, 0.007)

stand = Part("Kickstand", None, (-0.14, -0.10, 0.36))
stand.tube([(-0.14, -0.10, 0.36), (-0.27, -0.13, 0.03)], [0.015, 0.011], METAL, 8)
stand.tube([(-0.150, -0.115, 0.37), (-0.196, -0.128, 0.235)], 0.006, ENGINE, 6)
stand.disc((-0.145, -0.10, 0.36), 0.018, 0.026, BLACK, 8)
stand.box((-0.275, -0.13, 0.022), (0.05, 0.075, 0.016), METAL, 0.004)

export([frame, engine, exhaust, tank, panels, nose, screen, dash, seat, tail, steering, lower, front, swing, rear, stand],
        os.path.join(HERE, "rally_bike.glb"))
