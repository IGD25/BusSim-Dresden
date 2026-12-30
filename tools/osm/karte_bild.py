#!/usr/bin/env python3
"""Zeichnet die Spielkarte für die Doku: docs/karte/uebersicht.png und innenstadt.png.
Quellen: godot/data (Straßen, Haltestellen, Linien, Tankstellen), werkhoefe.gd, race.gd und der OSM-Ausschnitt
(Wasser, Grün, Gebäude). Aufruf aus dem Repository: python tools/osm/karte_bild.py  (braucht Pillow und osmium)."""
import json, math, os, re
import osmium
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
def p(*a): return os.path.join(ROOT, *a)
city = json.load(open(p("godot", "data", "city.json"), encoding="utf-8"))
lines = json.load(open(p("godot", "data", "lines.json"), encoding="utf-8"))["lines"]
fuel = json.load(open(p("godot", "data", "tankstellen.json"), encoding="utf-8"))
src = open(p("godot", "werkhoefe.gd"), encoding="utf-8").read()
shops = [(float(a), float(b)) for a, b in re.findall(r'\[Vector2\(([-\d.]+), ([-\d.]+)\), [-\d.]+, Vector2', src)]
src = open(p("godot", "race.gd"), encoding="utf-8").read()
races = [(int(a), float(x), float(z), n) for a, x, z, n in
         re.findall(r'\t\[(\d), Vector2\(([-\d.]+), ([-\d.]+)\), "([^"]+)", Vector2', src)]

ALT_LON, ALT_LAT = 13.7403, 51.0508
MX, MZ = 111320 * math.cos(math.radians(51.045)), 110540
water, green, bld, rail = [], [], [], []


class H(osmium.SimpleHandler):
    def way(self, w):
        t = w.tags
        kind = None
        if "building" in t: kind = bld
        elif t.get("natural") == "water" or t.get("waterway") == "riverbank": kind = water
        elif t.get("landuse") in ("forest", "grass", "meadow", "cemetery", "allotments") or t.get("leisure") in ("park", "garden") or t.get("natural") == "wood": kind = green
        elif t.get("railway") in ("rail", "tram"): kind = rail
        if kind is None: return
        pts = [((n.lon - ALT_LON) * MX, -(n.lat - ALT_LAT) * MZ) for n in w.nodes if n.location.valid()]
        if len(pts) > 1: kind.append(pts)

    def area(self, a):
        t = a.tags
        if a.from_way() or not (t.get("natural") == "water" or t.get("waterway") == "riverbank"): return
        for o in a.outer_rings():
            water.append([((n.lon - ALT_LON) * MX, -(n.lat - ALT_LAT) * MZ) for n in o])


H().apply_file(p("tools", "osm", "data", "dresden_cut3.osm.pbf"), locations=True, idx="flex_mem")


def font(size, bold=False):
    for f in (["DejaVuSans-Bold.ttf", "arialbd.ttf"] if bold else ["DejaVuSans.ttf", "arial.ttf"]):
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default(size)


