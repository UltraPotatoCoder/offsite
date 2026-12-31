"""Builds rally_bike.glb. Run with Blender 5.3:

    blender --background --python modules/motorcycle/models/build_rally_bike.py

Each Part becomes its own node, so parts can be swapped or repainted in the game.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "art", "blender"))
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


def along_fork(t, x):
    """A point on a fork leg, 0 at the hub and 1 at the headstock."""
    return (x, FRONT_HUB[1] + (HEADSTOCK[1] - FRONT_HUB[1]) * t,
            FRONT_HUB[2] + (HEADSTOCK[2] - FRONT_HUB[2]) * t)


def wheel(name, parent, hub, radius, width, tilt, disc_side):
    part = Part(name, parent, hub, tilt)
    w = width / 2
    part.ring(hub, [(-w, radius - 0.075), (-w * 0.8, radius - 0.025), (-w * 0.35, radius - 0.012),
            (w * 0.35, radius - 0.012), (w * 0.8, radius - 0.025), (w, radius - 0.075),
            (w * 0.6, radius - 0.105), (-w * 0.6, radius - 0.105)], RUBBER, 24)
    for i in range(24):
        angle = math.tau * i / 24
        for x in ((-0.24, 0.24) if i % 2 else (-0.74, 0.74)):
            r = radius - (0.012 if i % 2 else 0.030)
            part.box((hub[0] + x * w, hub[1] + r * math.cos(angle), hub[2] + r * math.sin(angle)),
                    (w * 0.42, 0.050, 0.030), RUBBER, 0.0, (angle - math.pi / 2, 0, 0))
    part.ring(hub, [(-w * 0.62, radius - 0.092), (w * 0.62, radius - 0.092), (w * 0.45, radius - 0.125),
            (-w * 0.45, radius - 0.125)], BLACK, 24)
    part.disc(hub, 0.045, 0.16, METAL, 10, 0.012)
    for i in range(18):
        side = 1 if i % 2 else -1
        a, b = math.tau * i / 18, math.tau * (i + 1.6 * side) / 18
        part.tube([(side * 0.055, hub[1] + 0.04 * math.cos(a), hub[2] + 0.04 * math.sin(a)),
                (0, hub[1] + (radius - 0.115) * math.cos(b), hub[2] + (radius - 0.115) * math.sin(b))],
                0.0045, METAL, 4)
    for side in disc_side:
        part.ring((side * 0.082, hub[1], hub[2]), [(-0.005, 0.145), (0.005, 0.145), (0.005, 0.095), (-0.005, 0.095)],
                METAL, 16)
        for i in range(5):
            a = math.tau * i / 5
            part.tube([(side * 0.076, hub[1] + 0.03 * math.cos(a), hub[2] + 0.03 * math.sin(a)),
                    (side * 0.082, hub[1] + 0.105 * math.cos(a), hub[2] + 0.105 * math.sin(a))], 0.009, ENGINE, 4)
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
    frame.box((side * 0.135, -0.16, 0.40), (0.02, 0.10, 0.11), BLACK, 0.006)

# --- Engine and the parts around it ------------------------------------------------
engine = Part("Engine")
engine.plate([(0.24, 0.36), (0.27, 0.48), (0.14, 0.57), (-0.10, 0.58), (-0.22, 0.50), (-0.22, 0.36), (-0.10, 0.30),
        (0.14, 0.29)], -0.13, 0.13, ENGINE, 0.0, 0.02)
for side in (1, -1):
    engine.disc((side * 0.145, 0.05, 0.44), 0.105, 0.05, BLACK if side > 0 else ENGINE, 10, 0.018)
    engine.disc((side * 0.140, -0.12, 0.43), 0.075, 0.045, ENGINE, 8, 0.015)
    engine.disc((side * 0.172, 0.05, 0.44), 0.045, 0.012, METAL, 8)


def cylinder(base, angle, length):
    for i in range(5):
        t = 0.05 + length * i / 5
        engine.box((0, base[0] + math.sin(angle) * t, base[1] + math.cos(angle) * t),
                (0.205, 0.185, 0.020), METAL if i % 2 == 0 else ENGINE, 0.0, (-angle, 0, 0))
    middle = 0.05 + length * 0.42
    engine.box((0, base[0] + math.sin(angle) * middle, base[1] + math.cos(angle) * middle),
            (0.165, 0.145, length), BLACK, 0.0, (-angle, 0, 0))
    top = 0.05 + length + 0.035
    engine.box((0, base[0] + math.sin(angle) * top, base[1] + math.cos(angle) * top), (0.22, 0.20, 0.08), BLACK, 0.02,
            (-angle, 0, 0))


cylinder((0.12, 0.48), 1.05, 0.16)
cylinder((-0.05, 0.53), -0.28, 0.17)
engine.loft([(-0.20, [(0, 0.315), (0.13, 0.315), (0.13, 0.27), (0, 0.255)]),
        (0.14, [(0, 0.30), (0.16, 0.33), (0.13, 0.225), (0, 0.215)]),
        (0.32, [(0, 0.40), (0.15, 0.42), (0.11, 0.30), (0, 0.285)]),
        (0.37, [(0, 0.47), (0.10, 0.47), (0.08, 0.40), (0, 0.39)])], BLACK)
engine.box((0, 0.375, 0.70), (0.27, 0.045, 0.28), BLACK, 0.012, (0.30, 0, 0))
for i in range(5):
    engine.box((0, 0.375 + 0.028 + (0.5 - i / 4) * 0.055 - 0.02, 0.595 + i * 0.052), (0.23, 0.018, 0.012), ENGINE, 0.0,
            (0.30, 0, 0))
# Crash bars
engine.mirrored_tube([(0.10, 0.36, 0.93), (0.235, 0.33, 0.82), (0.245, 0.24, 0.56), (0.17, 0.12, 0.33)], 0.014, BLACK)
engine.mirrored_tube([(0.245, 0.27, 0.64), (0.215, 0.02, 0.62), (0.14, -0.15, 0.64)], 0.012, BLACK)

# --- Exhaust ------------------------------------------------------------------------
exhaust = Part("Exhaust")
exhaust.tube([(0.05, 0.33, 0.56), (0.13, 0.40, 0.46), (0.17, 0.27, 0.32), (0.19, -0.05, 0.31), (0.185, -0.25, 0.42),
        (0.185, -0.38, 0.55)], 0.022, METAL, 7)
exhaust.tube([(0.185, -0.36, 0.53), (0.19, -0.42, 0.575), (0.20, -0.75, 0.735), (0.20, -0.79, 0.755)],
        [0.03, 0.062, 0.062, 0.045], METAL, 8)
exhaust.tube([(0.20, -0.785, 0.753), (0.20, -0.81, 0.765)], [0.03, 0.03], BLACK, 8)
exhaust.plate([(-0.43, 0.63), (-0.40, 0.55), (-0.66, 0.65), (-0.69, 0.74)], 0.245, 0.262, BLACK)

# --- Tank and bodywork ---------------------------------------------------------------
tank = Part("Tank")
tank.loft([
    (-0.10, [(0, 0.92), (0.065, 0.915), (0.105, 0.86), (0.11, 0.80), (0.08, 0.77), (0, 0.77)]),
    (0.00, [(0, 1.03), (0.095, 1.01), (0.165, 0.93), (0.17, 0.80), (0.12, 0.72), (0, 0.72)]),
    (0.12, [(0, 1.115), (0.125, 1.09), (0.225, 0.99), (0.23, 0.79), (0.16, 0.68), (0, 0.68)]),
    (0.27, [(0, 1.145), (0.13, 1.12), (0.235, 1.01), (0.24, 0.80), (0.16, 0.69), (0, 0.69)]),
    (0.41, [(0, 1.11), (0.105, 1.095), (0.19, 1.01), (0.195, 0.86), (0.12, 0.78), (0, 0.78)]),
], WHITE, 0.008)
tank.tube([(0, 0.20, 1.12), (0, 0.205, 1.150)], [0.048, 0.040], BLACK, 8)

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
        [0.248, 0.215, 0.150, 0.150, 0.205], BLACK, 0.0, 0.0, True)
panels.plate([(-0.06, 0.80), (-0.28, 0.79), (-0.26, 0.64), (-0.14, 0.60)], 0.12, 0.155, BLACK, 0.12, 0.008, True)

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
nose.loft([(0.79, [(0, 1.045), (0.040, 1.038), (0.048, 1.012), (0.034, 0.975), (0, 0.965)]),
        (0.803, [(0, 1.04), (0.034, 1.034), (0.042, 1.012), (0.030, 0.98), (0, 0.97)])], LAMP)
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
dash = Part("Dashboard")
dash.mirrored_tube([(0.06, 0.60, 1.10), (0.055, 0.61, 1.24)], 0.009, BLACK, 5)
dash.box((0, 0.585, 1.235), (0.16, 0.022, 0.10), BLACK, 0.008, (-0.30, 0, 0))

# --- Seat and tail ---------------------------------------------------------------------
seat = Part("Seat")
seat.loft([
    (0.01, [(0, 0.955), (0.055, 0.94), (0.085, 0.88), (0.08, 0.80), (0, 0.79)]),
    (-0.13, [(0, 0.895), (0.085, 0.885), (0.115, 0.84), (0.11, 0.775), (0, 0.77)]),
    (-0.32, [(0, 0.885), (0.115, 0.875), (0.15, 0.835), (0.14, 0.785), (0, 0.78)]),
    (-0.46, [(0, 0.905), (0.115, 0.895), (0.145, 0.86), (0.135, 0.81), (0, 0.80)]),
    (-0.52, [(0, 0.945), (0.105, 0.935), (0.13, 0.89), (0.125, 0.83), (0, 0.82)]),
    (-0.80, [(0, 0.985), (0.080, 0.975), (0.10, 0.94), (0.095, 0.90), (0, 0.89)]),
], SEAT, 0.008)
tail = Part("Tail")
tail.plate([(-0.40, 0.80), (-0.62, 0.885), (-0.93, 0.965), (-0.99, 0.935), (-0.72, 0.835)], 0.105,
        [0.158, 0.143, 0.095, 0.085, 0.135], WHITE, 0.0, 0.0, True)
tail.plate([(-0.74, 0.985), (-0.93, 0.995), (-1.03, 0.955), (-0.98, 0.915), (-0.78, 0.91)], -0.07, 0.07, RED, 0.0, 0.012)
tail.box((0, -1.035, 0.935), (0.12, 0.03, 0.035), TAIL, 0.006, (0.2, 0, 0))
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
steering.mirrored_tube([along_fork(0.42, 0.095), along_fork(1.03, 0.095)], 0.029, GOLD, 8)
steering.tube([(-0.20, 0.36, 1.225), (-0.09, 0.43, 1.195), (0.09, 0.43, 1.195), (0.20, 0.36, 1.225)], 0.015, BLACK)
steering.mirrored_tube([(0.18, 0.375, 1.22), (0.41, 0.30, 1.235)], 0.013, BLACK)
steering.mirrored_tube([(0.29, 0.338, 1.228), (0.42, 0.297, 1.236)], 0.020, RUBBER, 7)
steering.mirrored_tube([(0.05, 0.44, 1.14), (0.05, 0.43, 1.20)], 0.018, METAL)
steering.mirrored_tube([(0.24, 0.40, 1.215), (0.38, 0.385, 1.22)], 0.007, METAL, 4)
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
        RED, 8)
lower.tube([(-0.125, 0.80, 0.35), (0.125, 0.80, 0.35)], 0.020, METAL, 6)
for side in (1, -1):
    x, y, z = along_fork(0.22, side * 0.088)
    lower.box((x, y - 0.075, z - 0.03), (0.045, 0.06, 0.10), METAL, 0.01, (RAKE, 0, 0))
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
swing.tube([(0, -0.30, 0.43), (0, -0.24, 0.62)], 0.034, METAL, 8)
# Chain and guard on the left
swing.tube([(-0.09, -0.17, 0.475), (-0.09, -0.80, 0.42)], 0.010, METAL, 4)
swing.tube([(-0.09, -0.17, 0.375), (-0.09, -0.80, 0.27)], 0.010, METAL, 4)
swing.plate([(-0.22, 0.50), (-0.22, 0.475), (-0.74, 0.43), (-0.74, 0.46)], -0.075, -0.11, BLACK, 0.0, 0.004)
rear = wheel("RearWheel", swing, REAR_HUB, 0.345, 0.16, 0.0, (1,))
rear.ring((-0.09, -0.80, 0.345), [(-0.006, 0.085), (0.006, 0.085), (0.006, 0.055), (-0.006, 0.055)], ENGINE, 16)
rear.disc((-0.088, -0.80, 0.345), 0.060, 0.010, ENGINE, 8)

stand = Part("Kickstand", None, (-0.14, -0.10, 0.36))
stand.tube([(-0.14, -0.10, 0.36), (-0.27, -0.13, 0.03)], 0.012, METAL, 5)
stand.box((-0.275, -0.13, 0.022), (0.05, 0.075, 0.016), METAL, 0.004)

export([frame, engine, exhaust, tank, panels, nose, screen, dash, seat, tail, steering, lower, front, swing, rear, stand],
        os.path.join(HERE, "rally_bike.glb"))
