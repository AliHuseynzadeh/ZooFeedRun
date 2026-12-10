#!/usr/bin/env python3
"""Draw the ZooFeedRunner_v1 icon with the Python standard library."""

import math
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


def draw_icon(path):
    stops = [(0.0, (42, 174, 237)), (0.50, (255, 203, 54)), (1.0, (73, 200, 101))]
    for y in range(SIZE):
        t = y / (SIZE - 1)
        for (start, a), (end, b) in zip(stops, stops[1:]):
            if start <= t <= end:
                amount = (t - start) / (end - start)
                color = tuple(int(left * (1 - amount) + right * amount) for left, right in zip(a, b))
                break
        for x in range(SIZE):
            pixel(x, y, color)

    for ray in range(24):
        angle = ray * math.tau / 24
        line(512, 495, 512 + math.cos(angle) * 710, 495 + math.sin(angle) * 710,
             (255, 255, 255), 21, alpha=0.075)

    # Soft meadow, sun and distant hills.
    ellipse(512, 215, 160, 160, (255, 249, 203))
    ellipse(512, 215, 120, 120, (255, 255, 233))
    ellipse(240, 846, 410, 218, (102, 205, 105))
    ellipse(790, 850, 430, 225, (44, 168, 88))

    # Four small, friendly animal portraits frame the zookeeper.
    face(239, 297, 112, "lion")
    face(785, 297, 112, "giraffe")
    face(235, 755, 112, "monkey")
    face(789, 755, 112, "zebra")

    # Zookeeper's shirt and arms, followed by a round, smiling face.
    polygon([(350, 1024), (388, 724), (457, 667), (567, 667), (640, 724), (676, 1024)],
            (17, 137, 166))
    polygon([(422, 715), (512, 764), (600, 715), (630, 1024), (393, 1024)],
            (242, 110, 34))
    line(400, 772, 332, 870, (17, 137, 166), 52)
    line(622, 770, 690, 846, (17, 137, 166), 52)
    ellipse(512, 497, 148, 160, (186, 110, 68))
    ellipse(512, 481, 132, 143, (244, 190, 143))
    for side in (-1, 1):
        ellipse(512 + side * 111, 492, 28, 37, (225, 151, 105))
        ellipse(512 + side * 53, 482, 28, 35, (255, 255, 255))
        ellipse(512 + side * 53, 487, 13, 21, (52, 48, 47))
        ellipse(512 + side * 59, 477, 7, 8, (255, 255, 255))
    ellipse(512, 538, 18, 13, (131, 72, 50))
    line(512, 545, 512, 570, (118, 63, 48), 7)
    line(512, 570, 486, 582, (118, 63, 48), 6)
    line(512, 570, 538, 582, (118, 63, 48), 6)

    # Safari hat and band.
    ellipse(512, 363, 211, 37, (91, 124, 54))
    ellipse(512, 345, 144, 55, (112, 149, 65))
    polygon([(392, 348), (420, 239), (606, 239), (634, 348)], (112, 149, 65))
    line(410, 325, 614, 325, (229, 151, 43), 20)
    ellipse(422, 310, 18, 12, (255, 221, 130))

    # Treat in the zookeeper's raised hand.
    line(671, 829, 745, 737, (244, 190, 143), 31)
    line(737, 726, 793, 673, (126, 74, 30), 13)
    banana = [(766, 664), (801, 647), (836, 685), (811, 727), (786, 701)]
    polygon(banana, (255, 218, 48))
    line(775, 673, 808, 704, (255, 240, 137), 9)
    ellipse(763, 667, 9, 9, (129, 72, 33))
    ellipse(837, 684, 9, 9, (129, 72, 33))
    for x, y, radius in [(337, 500, 18), (682, 434, 14), (512, 174, 18), (895, 530, 15)]:
        line(x - radius, y, x + radius, y, (255, 255, 245), 7)
        line(x, y - radius, x, y + radius, (255, 255, 245), 7)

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
