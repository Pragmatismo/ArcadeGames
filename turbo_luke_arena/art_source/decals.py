#!/usr/bin/env python3
"""Draws art/decals.png: chequers, badges, nose art, flames and warning stripes, all on one sheet.
Fonts: Kanit, Mr Dafoe (both OFL) and TeX Gyre Heros."""
import math, os, subprocess
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "turbo_luke", "art", "decals.png")
TEAL, PINK, GOLD, INK, CREAM, ORANGE = "#35e6d5", "#ff2f8a", "#ffc93c", "#170c2b", "#fff3d6", "#ff7a1f"

# where things are on the sheet: x, y, width, height out of 1024. The model scripts import this
CELLS = dict(luke=(0, 0, 256, 256), blue=(256, 0, 256, 256), check=(512, 0, 256, 256), hazard=(768, 0, 256, 256),
             redline=(0, 256, 512, 128), seven=(0, 384, 256, 128), damnd=(256, 384, 256, 128), shark=(512, 256, 512, 256),
             flames=(0, 512, 512, 256), gang=(512, 512, 256, 256), fire=(768, 512, 256, 256),
             girl=(0, 768, 256, 256), zigzag=(256, 768, 256, 256), charlie=(512, 768, 512, 128), stripes=(512, 896, 256, 128), gauge=(768, 896, 128, 128), star=(896, 896, 128, 128))

def uv(name, u, v):
    x, y, w, h = CELLS[name]; m = 1.5
    return ((x + m + u * (w - 2 * m)) / 1024, (y + m + v * (h - 2 * m)) / 1024)

def grid(x, y, w, n, a, b):
    s = w / n
    return "".join(f'<rect x="{x + i * s:.2f}" y="{y + j * s:.2f}" width="{s + .3:.2f}" height="{s + .3:.2f}" fill="{a if (i + j) % 2 else b}"/>' for i in range(n) for j in range(n))

def star(cx, cy, r, r2, n=5, rot=-90, fill=CREAM, extra=""):
    p = " ".join(f"{cx + (r if i % 2 == 0 else r2) * math.cos(math.radians(rot + 180 * i / n)):.1f},{cy + (r if i % 2 == 0 else r2) * math.sin(math.radians(rot + 180 * i / n)):.1f}" for i in range(2 * n))
    return f'<polygon points="{p}" fill="{fill}" {extra}/>'

def cell(name, body):
    x, y, w, h = CELLS[name]
    return f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 {w} {h}" overflow="hidden">{body}</svg>'

def flames(w, h, layers):
    out = ""
    for k, (c, s) in enumerate(layers):
        # licks run back from the left edge
        d = f"M0,0 "
        n = 5
        for i in range(n):
            y0 = h * i / n; y1 = h * (i + 1) / n; m = (y0 + y1) / 2
            L = w * s * (0.62 + 0.36 * math.sin(i * 2.4 + 0.8))
            d += f"L0,{y0:.0f} C{L * .35:.0f},{y0 + 4:.0f} {L * .55:.0f},{y0 - 10 + 8 * (i % 2):.0f} {L:.0f},{m - 14 + 8 * (i % 3):.0f} C{L * .7:.0f},{m + 4:.0f} {L * .45:.0f},{m + 2:.0f} {L * .30:.0f},{y1 - 3:.0f} C{L * .2:.0f},{y1 + 2:.0f} {L * .12:.0f},{y1:.0f} 0,{y1:.0f} "
        out += f'<path d="{d}Z" fill="{c}"/>'
    return out

