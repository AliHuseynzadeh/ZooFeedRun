#!/usr/bin/env python3
"""Draw the ZooFeedRunner_v2 App Store icon with the Python standard library."""

import math
import platform
import subprocess
import struct
import zlib
from pathlib import Path

SIZE = 1024
PIXELS = bytearray(SIZE * SIZE * 4)


def pixel(x, y, color, alpha=1.0):
    if not (0 <= x < SIZE and 0 <= y < SIZE):
        return
    index = (y * SIZE + x) * 4
    inverse = 1 - alpha
    for channel in range(3):
        PIXELS[index + channel] = int(PIXELS[index + channel] * inverse + color[channel] * alpha)
    PIXELS[index + 3] = 255


def ellipse(cx, cy, rx, ry, color, alpha=1.0):
    rx2, ry2 = rx * rx, ry * ry
    for y in range(max(0, int(cy - ry)), min(SIZE, int(cy + ry + 1))):
        for x in range(max(0, int(cx - rx)), min(SIZE, int(cx + rx + 1))):
            if ((x - cx) ** 2 / rx2) + ((y - cy) ** 2 / ry2) <= 1:
                pixel(x, y, color, alpha)


def polygon(points, color):
    for y in range(max(0, int(min(point[1] for point in points))),
                   min(SIZE, int(max(point[1] for point in points)) + 1)):
        crossings = []
        for index, (x1, y1) in enumerate(points):
            x2, y2 = points[(index + 1) % len(points)]
            if (y1 <= y < y2) or (y2 <= y < y1):
                crossings.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
        crossings.sort()
        for start, end in zip(crossings[::2], crossings[1::2]):
            for x in range(max(0, int(start)), min(SIZE, int(end) + 1)):
                pixel(x, y, color)


def line(x1, y1, x2, y2, color, width=12, alpha=1.0):
    steps = max(1, int(math.hypot(x2 - x1, y2 - y1)))
    for step in range(steps + 1):
        amount = step / steps
        ellipse(x1 + (x2 - x1) * amount, y1 + (y2 - y1) * amount,
                width / 2, width / 2, color, alpha)


def face(cx, cy, radius, kind):
    colors = {
        "lion": ((231, 130, 35), (255, 207, 123), (137, 67, 36)),
        "giraffe": ((242, 182, 38), (255, 222, 131), (111, 63, 35)),
        "monkey": ((119, 72, 43), (222, 162, 112), (64, 42, 34)),
        "zebra": ((31, 39, 49), (250, 246, 231), (25, 30, 36)),
    }
    mane, skin, dark = colors[kind]
    ellipse(cx, cy, radius * 1.08, radius * 1.08, mane)
    if kind == "lion":
        for angle in range(0, 360, 45):
            a = math.radians(angle)
            ellipse(cx + math.cos(a) * radius * 0.88, cy + math.sin(a) * radius * 0.88,
                    radius * 0.28, radius * 0.28, (245, 158, 53))
    for side in (-1, 1):
        ear_color = dark if kind in ("monkey", "zebra") else skin
        ellipse(cx + side * radius * 0.73, cy - radius * 0.48, radius * 0.31, radius * 0.33, ear_color)
        if kind == "giraffe":
            line(cx + side * radius * 0.52, cy - radius * 0.72,
                 cx + side * radius * 0.62, cy - radius * 1.12, dark, 13)
            ellipse(cx + side * radius * 0.62, cy - radius * 1.13, 13, 13, dark)
    ellipse(cx, cy, radius * 0.78, radius * 0.82, skin)
    if kind == "giraffe":
        for dx, dy in [(-0.4, -0.2), (0.36, -0.33), (-0.43, 0.3), (0.4, 0.25)]:
            ellipse(cx + dx * radius, cy + dy * radius, radius * 0.11, radius * 0.14, dark)
    if kind == "zebra":
        for side in (-1, 1):
            for offset in range(3):
                y = cy - radius * 0.30 + offset * radius * 0.30
                x = cx + side * radius * (0.34 + offset * 0.03)
                line(x, y, x + side * radius * 0.17, y + radius * 0.16, dark, 11)
    for side in (-1, 1):
        eye_x, eye_y = cx + side * radius * 0.28, cy - radius * 0.08
        ellipse(eye_x, eye_y, radius * 0.16, radius * 0.19, (255, 255, 255))
        ellipse(eye_x + side * radius * 0.025, eye_y + radius * 0.04, radius * 0.085, radius * 0.12, dark)
        ellipse(eye_x - radius * 0.025, eye_y - radius * 0.015, radius * 0.04, radius * 0.045, (255, 255, 255))
    ellipse(cx, cy + radius * 0.24, radius * 0.34, radius * 0.24,
            (255, 233, 201) if kind != "zebra" else (255, 255, 247))
    ellipse(cx, cy + radius * 0.14, radius * 0.09, radius * 0.065, dark)
    line(cx, cy + radius * 0.19, cx, cy + radius * 0.37, dark, 7)
    line(cx, cy + radius * 0.37, cx - radius * 0.13, cy + radius * 0.43, dark, 6)
    line(cx, cy + radius * 0.37, cx + radius * 0.13, cy + radius * 0.43, dark, 6)


