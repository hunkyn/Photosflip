"""Generates the 1024x1024 Photosflip app icon with no third-party libraries."""
import math
import struct
import zlib
from concurrent.futures import ProcessPoolExecutor

S = 1024
CX = S / 2.0
CY = S / 2.0


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def sd_rbox(x, y, cx, cy, hx, hy, r, deg):
    ang = math.radians(deg)
    c = math.cos(ang)
    s = math.sin(ang)
    dx = x - cx
    dy = y - cy
    lx = dx * c + dy * s
    ly = -dx * s + dy * c
    qx = abs(lx) - (hx - r)
    qy = abs(ly) - (hy - r)
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r, lx, ly


def cov(d):
    return clamp(0.5 - d)


def photo_color(u, v):
    # u, v are card-space coordinates in -1..1 (v grows downward).
    if v < 0.05:
        sky = mix((0.20, 0.18, 0.52), (0.98, 0.56, 0.34), clamp((v + 1.0) / 1.05))
    else:
        sky = mix((0.98, 0.56, 0.34), (1.0, 0.74, 0.36), clamp(v / 0.35))
    col = sky
    # Sun.
    sd = math.hypot(u + 0.28, v + 0.22)
    glow = clamp(1.0 - sd / 0.8) ** 2
    col = mix(col, (1.0, 0.86, 0.52), 0.55 * glow)
    col = mix(col, (1.0, 0.97, 0.82), cov(sd - 0.24))
    # Far hills.
    hill = 0.22 + 0.16 * math.sin(u * 2.3 + 0.6) + 0.06 * math.sin(u * 5.1)
    col = mix(col, (0.33, 0.16, 0.38), cov(v - hill))
    # Near hill with sunflowers field.
    field = 0.46 + 0.08 * math.sin(u * 3.0 + 1.4)
    n = 0.5 + 0.5 * math.sin(u * 13.0) * math.sin(v * 15.0)
    grass = mix((0.20, 0.30, 0.16), (0.92, 0.70, 0.16), clamp((v - field) * 1.8) * (0.35 + 0.65 * n * (n > 0.55)))
    col = mix(col, grass, cov(v - field))
    # Vignette.
    col = mix(col, (0.06, 0.05, 0.10), 0.35 * clamp((math.hypot(u, v) - 0.85) / 0.6))
    return col


def pixel(x, y):
    col = (0.035, 0.035, 0.045)  # black background

    # Back blue card.
    d, _, _ = sd_rbox(x, y, 575, 495, 196, 250, 56, 11)
    col = mix(col, (0.18, 0.42, 0.96), cov(d))

    # Middle cream card.
    d, _, _ = sd_rbox(x, y, 540, 500, 196, 250, 56, 4)
    col = mix(col, (0.98, 0.96, 0.92), cov(d))

    # Front photo card.
    d, lx, ly = sd_rbox(x, y, 492, 512, 196, 250, 52, -7)
    a = cov(d)
    if a > 0.0:
        u = lx / 196.0
        v = ly / 250.0
        col = mix(col, photo_color(u, v), a)
        # Thin white frame highlight.
        frame = cov(abs(d + 8) - 3)
        col = mix(col, (1.0, 1.0, 1.0), 0.35 * frame * a)

    # Play badge.
    bd = math.hypot(x - 742, y - 742) - 104
    col = mix(col, (0.04, 0.04, 0.05), cov(bd - 10))
    col = mix(col, (1.0, 1.0, 1.0), cov(bd))
    if bd < 0:
        # Triangle pointing right.
        px_ = x - 742
        py_ = y - 742
        tri = max(abs(py_) * 1.15 + px_ * 0.62 - 52, -(px_ + 34))
        col = mix(col, (0.06, 0.06, 0.08), cov(tri))
    return col


def render_row(y):
    row = bytearray()
    for x in range(S):
        c = pixel(x + 0.5, y + 0.5)
        row += bytes((int(clamp(c[0]) * 255 + 0.5), int(clamp(c[1]) * 255 + 0.5), int(clamp(c[2]) * 255 + 0.5)))
    return bytes(row)


def main():
    with ProcessPoolExecutor() as pool:
        rows = list(pool.map(render_row, range(S), chunksize=16))
    raw = b"".join(b"\x00" + row for row in rows)

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    out = "Photosflip/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    with open(out, "wb") as f:
        f.write(png)
    print("wrote", out, len(png), "bytes")


if __name__ == "__main__":
    main()