parts = []
# Luke's jacket: a winged turbo bolt
wing = "M0,0 C-26,-34 -70,-40 -104,-34 C-92,-24 -84,-20 -74,-17 C-88,-15 -94,-13 -98,-9 C-84,-3 -76,-2 -66,-1 C-76,3 -80,6 -82,10 C-58,18 -26,16 0,8 Z"
parts.append(cell("luke", f'''<circle cx="128" cy="118" r="62" fill="{TEAL}"/><circle cx="128" cy="118" r="52" fill="{INK}"/>
<g transform="translate(94,122) scale(0.86)"><path d="{wing}" fill="{GOLD}"/></g><g transform="translate(162,122) scale(-0.86,0.86)"><path d="{wing}" fill="{GOLD}"/></g>
<path d="M146,46 L96,128 L124,128 L108,192 L164,104 L134,104 Z" fill="{PINK}" stroke="{CREAM}" stroke-width="7" stroke-linejoin="round"/>
<text x="128" y="238" font-family="Kanit" font-weight="900" font-style="italic" font-size="50" text-anchor="middle" fill="{TEAL}">TURBO</text>'''))
parts.append(cell("blue", grid(0, 0, 256, 8, "#1f3fae", GOLD)))
parts.append(cell("check", grid(0, 0, 256, 8, INK, CREAM)))
parts.append(cell("hazard", f'<rect width="256" height="256" fill="{INK}"/>' + "".join(f'<polygon points="{x},256 {x + 32},256 {x + 288},0 {x + 256},0" fill="{ORANGE}"/>' for x in range(-256, 256, 64))))
parts.append(cell("redline", f'<text x="250" y="98" font-family="Mr Dafoe" font-size="140" text-anchor="middle" fill="{PINK}" stroke="{CREAM}" stroke-width="5" paint-order="stroke">Redline</text>'))
parts.append(cell("seven", f'<ellipse cx="128" cy="64" rx="66" ry="58" fill="{CREAM}"/><ellipse cx="128" cy="64" rx="57" ry="49" fill="none" stroke="{TEAL}" stroke-width="6"/><text x="124" y="99" font-family="Kanit" font-weight="900" font-style="italic" font-size="100" text-anchor="middle" fill="{INK}">7</text>'))
parts.append(cell("damnd", f'<rect x="6" y="22" width="244" height="84" fill="{INK}"/><rect x="6" y="98" width="122" height="8" fill="{TEAL}"/><rect x="128" y="98" width="122" height="8" fill="{PINK}"/><text x="126" y="68" font-family="Kanit" font-weight="900" font-style="italic" font-size="50" text-anchor="middle" fill="{CREAM}">DAMND</text><text x="128" y="92" font-family="Kanit" font-weight="700" font-style="italic" font-size="22" letter-spacing="3" text-anchor="middle" fill="{GOLD}">AMUSEMENTS</text>'))
# a grin for the front of the big rockets
teeth = lambda y, d, n: "".join(f'<polygon points="{i * 512 / n:.0f},{y} {(i + 1) * 512 / n:.0f},{y} {(i + .5) * 512 / n:.0f},{y + d}" fill="{CREAM}"/>' for i in range(n))
parts.append(cell("shark", f'<path d="M0,96 C120,60 380,60 512,110 L512,190 C380,236 120,236 0,200 Z" fill="#b0123a"/><path d="M0,96 C120,60 380,60 512,110" fill="none" stroke="{INK}" stroke-width="8"/><path d="M0,200 C120,236 380,236 512,190" fill="none" stroke="{INK}" stroke-width="8"/>' + teeth(84, 52, 9) + teeth(216, -50, 9) + f'<ellipse cx="250" cy="34" rx="34" ry="24" fill="{CREAM}"/><circle cx="238" cy="36" r="12" fill="{INK}"/><path d="M206,16 L296,8" stroke="{INK}" stroke-width="9"/>'))
parts.append(cell("flames", flames(512, 256, [("#ff3d1f", 1.0), ("#ff8a1f", 0.80), ("#ffd23c", 0.58), ("#fff6d0", 0.30)])))
# The Backfires: a grinning piston on crossed exhausts, trailing fire
parts.append(cell("gang", f'''<g stroke="{INK}" stroke-width="6" stroke-linejoin="round"><path d="M128,8 C100,44 128,54 104,84 C96,60 82,58 78,40 C54,72 58,96 72,120 L184,120 C200,96 204,70 178,38 C174,60 162,62 152,84 C134,56 156,42 128,8 Z" fill="{ORANGE}"/>
<path d="M30,232 L56,250 L226,150 L204,122 Z" fill="#c9b9d6"/><path d="M226,232 L200,250 L30,150 L52,122 Z" fill="#c9b9d6"/>
<path d="M66,112 h124 v72 c0,20 -22,24 -26,40 h-72 c-4,-16 -26,-20 -26,-40 Z" fill="{CREAM}"/></g><rect x="66" y="112" width="124" height="16" fill="{INK}"/><rect x="66" y="134" width="124" height="6" fill="#c9b9d6"/>
<path d="M80,150 L118,162 L112,182 L86,178 Z" fill="{INK}"/><path d="M176,150 L138,162 L144,182 L170,178 Z" fill="{INK}"/><circle cx="104" cy="171" r="5" fill="{ORANGE}"/><circle cx="152" cy="171" r="5" fill="{ORANGE}"/>
<path d="M92,196 h72 v16 h-72 Z" fill="{INK}"/>''' + "".join(f'<rect x="{95 + i * 12}" y="198" width="8" height="12" fill="{CREAM}"/>' for i in range(6))))
parts.append(cell("fire", f'<path d="M128,16 C84,72 128,92 100,138 C92,112 78,104 72,82 C34,134 42,186 74,216 C96,236 160,238 184,214 C222,176 218,124 182,78 C178,104 168,112 158,136 C132,92 164,66 128,16 Z" fill="{GOLD}"/><path d="M128,110 C108,144 126,156 112,182 C106,170 100,164 98,154 C82,184 92,206 110,216 C124,222 144,220 154,210 C172,192 168,166 154,150 C152,164 148,168 144,178 C132,156 144,136 128,110 Z" fill="{INK}"/>'))
# nose art, bomber style: a pin-up in outline, riding a crescent moon with a telephone
parts.append(cell("girl", f'''<circle cx="128" cy="128" r="118" fill="#231046"/><circle cx="128" cy="128" r="118" fill="none" stroke="{GOLD}" stroke-width="7"/>
<path d="M196,56 A92,92 0 1 0 196,206 A74,74 0 1 1 196,56 Z" fill="{GOLD}"/>
<g><path d="M118,96 C110,112 108,128 114,142 C120,154 138,158 152,156 L206,152 L212,160 L150,176 C126,180 104,172 96,152 C92,134 98,112 106,96 Z" fill="#ffc7a8"/>
<path d="M106,94 C100,112 98,130 104,146 C114,154 126,152 132,146 C126,130 124,112 122,98 Z" fill="{PINK}"/><path d="M204,150 L222,146 L214,163 Z" fill="{PINK}"/>
<circle cx="116" cy="78" r="13" fill="#ffc7a8"/><path d="M116,60 C96,58 90,76 98,92 C104,100 100,108 92,112 C108,112 114,98 110,84 C118,80 126,80 130,72 C128,64 124,60 116,60 Z" fill="#8a2a1c"/>
<path d="M112,100 C130,104 142,98 148,86 L154,90 C148,108 130,114 114,110 Z" fill="#ffc7a8"/><path d="M146,76 l14,10 l-5,7 l-14,-10 Z" fill="{TEAL}"/></g>''' + star(60, 60, 12, 5) + star(200, 104, 9, 4) + star(214, 196, 8, 3)))
parts.append(cell("zigzag", f'<rect width="256" height="256" fill="#2a1046"/>' + "".join(f'<polyline points="{" ".join(f"{x},{y + (22 if (x // 32) % 2 else 0)}" for x in range(0, 289, 32))}" fill="none" stroke="{c}" stroke-width="13"/>' for y, c in ((18, TEAL), (82, PINK), (146, GOLD), (210, TEAL)))))
parts.append(cell("charlie", f'<text x="256" y="100" font-family="Mr Dafoe" font-size="136" text-anchor="middle" fill="{GOLD}" stroke="{INK}" stroke-width="12" paint-order="stroke">Charlie</text>'))
parts.append(cell("stripes", "".join(f'<rect y="{i * 32}" width="256" height="16" fill="{c}"/>' for i, c in enumerate((TEAL, PINK, GOLD, TEAL)))))
parts.append(cell("gauge", f'<circle cx="64" cy="64" r="60" fill="{CREAM}"/><circle cx="64" cy="64" r="50" fill="{INK}"/>' + "".join(f'<line x1="{64 + 34 * math.cos(math.radians(a)):.1f}" y1="{64 + 34 * math.sin(math.radians(a)):.1f}" x2="{64 + 46 * math.cos(math.radians(a)):.1f}" y2="{64 + 46 * math.sin(math.radians(a)):.1f}" stroke="{CREAM if a < 350 else PINK}" stroke-width="5"/>' for a in range(150, 400, 25)) + f'<line x1="64" y1="64" x2="94" y2="38" stroke="{PINK}" stroke-width="7" stroke-linecap="round"/>'))
parts.append(cell("star", star(64, 68, 58, 24)))

svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="2048" viewBox="0 0 1024 1024">{"".join(parts)}</svg>'
if __name__ == "__main__":
    open("/tmp/decals.svg", "w").write(svg)
    subprocess.check_call(["rsvg-convert", "/tmp/decals.svg", "-o", "/tmp/decals.png"])
    im = cv2.imread("/tmp/decals.png", cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    a = im[..., 3:]; p = cv2.resize(np.dstack([im[..., :3] * a, a]), (1024, 1024), interpolation=cv2.INTER_AREA)
    a = p[..., 3:]; c = p[..., :3] / np.maximum(a, 1e-4)
    # bleed colours outwards so edges don't pick up a dark fringe
    b = cv2.GaussianBlur(p, (0, 0), 3); bc = b[..., :3] / np.maximum(b[..., 3:], 1e-4)
    c = np.where(a > 0.02, c, np.where(b[..., 3:] > 1e-3, bc, 0.2))
    p = np.dstack([c, a]); p[0:2, 0:2] = 0
    cv2.imwrite(OUT, np.clip(p * 255 + 0.5, 0, 255).astype(np.uint8))
    chk = p[..., :3] * a + (1 - a) * np.array([0.45, 0.35, 0.4])
    cv2.imwrite("/tmp/decals_view.jpg", np.clip(chk * 255, 0, 255).astype(np.uint8))
