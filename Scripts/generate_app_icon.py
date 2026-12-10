#!/usr/bin/env python3
"""Generate the ZooFeedRun app icon using only Python's standard library."""

import math
import struct
import zlib
from pathlib import Path


SIZE = 1024
PIXELS = bytearray(SIZE * SIZE * 4)


def blend_pixel(x, y, color, alpha=1.0):
    if not (0 <= x < SIZE and 0 <= y < SIZE):
        return
    index = (y * SIZE + x) * 4
    inverse = 1.0 - alpha
    PIXELS[index] = int(PIXELS[index] * inverse + color[0] * alpha)
    PIXELS[index + 1] = int(PIXELS[index + 1] * inverse + color[1] * alpha)
    PIXELS[index + 2] = int(PIXELS[index + 2] * inverse + color[2] * alpha)
    PIXELS[index + 3] = 255


def ellipse(cx, cy, rx, ry, color, alpha=1.0):
    left, right = max(0, int(cx - rx)), min(SIZE, int(cx + rx + 1))
    top, bottom = max(0, int(cy - ry)), min(SIZE, int(cy + ry + 1))
    rx2, ry2 = rx * rx, ry * ry
    for y in range(top, bottom):
        dy = (y - cy) * (y - cy) / ry2
        for x in range(left, right):
            if (x - cx) * (x - cx) / rx2 + dy <= 1:
                blend_pixel(x, y, color, alpha)


def radial_ellipse(cx, cy, rx, ry, center_color, edge_color):
    left, right = max(0, int(cx - rx)), min(SIZE, int(cx + rx + 1))
    top, bottom = max(0, int(cy - ry)), min(SIZE, int(cy + ry + 1))
    for y in range(top, bottom):
        dy = (y - cy) / ry
        for x in range(left, right):
            distance = math.sqrt(((x - cx) / rx) ** 2 + dy * dy)
            if distance <= 1:
                color = tuple(int(inner * (1 - distance) + outer * distance)
                              for inner, outer in zip(center_color, edge_color))
                blend_pixel(x, y, color)


def polygon(points, color, alpha=1.0):
    low = max(0, int(min(y for _, y in points)))
    high = min(SIZE - 1, int(max(y for _, y in points)))
    for y in range(low, high + 1):
        intersections = []
        for index, (x1, y1) in enumerate(points):
            x2, y2 = points[(index + 1) % len(points)]
            if (y1 <= y < y2) or (y2 <= y < y1):
                intersections.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
        intersections.sort()
        for index in range(0, len(intersections), 2):
            if index + 1 < len(intersections):
                for x in range(max(0, int(intersections[index])), min(SIZE, int(intersections[index + 1]) + 1)):
                    blend_pixel(x, y, color, alpha)


def line(x1, y1, x2, y2, color, width=8, alpha=1.0):
    steps = max(1, int(math.hypot(x2 - x1, y2 - y1)))
    radius = width / 2
    for step in range(steps + 1):
        amount = step / steps
        ellipse(x1 + (x2 - x1) * amount, y1 + (y2 - y1) * amount, radius, radius, color, alpha)


def star(cx, cy, outer, inner, color):
    points = []
    for index in range(10):
        angle = -math.pi / 2 + index * math.pi / 5
        radius = outer if index % 2 == 0 else inner
        points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
    polygon(points, color)


