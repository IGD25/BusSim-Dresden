"""Tankstellen und Ladesäulen aus dem OSM-Ausschnitt (Etappe 36) nach godot/data/tankstellen.json.

Nur Ort und Art, keine Marken. Ladesäulen im Umkreis von 200 m werden zu einer zusammengefasst.
Aufruf: python tools/osm/fuel_build.py (wenige Sekunden, unabhängig vom Stadtbau)
Format: [[x, z, art], ...], art 0 = Tankstelle, 1 = Ladesäule, Koordinaten wie im Spiel.
"""
import json
import math
import os

import osmium

HERE = os.path.dirname(os.path.abspath(__file__))
LON0, LAT0 = 13.7403, 51.0508
KX = 111320 * math.cos(math.radians(51.045))
KZ = 110540


def areas():
    """Kartenfläche aus build_city.py übernehmen (nur die Zahlen, ohne das Skript auszuführen)."""
    import ast
    src = open(os.path.join(HERE, "build_city.py"), encoding="utf-8").read()
    for node in ast.parse(src).body:
        if isinstance(node, ast.Assign) and getattr(node.targets[0], "id", "") == "AREAS":
            return ast.literal_eval(node.value)
    raise SystemExit("AREAS nicht gefunden")


class Sammler(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.out = []

    def add(self, tags, lon, lat):
        a = tags.get("amenity")
        if a in ("fuel", "charging_station"):
            self.out.append(((lon - LON0) * KX, -(lat - LAT0) * KZ, 0 if a == "fuel" else 1))

    def node(self, n):
        self.add(n.tags, n.location.lon, n.location.lat)

    def way(self, w):
        if w.tags.get("amenity") in ("fuel", "charging_station"):
            pts = [(n.lon, n.lat) for n in w.nodes if n.location.valid()]
            if pts:
                self.add(w.tags, sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


h = Sammler()
h.apply_file(os.path.join(HERE, "data", "dresden_cut3.osm.pbf"), locations=True)
inside = lambda x, z: any(a[0] + 40 < x < a[2] - 40 and a[1] + 40 < z < a[3] - 40 for a in areas())
out = []
for x, z, art in sorted(h.out, key=lambda t: (t[2], t[0], t[1])):
    if not inside(x, z):
        continue
    if any(o[2] == art and math.hypot(o[0] - x, o[1] - z) < (200 if art else 60) for o in out):
        continue
    out.append([round(x, 1), round(z, 1), art])
p = os.path.join(HERE, "..", "..", "godot", "data", "tankstellen.json")
json.dump(out, open(p, "w"), separators=(",", ":"))
print("Tankstellen %d, Ladesäulen %d" % (sum(1 for o in out if o[2] == 0), sum(1 for o in out if o[2] == 1)))