def zeichne(name, box, scale, detail):
    x0, z0, x1, z1 = box
    img = Image.new("RGB", (round((x1 - x0) * scale), round((z1 - z0) * scale)), (233, 230, 222))
    d = ImageDraw.Draw(img)
    def q(x, z): return ((x - x0) * scale, (z - z0) * scale)
    def drin(pts): return any(x0 <= x <= x1 and z0 <= z <= z1 for x, z in pts)
    for pts in green:
        if drin(pts) and len(pts) > 2: d.polygon([q(*a) for a in pts], fill=(198, 219, 172))
    for pts in water:
        if len(pts) > 2: d.polygon([q(*a) for a in pts], fill=(140, 187, 222))
    for pts in bld:
        if drin(pts) and len(pts) > 2: d.polygon([q(*a) for a in pts], fill=(196, 186, 176))
    for pts in rail:
        if drin(pts): d.line([q(*a) for a in pts], fill=(130, 125, 135), width=max(1, round(1.2 * scale)))
    farbe = {0: (105, 108, 116), 1: (204, 96, 40), 2: (158, 140, 110)}
    for b in (0, 2, 1):
        for r in city["roads"]:
            if (r[5] >> 1) & 3 != b: continue
            pts = list(zip(r[2][::2], r[2][1::2]))
            if drin(pts): d.line([q(*a) for a in pts], fill=farbe[b], width=max(1, round(r[4] * 2 * scale)), joint="curve")
    for i, l in enumerate(lines):
        for r in l["dirs"][:1]:
            pts = list(zip(r["path"][::2], r["path"][1::2]))
            d.line([q(*a) for a in pts], fill=l["color"], width=8 if detail else 7, joint="curve")

    def punkt(x, z, r, col, text="", tf=None, kasten=False):
        if not (x0 <= x <= x1 and z0 <= z <= z1): return
        u, v = q(x, z)
        (d.rectangle if kasten else d.ellipse)([u - r, v - r, u + r, v + r], fill=col, outline="white", width=3)
        if text:
            d.text((u, v), text, fill="white", font=tf, anchor="mm")

    def schild(x, z, text, f, col=(30, 30, 36), dy=0):
        if x0 <= x <= x1 and z0 <= z <= z1:
            u, v = q(x, z)
            d.text((u, v + dy), text, fill=col, font=f, anchor="mm", stroke_width=4, stroke_fill="white")

    if detail:
        for s in city["stops"]:
            punkt(s[1], s[2], 8, (30, 30, 36))
        besetzt = []
        laengste = {}
        for r in city["roads"]:
            n = city["names"][r[6]]
            if not n or r[0] < 1: continue
            pts = list(zip(r[2][::2], r[2][1::2]))
            L = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
            m = pts[len(pts) // 2]
            if drin([m]) and L > laengste.get(n, (0,))[0]: laengste[n] = (L, m, r[0])
        for n, (L, m, t) in sorted(laengste.items(), key=lambda e: (-e[1][2], -e[1][0])):
            u, v = q(*m)
            bb = d.textbbox((u, v), n, font=font(20), anchor="mm")
            if any(not (bb[2] < c[0] or bb[0] > c[2] or bb[3] < c[1] or bb[1] > c[3]) for c in besetzt): continue
            besetzt.append(bb)
            d.text((u, v), n, fill=(40, 40, 48), font=font(20), anchor="mm", stroke_width=3, stroke_fill="white")
    r = 13 if detail else 11
    for f in fuel:
        punkt(f[0], f[1], r, (30, 160, 90) if int(f[2]) == 1 else (235, 150, 20), "L" if int(f[2]) == 1 else "T", font(17, True), True)
    for i, (x, z) in enumerate(shops):
        punkt(x, z, r + 9, (16, 124, 120), "W%d" % (i + 1), font(18, True), True)
    for n, (art, x, z, ort) in enumerate(races):
        punkt(x, z, r + 8, (40, 100, 220) if art == 1 else (210, 40, 40), str(n + 1), font(19, True))
    for ort, x, z in (("Altmarkt", 0, -230), ("Löbtau", -2450, 750), ("Plauen", -1500, 2700), ("Südhöhe", -600, 3600), ("Strehlen", 900, 2500),
                      ("Striesen", 3500, 900), ("Blasewitz", 4700, 500), ("Loschwitz", 5500, -700), ("Bühlau", 7900, -1400),
                      ("Fernsehturm", 7200, -150), ("Neustadt", 200, -1700), ("Johannstadt", 2000, -500)):
        if not detail: schild(x, z, ort, font(52, True))

    # Legende, Maßstab, Quellen
    zeilen = [("strich", (105, 108, 116), "Asphalt"), ("strich", (204, 96, 40), "Kopfsteinpflaster"), ("strich", (158, 140, 110), "Betonpflaster")]
    zeilen += [("strich", l["color"], "Linie %s" % l["ref"]) for l in lines]
    zeilen += [("kasten", (16, 124, 120), "Werkstatt W1 bis W8"), ("kasten", (235, 150, 20), "Tankstelle"), ("kasten", (30, 160, 90), "Ladesäule"),
               ("punkt", (40, 100, 220), "Rennfeld, organisiert"), ("punkt", (210, 40, 40), "Rennfeld, illegal")]
    if detail: zeilen.append(("punkt", (30, 30, 36), "Haltestelle"))
    f = font(30)
    h = 46 * len(zeilen) + 130
    w, h0 = 440, img.height - h - 20
    lx = 20 if detail else img.width - w - 20
    if not detail: h0 = img.height - h - 110
    d.rectangle([lx, h0, lx + w, h0 + h], fill=(255, 255, 255), outline=(60, 60, 70), width=3)
    d.text((lx + 20, h0 + 34), "Legende", fill=(20, 20, 30), font=font(36, True), anchor="lm")
    for i, (art, col, txt) in enumerate(zeilen):
        y = h0 + 86 + 46 * i
        if art == "strich": d.line([lx + 20, y, lx + 80, y], fill=col, width=10)
        elif art == "kasten": d.rectangle([lx + 35, y - 16, lx + 67, y + 16], fill=col)
        else: d.ellipse([lx + 35, y - 16, lx + 67, y + 16], fill=col)
        d.text((lx + 100, y), txt, fill=(30, 30, 36), font=f, anchor="lm")
    lang = 1000 if not detail else 200
    y = img.height - 40
    xa = img.width - 40 - lang * scale
    d.line([xa, y, img.width - 40, y], fill=(20, 20, 30), width=8)
    d.text(((xa + img.width - 40) / 2, y - 28), "1 km" if lang == 1000 else "200 m", fill=(20, 20, 30), font=font(30, True), anchor="mm", stroke_width=4, stroke_fill="white")
    d.text((img.width / 2, img.height - 24), "Kartendaten © OpenStreetMap-Mitwirkende, ODbL", fill=(40, 40, 48), font=font(24), anchor="mm", stroke_width=3, stroke_fill="white")
    d.text((img.width - 50, 50), "N ↑", fill=(20, 20, 30), font=font(44, True), anchor="rm", stroke_width=4, stroke_fill="white")
    img.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(p("docs", "karte", name), optimize=True)
    print(name, img.size, os.path.getsize(p("docs", "karte", name)) // 1024, "kB")


b = city["bounds"]
zeichne("uebersicht.png", (b[0], b[1], b[2], b[3]), 0.4, False)
zeichne("innenstadt.png", (-1100, -950, 1300, 850), 1.6, True)