def make_png(path):
    stops = [
        (0.0, (56, 189, 248)),
        (0.50, (250, 204, 21)),
        (1.0, (74, 222, 128)),
    ]
    for y in range(SIZE):
        position = y / (SIZE - 1)
        for (start, color_a), (end, color_b) in zip(stops, stops[1:]):
            if start <= position <= end:
                blend = (position - start) / (end - start)
                color = tuple(int(a * (1 - blend) + b * blend) for a, b in zip(color_a, color_b))
                break
        for x in range(SIZE):
            blend_pixel(x, y, color)

    center_x, center_y = SIZE / 2, SIZE / 2
    for ray in range(32):
        angle = ray * math.tau / 32
        line(center_x, center_y, center_x + math.cos(angle) * 760,
             center_y + math.sin(angle) * 760, (255, 255, 255), width=34, alpha=0.055)
    ellipse(510, 250, 185, 185, (255, 250, 210), 0.13)
    ellipse(510, 250, 130, 130, (255, 255, 235), 0.12)

    # Soft ground shadow and rounded mane silhouette.
    ellipse(514, 852, 300, 58, (23, 102, 62), 0.22)
    for angle in range(0, 360, 30):
        a = math.radians(angle)
        ellipse(512 + math.cos(a) * 234, 530 + math.sin(a) * 234,
                126, 126, (225, 125, 29))
    ellipse(512, 520, 282, 286, (246, 157, 42))
    radial_ellipse(512, 520, 282, 286, (255, 195, 79), (180, 77, 24))
    ellipse(512, 477, 235, 248, (255, 190, 73))
    radial_ellipse(512, 548, 204, 210, (255, 237, 177), (226, 151, 66))
    ellipse(420, 341, 98, 102, (255, 205, 107), 0.45)

    # Ears.
    ellipse(293, 398, 99, 104, (190, 91, 39))
    ellipse(731, 398, 99, 104, (190, 91, 39))
    ellipse(296, 399, 62, 67, (255, 154, 151))
    ellipse(728, 399, 62, 67, (255, 154, 151))

    # Face, brow ridges, and bright eyes.
    ellipse(512, 548, 204, 210, (255, 214, 139))
    ellipse(422, 496, 68, 86, (255, 255, 255))
    ellipse(602, 496, 68, 86, (255, 255, 255))
    ellipse(432, 511, 37, 53, (57, 48, 47))
    ellipse(592, 511, 37, 53, (57, 48, 47))
    ellipse(420, 487, 17, 18, (255, 255, 255))
    ellipse(580, 487, 17, 18, (255, 255, 255))
    ellipse(447, 527, 8, 8, (255, 255, 255))
    ellipse(607, 527, 8, 8, (255, 255, 255))
    line(362, 402, 464, 390, (184, 107, 40), width=15)
    line(560, 390, 662, 402, (184, 107, 40), width=15)

    # Rosy cheeks and muzzle.
    ellipse(359, 624, 62, 39, (249, 133, 138), 0.74)
    ellipse(665, 624, 62, 39, (249, 133, 138), 0.74)
    ellipse(512, 635, 122, 82, (255, 239, 213))
    ellipse(455, 625, 64, 46, (255, 249, 231))
    ellipse(569, 625, 64, 46, (255, 249, 231))
    polygon([(477, 577), (547, 577), (512, 612)], (123, 61, 49))
    line(512, 611, 512, 654, (123, 61, 49), width=10)
    line(512, 651, 472, 679, (123, 61, 49), width=9)
    line(512, 651, 552, 679, (123, 61, 49), width=9)

    # Floating golden apple, glossy leaf, and sparkles.
    ellipse(787, 291, 91, 88, (189, 107, 20), 0.22)
    ellipse(782, 273, 72, 76, (255, 193, 32))
    ellipse(756, 245, 24, 27, (255, 239, 139), 0.8)
    line(786, 202, 796, 178, (100, 117, 41), width=13)
    ellipse(824, 184, 34, 17, (74, 166, 80))
    star(878, 383, 40, 18, (255, 255, 255))
    star(681, 248, 25, 11, (255, 255, 240))
    star(252, 600, 23, 10, (255, 255, 245))
    star(758, 764, 29, 13, (255, 255, 245))

    # Soft edge vignette gives the icon a polished rim without a hard frame.
    for y in range(SIZE):
        for x in range(SIZE):
            edge = min(x, y, SIZE - 1 - x, SIZE - 1 - y)
            alpha = max(0.0, min(0.22, (48 - edge) / 48 * 0.22))
            if alpha:
                blend_pixel(x, y, (18, 74, 74), alpha)

    raw = bytearray()
    stride = SIZE * 4
    for y in range(SIZE):
        raw.append(0)
        raw.extend(PIXELS[y * stride:(y + 1) * stride])

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    Path(path).write_bytes(png)


if __name__ == "__main__":
    make_png("Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