def star(cx, cy, radius, color):
    points = []
    for index in range(10):
        angle = -math.pi / 2 + index * math.pi / 5
        scale = radius if index % 2 == 0 else radius * 0.38
        points.append((cx + math.cos(angle) * scale, cy + math.sin(angle) * scale))
    polygon(points, color)


def draw_icon(path):
    if platform.system() == "Darwin":
        subprocess.run(["swift", "Scripts/generate_app_icon.swift", str(path)], check=True)
        return

    # Radial royal-blue-to-turquoise backdrop with a softly lit center.
    center_x, center_y = 500, 460
    for y in range(SIZE):
        for x in range(SIZE):
            radius = min(1, math.hypot((x - center_x) / 760, (y - center_y) / 760))
            blend = radius ** 0.8
            glow = max(0, 1 - math.hypot((x - 340) / 680, (y - 300) / 680))
            inner = (29, 78, 216)
            outer = (6, 182, 212)
            color = tuple(int((a * (1 - blend) + b * blend) * (0.86 + glow * 0.14)) for a, b in zip(inner, outer))
            pixel(x, y, color)

    # Sunburst rays are deliberately subtle so the face remains legible at small sizes.
    for ray in range(24):
        angle = ray * math.tau / 24
        line(512, 500, 512 + math.cos(angle) * 760, 500 + math.sin(angle) * 760,
             (255, 210, 77), 25, alpha=0.09)

    # Golden rounded rim and glossy highlight.
    ellipse(512, 512, 484, 484, (255, 207, 79), alpha=0.92)
    ellipse(512, 512, 466, 466, (20, 112, 206))
    ellipse(512, 512, 451, 451, (56, 203, 218), alpha=0.14)
    line(230, 171, 408, 92, (255, 255, 255), 12, alpha=0.52)
    line(415, 89, 515, 73, (255, 255, 255), 7, alpha=0.35)

    # A large, plush golden-orange mane frames the close-up cub.
    cx, cy = 505, 520
    ellipse(cx + 8, cy + 14, 363, 378, (166, 68, 23), alpha=0.44)
    ellipse(cx, cy, 358, 365, (249, 115, 22))
    ellipse(cx - 18, cy - 25, 319, 329, (250, 204, 21))
    ellipse(cx, cy + 6, 285, 299, (247, 126, 32))
    for index in range(18):
        angle = index * math.tau / 18
        x = cx + math.cos(angle) * 302
        y = cy + math.sin(angle) * 310
        ellipse(x, y, 72, 75, (250, 151, 35))
        ellipse(x - 9, y - 10, 40, 43, (255, 196, 64), alpha=0.62)

    # Rounded ears and soft cream-colored face.
    for side in (-1, 1):
        ellipse(cx + side * 277, cy - 168, 92, 102, (231, 100, 26))
        ellipse(cx + side * 277, cy - 168, 56, 63, (255, 183, 142))
        ellipse(cx + side * 280, cy - 180, 22, 28, (255, 222, 191))
    ellipse(cx, cy + 9, 267, 292, (255, 221, 154))
    ellipse(cx - 28, cy - 84, 187, 142, (255, 233, 183), alpha=0.68)
    ellipse(cx - 110, cy + 118, 85, 50, (255, 150, 153), alpha=0.57)
    ellipse(cx + 110, cy + 118, 85, 50, (255, 150, 153), alpha=0.57)

    # Huge, excited eyes with layered irises and bright catchlights.
    for side in (-1, 1):
        eye_x, eye_y = cx + side * 106, cy - 28
        ellipse(eye_x, eye_y + 7, 76, 91, (196, 117, 50))
        ellipse(eye_x, eye_y, 69, 84, (255, 255, 250))
        ellipse(eye_x + side * 4, eye_y + 12, 39, 54, (74, 43, 26))
        ellipse(eye_x + side * 7, eye_y + 18, 25, 37, (39, 49, 67))
        ellipse(eye_x - 13, eye_y - 19, 21, 24, (255, 255, 255))
        ellipse(eye_x + 16, eye_y + 31, 9, 10, (255, 255, 255))
        line(eye_x - 54, eye_y - 73, eye_x - 8, eye_y - 83, (134, 65, 34), 16)

    # Open joyful smile, nose, muzzle, teeth and tongue.
    ellipse(cx, cy + 182, 134, 116, (147, 54, 41))
    ellipse(cx, cy + 202, 92, 65, (104, 35, 44))
    ellipse(cx, cy + 236, 62, 28, (245, 93, 113))
    polygon([(cx - 65, cy + 163), (cx - 43, cy + 133), (cx + 45, cy + 133), (cx + 67, cy + 163)],
            (255, 255, 240))
    ellipse(cx - 1, cy + 122, 49, 34, (101, 55, 39))
    ellipse(cx - 13, cy + 111, 12, 7, (255, 255, 255), alpha=0.72)
    line(cx - 7, cy + 145, cx - 7, cy + 167, (119, 62, 43), 7)
    line(cx - 7, cy + 167, cx - 43, cy + 174, (119, 62, 43), 7)
    line(cx - 7, cy + 167, cx + 31, cy + 173, (119, 62, 43), 7)

    # Curved banana and shiny red apple hover beside the cub's mouth.
    line(667, 581, 704, 624, (183, 104, 7), 63)
    line(682, 570, 722, 612, (255, 209, 31), 46)
    line(722, 612, 764, 630, (255, 209, 31), 42)
    line(764, 630, 803, 616, (255, 209, 31), 38)
    line(803, 616, 827, 578, (255, 209, 31), 32)
    line(689, 570, 722, 605, (255, 245, 141), 10)
    ellipse(670, 581, 13, 15, (120, 76, 33))
    ellipse(831, 574, 12, 15, (123, 72, 30))

    ellipse(815, 737, 79, 83, (151, 24, 35))
    ellipse(815, 729, 69, 75, (239, 45, 54))
    ellipse(784, 700, 22, 30, (255, 155, 133), alpha=0.82)
    line(816, 660, 822, 636, (91, 58, 31), 13)
    ellipse(845, 645, 31, 14, (49, 153, 79))
    line(817, 661, 845, 644, (32, 113, 56), 6)

    for x, y, radius in [(182, 427, 26), (846, 397, 20), (253, 742, 18), (675, 281, 17), (909, 806, 17)]:
        star(x, y, radius, (255, 246, 147))
        ellipse(x - radius * 0.2, y - radius * 0.25, radius * 0.18, radius * 0.18, (255, 255, 255))

    # PNG scanlines and chunks.
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)
        raw.extend(PIXELS[y * SIZE * 4:(y + 1) * SIZE * 4])

    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    Path(path).write_bytes(png)


if __name__ == "__main__":
    draw_icon("Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
