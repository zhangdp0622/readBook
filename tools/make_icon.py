# -*- coding: utf-8 -*-
"""纯标准库生成 1024x1024 iOS App 图标（无第三方依赖）。
设计：靛紫渐变背景 + 展开的书本 + 星光点缀，2x2 超采样抗锯齿。
"""
import zlib
import struct
import os

W = H = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "App", "Assets.xcassets", "AppIcon.appiconset", "icon_1024.png")


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def lerp(a, b, t):
    return a + (b - a) * t


def bg(x, y):
    # 对角渐变：深靛蓝 -> 紫罗兰 -> 暖品红
    t = clamp((x * 0.45 + y * 0.55) / (W + H))
    if t < 0.55:
        u = t / 0.55
        r = lerp(26, 92, u)
        g = lerp(28, 48, u)
        b = lerp(64, 122, u)
    else:
        u = (t - 0.55) / 0.45
        r = lerp(92, 148, u)
        g = lerp(48, 62, u)
        b = lerp(122, 138, u)
    # 中心径向提亮
    dx = (x - W / 2) / (W / 2)
    dy = (y - H / 2) / (H / 2)
    d = clamp(1.0 - (dx * dx + dy * dy) * 0.55)
    glow = d * d * 18
    return (r + glow, g + glow, b + glow)


def in_poly(x, y, poly):
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y):
            xin = (xj - xi) * (y - yi) / (yj - yi) + xi
            if x < xin:
                inside = not inside
        j = i
    return inside


def in_rect(x, y, x0, y0, x1, y1):
    return x0 <= x <= x1 and y0 <= y <= y1


# 书本几何（打开的书，中间书脊低、两侧展开）
left_page = [(132, 292), (502, 374), (502, 674), (132, 606)]
right_page = [(522, 374), (892, 292), (892, 606), (522, 674)]
shadow_left = [(146, 312), (508, 388), (508, 692), (146, 616)]
shadow_right = [(516, 388), (878, 312), (878, 616), (516, 692)]
spine = (500, 372, 524, 676)

# 书页文字线（每页 4 条）
def text_lines(side):
    lines = []
    for i in range(4):
        if side == "left":
            xa, xb = 176, 456
            ya = 292 + (xa - 132) * 82 / 370 + 58 + i * 52
            yb = 292 + (xb - 132) * 82 / 370 + 58 + i * 52
        else:
            xa, xb = 568, 848
            ya = 374 - (xa - 522) * 82 / 370 + 58 + i * 52
            yb = 374 - (xb - 522) * 82 / 370 + 58 + i * 52
        lines.append((xa, ya, xb, yb))
    return lines

lines_left = text_lines("left")
lines_right = text_lines("right")

# 四角星
def star_poly(cx, cy, r1, r2):
    return [
        (cx, cy - r1), (cx + r2, cy - r2), (cx + r1, cy),
        (cx + r2, cy + r2), (cx, cy + r1), (cx - r2, cy + r2),
        (cx - r1, cy), (cx - r2, cy - r2),
    ]

stars = [
    star_poly(512, 150, 30, 8),
    star_poly(404, 196, 17, 5),
    star_poly(620, 196, 17, 5),
    star_poly(470, 232, 10, 3),
    star_poly(554, 232, 10, 3),
]

# 包围盒加速
def bbox(poly):
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    return min(xs), min(ys), max(xs), max(ys)

b_shadow = [bbox(shadow_left), bbox(shadow_right)]
b_pages = [bbox(left_page), bbox(right_page)]
b_lines = []
for ln in lines_left + lines_right:
    b_lines.append((min(ln[0], ln[2]) - 5, min(ln[1], ln[3]) - 5,
                    max(ln[0], ln[2]) + 5, max(ln[1], ln[3]) + 5))
b_stars = [bbox(s) for s in stars]


def in_line(x, y, ln):
    xa, ya, xb, yb = ln
    if not (min(xa, xb) - 5 <= x <= max(xa, xb) + 5 and
            min(ya, yb) - 5 <= y <= max(ya, yb) + 5):
        return False
    t = clamp((x - xa) / (xb - xa)) if xb != xa else 0.0
    cy = ya + t * (yb - ya)
    return abs(y - cy) <= 3.5


SUB = [(0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75)]

rows = []
for py in range(H):
    row = bytearray()
    for px in range(W):
        r, g, b = bg(px + 0.5, py + 0.5)
        c_sh = c_pg = c_sp = c_ln = c_st = 0
        for sx, sy in SUB:
            x, y = px + sx, py + sy
            for poly, bb in zip([shadow_left, shadow_right], b_shadow):
                if bb[0] <= x <= bb[2] and bb[1] <= y <= bb[3] and in_poly(x, y, poly):
                    c_sh += 1
            for poly, bb in zip([left_page, right_page], b_pages):
                if bb[0] <= x <= bb[2] and bb[1] <= y <= bb[3] and in_poly(x, y, poly):
                    c_pg += 1
            if in_rect(x, y, *spine):
                c_sp += 1
            for ln, bb in zip(lines_left + lines_right, b_lines):
                if bb[0] <= x <= bb[2] and bb[1] <= y <= bb[3] and in_line(x, y, ln):
                    c_ln += 1
                    break
            for poly, bb in zip(stars, b_stars):
                if bb[0] <= x <= bb[2] and bb[1] <= y <= bb[3] and in_poly(x, y, poly):
                    c_st += 1
                    break
        # 分层混合
        if c_sh:
            a = (c_sh / 4) * 0.32
            r, g, b = lerp(r, 8, a), lerp(g, 6, a), lerp(b, 20, a)
        if c_pg:
            a = c_pg / 4
            r, g, b = lerp(r, 255, a), lerp(g, 249, a), lerp(b, 232, a)
        if c_sp:
            a = (c_sp / 4) * 0.9
            r, g, b = lerp(r, 74, a), lerp(g, 50, a), lerp(b, 44, a)
        if c_ln:
            a = (c_ln / 4) * 0.55
            r, g, b = lerp(r, 196, a), lerp(g, 168, a), lerp(b, 132, a)
        if c_st:
            a = c_st / 4
            r, g, b = lerp(r, 255, a), lerp(g, 226, a), lerp(b, 150, a)
        row.extend((int(clamp(r, 0, 255)), int(clamp(g, 0, 255)), int(clamp(b, 0, 255)), 255))
    rows.append(bytes(row))

raw = b"".join(b"\x00" + r for r in rows)


def chunk(typ, data):
    c = struct.pack(">I", len(data)) + typ + data
    c += struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)
    return c


png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(raw, 9))
png += chunk(b"IEND", b"")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "wb") as f:
    f.write(png)
print("生成:", os.path.abspath(OUT))
print("大小:", len(png), "bytes")
