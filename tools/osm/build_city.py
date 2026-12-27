"""Baut die Stadtgeometrie für den Bus-Simulator Dresden aus dem OSM-Ausschnitt.

Ergebnis:
  data/city.json         Straßengraph, Haltestellen, Bäume, Laternen, Ampeln, Bänke, Chunk-Liste
  data/zebras.json       OSM-Knoten der Zebrastreifen im Straßengraphen
  data/chunks/c_X_Z.glb  Geometrie je Kachel (Fassaden, Dächer, Straßen, Gehwege, Wasser, ...)

Koordinaten: x = Ost, z = Süd (Godot: -z = Norden), Ursprung Altmarkt.
"""
import heapq, json, math, time, random, collections, sys, os
import numpy as np
import osmium
import mapbox_earcut as earcut
import shapely
from shapely.geometry import Polygon, MultiPolygon, LineString, MultiLineString, Point, box, GeometryCollection
from shapely.ops import unary_union, substring, nearest_points
from shapely.strtree import STRtree
from shapely.geometry.polygon import orient

sys.path.insert(0, os.path.dirname(__file__))
from glbw import write_glb
from architecture import canopy, facade_data, frontage, gable
from terrain import Terrain, Decks, drape, shift_y, HREF

TER = Terrain(flat=os.environ.get("FLACH") == "1")   # FLACH=1: alte, flache Stadt
GRID = TER.g

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
IN = os.environ.get("OSM_CUT", os.path.join(HERE, "data", "dresden_cut3.osm.pbf"))
OUTDIR = os.path.join(ROOT, "godot", "data")
LAT0 = 51.045
MX = 111320.0 * math.cos(math.radians(LAT0))
MZ = 110540.0
ALT_LON, ALT_LAT = 13.7403, 51.0508
# Kartenbereich (Meter um den Altmarkt) als Rechtecke (x0, z0, x1, z1):
# Löbtau bis Körnerplatz und Neustadt bis Mockritz, dazu im Osten Loschwitz, Bühlau, Gönnsdorf, Pappritz (Linie 61)
AREAS = [(-3000.0, -2800.0, 5600.0, 4400.0), (5600.0, -1500.0, 9300.0, 1500.0)]
XMIN = min(a[0] for a in AREAS)
ZMIN = min(a[1] for a in AREAS)
XMAX = max(a[2] for a in AREAS)
ZMAX = max(a[3] for a in AREAS)
HALF = max(-XMIN, XMAX, -ZMIN, ZMAX)   # nur noch für ältere Leser von city.json
CHUNK = 600.0
CLIP = unary_union([box(*a) for a in AREAS])
rnd = random.Random(20261210)

Y_BASE, Y_GREEN, Y_ROAD, Y_PARK, Y_PAVE, Y_WATER = 0.0, 0.01, 0.03, 0.04, 0.15, -0.75
Y_MARK = Y_ROAD + 0.03

TYPES = ["service", "residential", "living_street", "unclassified", "tertiary", "tertiary_link",
         "secondary", "secondary_link", "primary", "primary_link", "trunk", "trunk_link",
         "motorway", "motorway_link", "road"]
TIDX = {t: i for i, t in enumerate(TYPES)}
HALF_W = [2.2, 3.5, 3.0, 3.8, 4.5, 3.5, 5.5, 3.5, 6.5, 4.0, 7.5, 4.0, 9.0, 4.5, 3.5]
SIDEWALK = [0.0, 2.2, 1.5, 2.2, 3.0, 2.0, 3.2, 2.0, 3.5, 2.0, 3.0, 1.5, 0.0, 0.0, 2.0]


# Fahrbahnbelag aus dem OSM-Tag "surface": 0 Asphalt und alles Übrige, 1 Kopfsteinpflaster, 2 glattes Betonpflaster.
# Der Wert steht in UV2.y der Fahrbahn (ground.gdshader) und in city.json (Straße, Bits 1 und 2 der Flags).
BELAG = {"sett": 1, "cobblestone": 1, "cobblestone:flattened": 1, "unhewn_cobblestone": 1, "pebblestone": 1,
         "paving_stones": 2}
BREITE_WEIT = 400.0   # so viele Meter weit gilt eine gemessene Breite auch für Abschnitte derselben Straße ohne Angabe


def P(lon, lat):
    return ((lon - ALT_LON) * MX, -(lat - ALT_LAT) * MZ)


def num(s, default=None):
    if s is None:
        return default
    try:
        return float(str(s).split(";")[0].split()[0].replace(",", ".").replace("m", ""))
    except Exception:
        return default


COLOR_NAMES = {
    "white": (0.93, 0.92, 0.89), "grey": (0.62, 0.62, 0.62), "gray": (0.62, 0.62, 0.62),
    "lightgrey": (0.78, 0.78, 0.77), "lightgray": (0.78, 0.78, 0.77), "darkgrey": (0.35, 0.35, 0.36),
    "darkgray": (0.35, 0.35, 0.36), "silver": (0.75, 0.75, 0.76), "beige": (0.88, 0.82, 0.68),
    "yellow": (0.92, 0.82, 0.48), "lightyellow": (0.95, 0.9, 0.68), "orange": (0.88, 0.6, 0.35),
    "red": (0.62, 0.24, 0.18), "darkred": (0.45, 0.16, 0.13), "brown": (0.45, 0.32, 0.22),
    "tan": (0.82, 0.7, 0.52), "pink": (0.9, 0.7, 0.68), "salmon": (0.9, 0.62, 0.52),
    "green": (0.4, 0.55, 0.38), "darkgreen": (0.25, 0.38, 0.27), "lightgreen": (0.66, 0.78, 0.6),
    "blue": (0.4, 0.5, 0.65), "lightblue": (0.66, 0.76, 0.85), "black": (0.12, 0.12, 0.13),
    "sandstone": (0.72, 0.64, 0.5), "cream": (0.94, 0.9, 0.78), "ochre": (0.8, 0.66, 0.38),
    "maroon": (0.4, 0.16, 0.14), "olive": (0.5, 0.5, 0.3), "terracotta": (0.66, 0.36, 0.25),
}


def parse_col(s):
    if not s:
        return None
    s = s.strip().lower().replace(" ", "")
    if s.startswith("#") and len(s) in (4, 7):
        try:
            if len(s) == 4:
                return tuple(int(c * 2, 16) / 255.0 for c in s[1:])
            return tuple(int(s[i:i + 2], 16) / 255.0 for i in (1, 3, 5))
        except ValueError:
            return None
    return COLOR_NAMES.get(s)


PLASTER = [(0.93, 0.89, 0.80), (0.89, 0.83, 0.70), (0.86, 0.78, 0.62), (0.94, 0.92, 0.86),
           (0.80, 0.77, 0.72), (0.88, 0.74, 0.62), (0.92, 0.86, 0.66), (0.76, 0.72, 0.66),
           (0.84, 0.86, 0.84), (0.90, 0.80, 0.74)]
PLATTE = [(0.82, 0.81, 0.78), (0.76, 0.75, 0.72), (0.86, 0.84, 0.78), (0.80, 0.82, 0.83)]
MODERN = [(0.70, 0.72, 0.74), (0.82, 0.82, 0.80), (0.55, 0.57, 0.60), (0.88, 0.87, 0.84)]
SANDSTONE = [(0.62, 0.56, 0.46), (0.55, 0.50, 0.42), (0.70, 0.64, 0.52)]
INDUSTRIAL = [(0.62, 0.62, 0.60), (0.58, 0.55, 0.50), (0.70, 0.68, 0.64)]

# ---------------------------------------------------------------------------- OSM lesen

roads, footways, trams, rails, waterlines, tree_rows = [], [], [], [], [], []
tram_br, rail_br = [], []   # True je Gleis-Weg, der eine Brücke ist
trees, lamps, signals, benches, stops, crossings = [], [], [], [], [], {}
bld, areas = [], []
node_ways = collections.defaultdict(list)


def in_box(x, z, m=60.0):
    for a in AREAS:
        if a[0] - m <= x <= a[2] + m and a[1] - m <= z <= a[3] + m:
            return True
    return False


def inside(x, z):
    for a in AREAS:
        if a[0] <= x <= a[2] and a[1] <= z <= a[3]:
            return True
    return False


class H(osmium.SimpleHandler):
    def node(self, n):
        t = n.tags
        if not n.location.valid():
            return
        x, z = P(n.location.lon, n.location.lat)
        if not in_box(x, z):
            return
        if t.get("natural") == "tree":
            lt = 1 if t.get("leaf_type") == "needleleaved" else 0
            trees.append((x, z, num(t.get("height"), 0.0) or 0.0, lt))
        hw = t.get("highway")
        if hw == "street_lamp":
            lamps.append((x, z))
        elif hw == "traffic_signals":
            signals.append((n.id, x, z))
        elif hw == "crossing" or t.get("crossing"):
            c = t.get("crossing", "")
            ref = t.get("crossing_ref", "")
            if c in ("zebra", "marked", "uncontrolled") or ref == "zebra":
                crossings[n.id] = (x, z, "zebra")
            elif c == "traffic_signals":
                crossings[n.id] = (x, z, "signal")
        if t.get("amenity") == "bench":
            benches.append((x, z))
        if hw == "bus_stop" or (t.get("public_transport") == "platform" and t.get("bus") == "yes"):
            name = t.get("name", "")
            if name and inside(x, z):
                stops.append([name, round(x, 1), round(z, 1), 1 if t.get("shelter") == "yes" else 0])

    def way(self, w):
        t = w.tags
        hw = t.get("highway")
        rw = t.get("railway")
        ww = t.get("waterway")
        nat = t.get("natural")
        if not (hw or rw or ww or nat == "tree_row"):
            return
        pts, ids = [], []
        for nd in w.nodes:
            if not nd.location.valid():
                return
            pts.append(P(nd.location.lon, nd.location.lat))
            ids.append(nd.ref)
        if len(pts) < 2 or not any(in_box(x, z) for x, z in pts):
            return
        tunnel = t.get("tunnel") in ("yes", "building_passage", "culvert") or (num(t.get("layer"), 0) or 0) < 0
        if hw == "busway":
            hw = "unclassified"   # Busspuren/-schleifen (z. B. Wendeschleife Tharandter Straße) als normale Straße bauen
        elif hw == "construction" and t.get("construction") in TIDX:
            hw = t.get("construction")   # Baustelle (z. B. Nossener Brücke, Linie 61): als fertige Straße bauen
        if hw in TIDX and t.get("area") != "yes":
            ow_tag = t.get("oneway", "")
            if hw in ("motorway", "motorway_link") and ow_tag == "":
                ow_tag = "yes"
            if t.get("junction") == "roundabout" and ow_tag == "":
                ow_tag = "yes"
            ow = 1 if ow_tag in ("yes", "true", "1", "-1") else 0
            if ow_tag == "-1":
                pts, ids = pts[::-1], ids[::-1]
            lanes = int(num(t.get("lanes"), 0) or 0)
            roads.append({"t": TIDX[hw], "ow": ow, "pts": pts, "ids": ids, "lanes": lanes,
                          "bridge": t.get("bridge") not in (None, "no"), "tunnel": tunnel,
                          "name": t.get("name", ""), "tram": False,
                          "width": num(t.get("width")), "belag": BELAG.get(t.get("surface", "").split(";")[0].strip(), 0)})
            for k, nid in enumerate(ids):
                node_ways[nid].append((len(roads) - 1, k))
        elif hw in ("footway", "pedestrian", "path", "cycleway", "steps", "bridleway") and t.get("area") != "yes":
            if not tunnel:
                fw = {"pedestrian": 3.5, "footway": 1.1, "path": 0.9, "cycleway": 1.2, "steps": 1.3, "bridleway": 1.0}[hw]
                footways.append((pts, fw))
        elif rw == "tram" and not tunnel:
            trams.append((pts, ids))
            tram_br.append(t.get("bridge") not in (None, "no"))
        elif rw in ("rail", "light_rail") and not tunnel and t.get("service") not in ("yard", "siding", "spur"):
            rails.append(pts)
            rail_br.append(t.get("bridge") not in (None, "no"))
        elif ww in ("river", "canal", "stream") and not tunnel:
            waterlines.append((ww, pts))
        elif nat == "tree_row":
            tree_rows.append(pts)

    def area(self, a):
        t = a.tags
        kind = None
        if "building" in t or "building:part" in t:
            kind = "bld"
        elif t.get("natural") == "water" or t.get("waterway") == "riverbank" or t.get("landuse") in ("reservoir", "basin"):
            kind = "water"
        elif t.get("highway") in ("pedestrian", "footway") or t.get("place") == "square" or t.get("area:highway") in ("pedestrian", "footway"):
            kind = "plaza"
        elif t.get("amenity") == "parking" and t.get("parking") not in ("underground", "multi-storey"):
            kind = "parking"
        elif t.get("landuse") in ("forest",) or t.get("natural") in ("wood", "scrub"):
            kind = "forest"
        elif (t.get("leisure") in ("park", "garden", "pitch", "playground", "dog_park") or
              t.get("landuse") in ("grass", "meadow", "village_green", "recreation_ground", "allotments", "cemetery", "flowerbed", "orchard") or
              t.get("natural") in ("grassland", "heath")):
            kind = "green"
        elif t.get("landuse") == "railway":
            kind = "rail"
        if kind is None:
            return
        polys = []
        try:
            for outer in a.outer_rings():
                o = [P(n.lon, n.lat) for n in outer]
                if len(o) < 4:
                    continue
                inners = []
                for inner in a.inner_rings(outer):
                    ii = [P(n.lon, n.lat) for n in inner]
                    if len(ii) >= 4:
                        inners.append(ii)
                pg = Polygon(o, inners)
                if not pg.is_valid:
                    pg = pg.buffer(0)
                if pg.is_empty:
                    continue
                if not pg.intersects(CLIP):
                    continue
                polys.append(pg)
        except Exception:
            return
        if not polys:
            return
        if kind == "bld":
            for pg in polys:
                if isinstance(pg, MultiPolygon):
                    for q in pg.geoms:
                        bld.append((q, dict(t), a.id))
                else:
                    bld.append((pg, dict(t), a.id))
        else:
            for pg in polys:
                areas.append((kind, pg, t.get("leisure", "") + t.get("landuse", "")))


t0 = time.time()
H().apply_file(IN, locations=True, idx="flex_mem")
print("OSM gelesen: %.0f s  roads %d foot %d tram %d rail %d water %d trees %d lamps %d signals %d bld %d areas %d stops %d" % (
    time.time() - t0, len(roads), len(footways), len(trams), len(rails), len(waterlines), len(trees),
    len(lamps), len(signals), len(bld), len(areas), len(stops)))

# ---------------------------------------------------------------------------- Straßen

def breiten_uebertragen():
    """Gemessene Breiten (OSM "width") auf angrenzende Abschnitte derselben Straße ohne Angabe übertragen."""
    laenge = [LineString(r["pts"]).length for r in roads]
    quelle = {i: (0.0, r["width"]) for i, r in enumerate(roads) if r["width"] and 2.0 <= r["width"] <= 30.0}
    gemessen = set(quelle)
    heap = [(0.0, i) for i in quelle]
    heapq.heapify(heap)
    while heap:
        d, i = heapq.heappop(heap)
        if d > quelle[i][0]:
            continue
        a = roads[i]
        if not a["name"]:
            continue
        for nid in (a["ids"][0], a["ids"][-1]):
            for j, _ in node_ways[nid]:
                b = roads[j]
                if j in gemessen or b["name"] != a["name"] or b["t"] != a["t"] or b["ow"] != a["ow"] or b["lanes"] != a["lanes"]:
                    continue
                e = d + laenge[j]
                if e <= BREITE_WEIT and e < quelle.get(j, (1e9, 0))[0]:
                    quelle[j] = (e, quelle[i][1])
                    heapq.heappush(heap, (e, j))
    for i, (_, w) in quelle.items():
        roads[i]["w"] = w
    km = sum(laenge) / 1000.0
    print("Breite: gemessen %.0f km, übertragen %.0f km, geschätzt %.0f km" % (
        sum(laenge[i] for i in gemessen) / 1000.0, sum(laenge[i] for i in quelle if i not in gemessen) / 1000.0,
        km - sum(laenge[i] for i in quelle) / 1000.0))


breiten_uebertragen()
for r in roads:
    base = HALF_W[r["t"]]
    if r["lanes"] > 0:
        if r["ow"]:
            base = max(base * 0.7, r["lanes"] * 1.7 + 0.3)
        else:
            base = max(base * 0.8, r["lanes"] * 1.65 + 0.3)
    if r.get("w"):
        # Echte Breite. Untergrenze: ein Bus passt durch, und zwei Autos kommen aneinander vorbei
        unten = 1.5 if r["t"] == 0 else (1.75 if r["ow"] else 2.5)
        base = max(r["w"] * 0.5, unten, r["lanes"] * 1.3)
    r["hw"] = round(min(base, 12.0), 2)

# Straßenbahn auf der Straße: Straßen etwas breiter, wenn Gleise darin liegen
tram_tree_lines = [LineString(p) for p, _ in trams]
tram_tree = STRtree(tram_tree_lines) if tram_tree_lines else None

drive = [r for r in roads if not r["tunnel"]]
road_lines = []
for r in drive:
    ls = LineString(r["pts"])
    r["ls"] = ls
    road_lines.append(ls)

# Kreuzungen: Knoten, an denen mehrere Straßen (ohne Gehwege) zusammenkommen
junction_pts = []
node_info = {}
for nid, lst in node_ways.items():
    rs = [roads[i] for i, _ in lst if not roads[i]["tunnel"]]
    if not rs:
        continue
    i0, k0 = lst[0]
    x, z = roads[i0]["pts"][k0]
    node_info[nid] = (x, z, lst)
    ends = sum(1 for i, k in lst if k == 0 or k == len(roads[i]["pts"]) - 1)
    is_j = len(lst) >= 3 or (len(lst) == 2 and ends < 2)
    if len(lst) == 2 and ends == 2:
        a, b = roads[lst[0][0]], roads[lst[1][0]]
        is_j = a["t"] != b["t"] or a["name"] != b["name"]
    if is_j:
        r_max = max(rr["hw"] for rr in rs)
        junction_pts.append(Point(x, z).buffer(r_max + 2.5, quad_segs=4))

junction_union = unary_union(junction_pts) if junction_pts else Polygon()
print("Kreuzungen:", len(junction_pts))


def road_poly(r, extra=0.0, cap="round"):
    return r["ls"].buffer(r["hw"] + extra, quad_segs=3, cap_style=cap, join_style="round")


ground_roads = [r for r in drive if not r["bridge"]]
bridge_roads = [r for r in drive if r["bridge"]]
t1 = time.time()
roads_poly_all = unary_union([road_poly(r) for r in drive]).intersection(CLIP.buffer(20))
# Brücken liegen über dem Gelände: unter ihnen gibt es Wiese, Wasser oder die untere Straße
roads_poly = unary_union([road_poly(r) for r in ground_roads]).intersection(CLIP.buffer(20))
_road_br = unary_union([road_poly(r, 1.4) for r in bridge_roads]) if bridge_roads else Polygon()
_own_br = [LineString(p) for (p, _), b in zip(trams, tram_br) if b] + [LineString(p) for p, b in zip(rails, rail_br) if b]
_under = unary_union([roads_poly.buffer(-0.5)] + [LineString(p).buffer(2.5) for p, b in zip(rails, rail_br) if not b]
                     + [LineString(p).buffer(1.5) for (p, _), b in zip(trams, tram_br) if not b])
DECKS = Decks(TER, [(r["ls"], r["hw"] + 1.4, "road") for r in bridge_roads]
              + [(ls, 3.0, "rail") for ls in _own_br if not _road_br.contains(ls.interpolate(0.5, normalized=True))],
              under=_under)
print("Brückenketten:", len(DECKS.chains))
side_poly = unary_union([road_poly(r, SIDEWALK[r["t"]]) for r in ground_roads if SIDEWALK[r["t"]] > 0])
foot_poly = unary_union([LineString(p).buffer(fw, quad_segs=2) for p, fw in footways])
print("Straßenflächen: %.0f s" % (time.time() - t1))

# ---------------------------------------------------------------------------- Flächen

area_by = collections.defaultdict(list)
for kind, pg, sub in areas:
    area_by[kind].append(pg)

water_line_polys = []
for ww, pts in waterlines:
    width = {"river": 7.0, "canal": 4.0, "stream": 1.4}[ww]
    water_line_polys.append(LineString(pts).buffer(width, quad_segs=2))
water_poly = unary_union(area_by["water"] + water_line_polys).intersection(CLIP.buffer(20))
plaza_poly = unary_union(area_by["plaza"])
parking_poly = unary_union(area_by["parking"])
green_poly = unary_union(area_by["green"])
park_poly = unary_union([pg for kind, pg, sub in areas if kind == "green" and any(w in sub for w in ("park", "garden", "cemetery"))])
forest_poly = unary_union(area_by["forest"])
railbed_poly = unary_union([LineString(p).buffer(2.4, quad_segs=2) for p in rails] + area_by["rail"]) if rails else Polygon()

# Reihenfolge: Wasser > Straße > Gehweg/Plätze > Parkplatz > Gleisbett > Grün/Wald > Boden
roads_on_land = roads_poly.difference(water_poly)
pave_poly = unary_union([side_poly, plaza_poly, foot_poly]).difference(roads_poly).difference(water_poly)
parking_poly = parking_poly.difference(roads_poly).difference(pave_poly).difference(water_poly)
railbed_poly = railbed_poly.difference(roads_poly).difference(pave_poly).difference(water_poly).difference(parking_poly)
used = unary_union([water_poly, roads_poly, pave_poly, parking_poly, railbed_poly])
forest_poly = forest_poly.difference(used)
green_poly = green_poly.difference(used).difference(forest_poly)
print("Flächen fertig: %.0f s" % (time.time() - t0))

# ---------------------------------------------------------------------------- Mesh-Helfer


class Layer:
    def __init__(self):
        self.pos, self.nrm, self.uv, self.uv2, self.col, self.idx = [], [], [], [], [], []
        self.n = 0

    def tri(self, p0, p1, p2, nrm, uvs=None, uv2=(0.0, 0.0), col=(1, 1, 1, 1)):
        ax, ay, az = p0
        bx, by, bz = p1
        cx, cy, cz = p2
        ux, uy, uz = bx - ax, by - ay, bz - az
        vx, vy, vz = cx - ax, cy - ay, cz - az
        crx, cry, crz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        if crx * nrm[0] + cry * nrm[1] + crz * nrm[2] < 0.0:
            p1, p2 = p2, p1
            if uvs:
                uvs = [uvs[0], uvs[2], uvs[1]]
        self.pos.extend((tuple(p0), tuple(p1), tuple(p2)))
        self.nrm.extend((nrm, nrm, nrm))
        if uvs:
            self.uv.extend(uvs)
        else:
            self.uv.extend(((p0[0], p0[2]), (p1[0], p1[2]), (p2[0], p2[2])))
        self.uv2.extend((uv2, uv2, uv2))
        self.col.extend((col, col, col))
        self.idx.extend((self.n, self.n + 1, self.n + 2))
        self.n += 3

    def quad(self, a, b, c, d, nrm, uvs, uv2=(0.0, 0.0), col=(1, 1, 1, 1)):
        # a-b-c-d im Kreis; 4 Ecken, 2 Dreiecke, Vorderseite zur Normalen (glTF: gegen den Uhrzeigersinn)
        ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
        vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        cr = (uy * vz - uz * vy) * nrm[0] + (uz * vx - ux * vz) * nrm[1] + (ux * vy - uy * vx) * nrm[2]
        n = self.n
        self.pos.extend((tuple(a), tuple(b), tuple(c), tuple(d)))
        self.nrm.extend((nrm, nrm, nrm, nrm))
        self.uv.extend(uvs)
        self.uv2.extend((uv2, uv2, uv2, uv2))
        self.col.extend((col, col, col, col))
        if cr >= 0.0:
            self.idx.extend((n, n + 1, n + 2, n, n + 2, n + 3))
        else:
            self.idx.extend((n, n + 2, n + 1, n, n + 3, n + 2))
        self.n += 4

    def add_arrays(self, pos, nrm, uv, uv2, col, idx):
        base = self.n
        self.pos.extend(pos.tolist())
        self.nrm.extend(nrm.tolist())
        self.uv.extend(uv.tolist())
        self.uv2.extend(uv2.tolist())
        self.col.extend(col.tolist())
        self.idx.extend((idx + base).tolist())
        self.n += len(pos)

    def add_strip(self, coords, y0, y1, outward_left, uv_mode="height", uv2=(0.0, 0.0), col=(1, 1, 1, 1)):
        """Senkrechte Wandstreifen entlang einer Linie (vektorisiert)."""
        c = np.asarray(coords, dtype=np.float64)[:, :2]
        if len(c) < 2:
            return
        p0, p1 = c[:-1], c[1:]
        d = p1 - p0
        ln = np.hypot(d[:, 0], d[:, 1])
        ok = ln > 0.05
        p0, p1, d, ln = p0[ok], p1[ok], d[ok], ln[ok]
        m = len(p0)
        if m == 0:
            return
        if outward_left:
            nx, nz = -d[:, 1] / ln, d[:, 0] / ln
        else:
            nx, nz = d[:, 1] / ln, -d[:, 0] / ln
        pos = np.zeros((m, 4, 3))
        pos[:, 0] = np.stack([p0[:, 0], np.full(m, y0), p0[:, 1]], 1)
        pos[:, 1] = np.stack([p1[:, 0], np.full(m, y0), p1[:, 1]], 1)
        pos[:, 2] = np.stack([p1[:, 0], np.full(m, y1), p1[:, 1]], 1)
        pos[:, 3] = np.stack([p0[:, 0], np.full(m, y1), p0[:, 1]], 1)
        nrm = np.repeat(np.stack([nx, np.zeros(m), nz], 1)[:, None, :], 4, axis=1)
        uv = np.zeros((m, 4, 2))
        if uv_mode == "height":
            uv[:, 1, 0] = ln
            uv[:, 2, 0] = ln
        else:
            uv[:, 0, 0] = p0[:, 0] + p0[:, 1]
            uv[:, 3, 0] = uv[:, 0, 0]
            uv[:, 1, 0] = p1[:, 0] + p1[:, 1]
            uv[:, 2, 0] = uv[:, 1, 0]
        uv[:, 0, 1] = y0
        uv[:, 1, 1] = y0
        uv[:, 2, 1] = y1
        uv[:, 3, 1] = y1
        # Wicklung: (b-a) x (c-a) muss zur Normalen zeigen
        cr = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
        good = np.einsum("ij,ij->i", cr, nrm[:, 0]) >= 0.0
        base = (np.arange(m) * 4)[:, None]
        idx_g = np.array([0, 1, 2, 0, 2, 3])[None, :] + base
        idx_b = np.array([0, 2, 1, 0, 3, 2])[None, :] + base
        idx = np.where(good[:, None], idx_g, idx_b)
        self.add_arrays(pos.reshape(-1, 3), nrm.reshape(-1, 3), uv.reshape(-1, 2),
                        np.tile(np.array(uv2, dtype=np.float64), (m * 4, 1)),
                        np.tile(np.array(col, dtype=np.float64), (m * 4, 1)), idx.reshape(-1))

    def add_ribbon(self, coords, w, y, uv2=(0.0, 0.0), col=(1, 1, 1, 1)):
        """Flaches Band der Breite w entlang einer Linie (vektorisiert, Normale nach oben)."""
        c = np.asarray(coords, dtype=np.float64)[:, :2]
        if len(c) < 2:
            return
        p0, p1 = c[:-1], c[1:]
        d = p1 - p0
        ln = np.hypot(d[:, 0], d[:, 1])
        ok = ln > 0.02
        p0, p1, d, ln = p0[ok], p1[ok], d[ok], ln[ok]
        m = len(p0)
        if m == 0:
            return
        nx, nz = -d[:, 1] / ln * w * 0.5, d[:, 0] / ln * w * 0.5
        pos = np.zeros((m, 4, 3))
        pos[:, 0] = np.stack([p0[:, 0] + nx, np.full(m, y), p0[:, 1] + nz], 1)
        pos[:, 1] = np.stack([p1[:, 0] + nx, np.full(m, y), p1[:, 1] + nz], 1)
        pos[:, 2] = np.stack([p1[:, 0] - nx, np.full(m, y), p1[:, 1] - nz], 1)
        pos[:, 3] = np.stack([p0[:, 0] - nx, np.full(m, y), p0[:, 1] - nz], 1)
        nrm = np.tile(np.array([0.0, 1.0, 0.0]), (m * 4, 1))
        uv = pos.reshape(-1, 3)[:, [0, 2]]
        cr = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
        good = cr[:, 1] >= 0.0
        base = (np.arange(m) * 4)[:, None]
        idx = np.where(good[:, None], np.array([0, 1, 2, 0, 2, 3])[None, :] + base,
                       np.array([0, 2, 1, 0, 3, 2])[None, :] + base)
        self.add_arrays(pos.reshape(-1, 3), nrm, uv, np.tile(np.array(uv2, dtype=np.float64), (m * 4, 1)),
                        np.tile(np.array(col, dtype=np.float64), (m * 4, 1)), idx.reshape(-1))

    def add_flat(self, vxz, tris, y, uv2=(0.0, 0.0), col=(1, 1, 1, 1), up=True):
        # vxz: (N,2), tris: Indizes (earcut). Schnell über numpy.
        if len(tris) == 0:
            return
        v = np.asarray(vxz, dtype=np.float64)
        t = np.asarray(tris, dtype=np.int64).reshape(-1, 3)
        p = np.stack([v[:, 0], np.full(len(v), y), v[:, 1]], axis=1)
        a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
        cr = np.cross(b - a, c - a)
        flip = cr[:, 1] < 0 if up else cr[:, 1] > 0
        t2 = t.copy()
        t2[flip, 1], t2[flip, 2] = t[flip, 2], t[flip, 1]
        base = self.n
        self.pos.extend(p.tolist())
        nv = [0.0, 1.0 if up else -1.0, 0.0]
        self.nrm.extend([nv] * len(p))
        self.uv.extend(v.tolist())
        self.uv2.extend([uv2] * len(p))
        self.col.extend([col] * len(p))
        self.idx.extend((t2 + base).reshape(-1).tolist())
        self.n += len(p)

    def mesh(self, name, with_uv2=True, with_col=True):
        if self.n == 0:
            return None
        return {"name": name, "pos": np.array(self.pos, np.float32), "nrm": np.array(self.nrm, np.float32),
                "uv": np.array(self.uv, np.float32),
                "uv2": np.array(self.uv2, np.float32) if with_uv2 else None,
                "col": np.array(self.col, np.float32) if with_col else None,
                "idx": np.array(self.idx, np.uint32)}


def polys_of(g):
    if g is None or g.is_empty:
        return []
    if isinstance(g, Polygon):
        return [g]
    if isinstance(g, (MultiPolygon, GeometryCollection)):
        out = []
        for q in g.geoms:
            out.extend(polys_of(q))
        return out
    return []


def lines_of(g):
    if g is None or g.is_empty:
        return []
    if isinstance(g, LineString):
        return [g]
    if hasattr(g, "geoms"):
        out = []
        for q in g.geoms:
            out.extend(lines_of(q))
        return out
    return []


def triangulate(pg):
    pg = orient(pg, 1.0)
    rings = [np.asarray(pg.exterior.coords[:-1], dtype=np.float64)]
    for it in pg.interiors:
        c = np.asarray(it.coords[:-1], dtype=np.float64)
        if len(c) >= 3:
            rings.append(c)
    verts = np.concatenate(rings, axis=0)
    ends = np.cumsum([len(r) for r in rings]).astype(np.uint32)
    try:
        tris = earcut.triangulate_float64(verts, ends)
    except Exception:
        return verts, []
    return verts, tris


def _cell_pieces(pg):
    """Zerlegt ein Polygon an den Linien des Höhenrasters (GRID) in Stücke je Rasterzelle.
    Jede Zelle wird danach für sich trianguliert: wenige Dreiecke, alle Ecken auf Rasterlinien."""
    x0, z0, x1, z1 = pg.bounds
    i0, i1 = math.floor(x0 / GRID), math.ceil(x1 / GRID)
    j0, j1 = math.floor(z0 / GRID), math.ceil(z1 / GRID)
    if (i1 - i0) <= 1 and (j1 - j0) <= 1:
        return [pg]
    ii, jj = np.meshgrid(np.arange(i0, i1), np.arange(j0, j1))
    ii = ii.ravel()
    jj = jj.ravel()
    boxes = shapely.box(ii * GRID, jj * GRID, (ii + 1) * GRID, (jj + 1) * GRID)
    shapely.prepare(pg)
    hit = shapely.intersects(pg, boxes)
    boxes = boxes[hit]
    if len(boxes) == 0:
        return []
    full = shapely.contains_properly(pg, boxes)
    out = list(boxes[full])
    rest = boxes[~full]
    if len(rest):
        try:
            pieces = shapely.intersection(pg, rest)
        except Exception:
            pieces = shapely.intersection(pg.buffer(0), rest)
        for pc in pieces:
            out.extend(polys_of(pc))
    return out


def add_area(layer, geom, y, uv2=(0.0, 0.0), col=(1, 1, 1, 1), klein=0.5):
    for pg in polys_of(geom):
        if pg.area < klein:
            continue
        for pc in _cell_pieces(pg):
            if pc.area < 0.01:
                continue
            v, t = triangulate(pc)
            layer.add_flat(v, t, y, uv2, col)


def belag_teile(fahrbahn, cb):
    """Fahrbahn einer Kachel nach Belag teilen: {0: Asphalt, 1: Kopfstein, 2: Betonpflaster}. An Kreuzungen gewinnt die
    größere Straße, bei gleichem Rang der Asphalt. Erst gerade abgeschnittene Enden, dann die runden Kreuzungsecken."""
    if fahrbahn is None or fahrbahn.is_empty:
        return {}
    idx = [i for i in BELAG_TREE.query(cb) if BELAG_POLY[i].intersects(cb)]
    if not any(ground_roads[i]["belag"] for i in idx):
        return {0: fahrbahn}
    gruppen = collections.defaultdict(list)
    for i in idx:
        gruppen[-ground_roads[i]["t"], {0: 0, 2: 1, 1: 2}[ground_roads[i]["belag"]]].append(i)
    teile = {0: [], 1: [], 2: []}
    rest = fahrbahn
    for ende in ("flat", "round"):
        for key in sorted(gruppen):
            b = ground_roads[gruppen[key][0]]["belag"]
            g = unary_union([road_poly(ground_roads[i], cap=ende) for i in gruppen[key]])
            teile[b].append(rest.intersection(g))
            rest = rest.difference(g)
            if rest.is_empty:
                break
        if rest.is_empty:
            break
    teile[0].append(rest)
    return {b: unary_union([p for g in l for p in polys_of(g)]) for b, l in teile.items() if l}


def ring_walls(layer, ring_coords, y0, y1, outward_left, uv2=(0.0, 0.0), col=(1, 1, 1, 1), uv_mode="height"):
    """Senkrechte Flächen entlang eines Rings. outward_left: Normale zeigt nach links der Laufrichtung."""
    layer.add_strip(list(ring_coords), y0, y1, outward_left, uv_mode, uv2, col)


def line_quads(layer, line, w, y, uv2=(0.0, 0.0), col=(1, 1, 1, 1), dash=None):
    """Linie als Band mit Breite w. dash=(strich, lücke) für gestrichelte Linien."""
    if line.length < 0.05:
        return
    if dash:
        L = line.length
        s = rnd.random() * (dash[0] + dash[1])
        while s < L:
            e = min(s + dash[0], L)
            if e - s > 0.3:
                line_quads(layer, substring(line, s, e), w, y, uv2, col)
            s += dash[0] + dash[1]
        return
    layer.add_ribbon(list(line.coords), w, y, uv2, col)


# ---------------------------------------------------------------------------- Gebäude

t2 = time.time()
parts = [(pg, tg) for pg, tg, _ in bld if "building:part" in tg and "building" not in tg]
outlines = [(pg, tg) for pg, tg, _ in bld if "building" in tg]
part_tree = STRtree([pg for pg, _ in parts]) if parts else None
buildings = []
for pg, tg in outlines:
    skip = False
    if part_tree is not None and tg.get("building") != "roof":
        cov = 0.0
        for j in part_tree.query(pg):
            cov += pg.intersection(parts[j][0]).area
        if cov > 0.35 * pg.area:
            skip = True
    if not skip:
        buildings.append((pg, tg, False))
outline_tree = STRtree([pg for pg, _ in outlines]) if outlines else None
for pg, tg in parts:
    tg = dict(tg)
    if outline_tree is not None:
        c = pg.representative_point()
        for j in outline_tree.query(c):
            opg, otg = outlines[j]
            if opg.contains(c):
                for key in ("name", "amenity", "building:colour", "roof:colour"):
                    if key in otg and key not in tg:
                        tg[key] = otg[key]
                ob = otg.get("building", "yes")
                if ob != "yes":
                    tg["_outline_type"] = ob
                break
    buildings.append((pg, tg, True))
print("Gebäude: %d (Teile %d)  %.0f s" % (len(buildings), len(parts), time.time() - t2))

CHURCH = ("church", "cathedral", "chapel", "basilica", "synagogue", "mosque", "temple")
LANDMARK_WORDS = ("Kirche", "Oper", "Schloss", "Zwinger", "Kathedrale", "Hofkirche", "Frauenkirche",
                  "Albertinum", "Ständehaus", "Rathaus", "Kunstakademie", "Taschenberg", "Semper", "Kreuzkirche")
PITCHED = {"gabled", "hipped", "mansard", "gambrel", "quadruple_saltbox", "pyramidal", "half-hipped",
           "saltbox", "side_hipped", "crosspitched"}
DOME = {"dome", "onion", "round"}


def miter_inset(ring, d):
    """Ring (Liste (x,z), Innenseite links) um d nach innen versetzen. None wenn ungültig."""
    n = len(ring)
    out = []
    for i in range(n):
        p0, p1, p2 = ring[i - 1], ring[i], ring[(i + 1) % n]
        e1 = (p1[0] - p0[0], p1[1] - p0[1])
        e2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1, l2 = math.hypot(*e1), math.hypot(*e2)
        if l1 < 1e-6 or l2 < 1e-6:
            return None
        n1 = (-e1[1] / l1, e1[0] / l1)
        n2 = (-e2[1] / l2, e2[0] / l2)
        dot = n1[0] * n2[0] + n1[1] * n2[1]
        if dot < -0.85:
            return None
        m = ((n1[0] + n2[0]) / (1 + dot), (n1[1] + n2[1]) / (1 + dot))
        ml = math.hypot(*m)
        if ml > 2.6:
            m = (m[0] / ml * 2.6, m[1] / ml * 2.6)
        out.append((p1[0] + m[0] * d, p1[1] + m[1] * d))
    for i in range(n):
        a0, a1 = ring[i], ring[(i + 1) % n]
        b0, b1 = out[i], out[(i + 1) % n]
        if (a1[0] - a0[0]) * (b1[0] - b0[0]) + (a1[1] - a0[1]) * (b1[1] - b0[1]) <= 0.0:
            return None
    return out


def simplify_ring(coords):
    pts = []
    for c in coords:
        if not pts or math.hypot(c[0] - pts[-1][0], c[1] - pts[-1][1]) > 0.35:
            pts.append((c[0], c[1]))
    if len(pts) > 1 and math.hypot(pts[0][0] - pts[-1][0], pts[0][1] - pts[-1][1]) < 0.35:
        pts.pop()
    return pts


bld_layers = collections.defaultdict(lambda: {"walls": Layer(), "roofs": Layer(), "col": Layer()})
landmark_names = []
bld_marks = []   # (Kachel, Start Wände, Start Dächer, Start Kollision, Fußhöhe, Sockel bis in den Boden)


def chunk_key(x, z):
    return (math.floor(x / CHUNK), math.floor(z / CHUNK))


street_index = STRtree([r["ls"] for r in ground_roads])
details = collections.Counter()
for pg, tg, is_part in buildings:
    try:
        pg = orient(pg.simplify(0.15), 1.0)
    except Exception:
        continue
    if pg.is_empty or not isinstance(pg, Polygon) or pg.area < 6.0:
        continue
    cx, cz = pg.centroid.x, pg.centroid.y
    if not (inside(cx, cz)):
        continue
    btype = tg.get("building") or tg.get("building:part") or "yes"
    name = tg.get("name", "")
    amenity = tg.get("amenity", "")
    rs = tg.get("roof:shape", "")
    height = num(tg.get("height"))
    min_h = num(tg.get("min_height"))
    levels = num(tg.get("building:levels"))
    min_lv = num(tg.get("building:min_level"))
    roof_lv = num(tg.get("roof:levels"))
    roof_h = num(tg.get("roof:height"))
    base = min_h if min_h is not None else ((min_lv or 0.0) * 3.2)
    otype = tg.get("_outline_type", "")
    landmark = btype in CHURCH or otype in CHURCH or amenity == "place_of_worship" or any(w in name for w in LANDMARK_WORDS)
    mrr = pg.minimum_rotated_rectangle
    try:
        xs, zs = mrr.exterior.coords.xy
        e1 = math.hypot(xs[1] - xs[0], zs[1] - zs[0])
        e2 = math.hypot(xs[2] - xs[1], zs[2] - zs[1])
        minw = max(1.0, min(e1, e2))
    except Exception:
        minw = math.sqrt(pg.area)
    if not rs:
        if btype in ("house", "detached", "semidetached_house", "terrace", "farm", "bungalow", "allotment_house",
                     "church", "chapel") and pg.area < 2500:
            rs = "hipped" if rnd.random() < 0.5 else "gabled"
        elif btype in ("apartments", "residential", "yes") and pg.area < 2500 and (height is None or height < 24) \
                and (levels is None or levels <= 5) and rnd.random() < 0.55:
            rs = "mansard" if rnd.random() < 0.4 else "hipped"
        else:
            rs = "flat"
    pitched = rs in PITCHED
    dome = rs in DOME
    if btype == "roof":
        pitched = False
        dome = False
    # Dachhöhe
    if pitched:
        if rs == "mansard":
            d_in = min(2.2, 0.38 * minw)
            rise = d_in * 1.6
        elif rs == "pyramidal":
            d_in = 0.47 * minw
            rise = d_in * 0.9
        else:
            d_in = min(6.0, 0.42 * minw)
            rise = d_in * 0.85
        if roof_h:
            rise = roof_h
        elif roof_lv:
            rise = max(rise, roof_lv * 2.8)
        rise = min(rise, 14.0)
    elif dome:
        rise = roof_h or min(25.0, math.sqrt(pg.area / math.pi))
        d_in = 0.0
    else:
        rise = 0.0
        d_in = 0.0
    if height is not None:
        wall = max(base + 2.4, height - rise)
    elif levels is not None:
        wall = base + max(1.0, levels - (min_lv or 0.0)) * 3.2 if min_lv else levels * 3.2
        wall = max(wall, base + 2.4)
    else:
        wall = {"house": 6.5, "detached": 6.5, "semidetached_house": 6.5, "garage": 2.8, "garages": 2.8,
                "shed": 2.6, "allotment_house": 2.8, "roof": 4.0, "hut": 2.6, "carport": 2.6,
                "apartments": 15.0, "industrial": 9.0, "warehouse": 9.0}.get(btype, 11.0)
        wall = max(wall, base + 2.4)
    if btype == "roof":
        base = max(base, wall - 0.5)
    # Stil der Fassade
    if landmark:
        style = 4
        wc = rnd.choice(SANDSTONE)
    elif btype in ("industrial", "warehouse", "garage", "garages", "shed", "roof", "service", "carport",
                   "allotment_house", "hut", "transformer_tower", "storage_tank", "parking"):
        style = 2
        wc = rnd.choice(INDUSTRIAL)
    elif btype in ("office", "commercial", "retail", "hotel", "university", "hospital", "train_station") or wall > 30:
        style = 1
        wc = rnd.choice(MODERN)
    elif pitched or btype in ("house", "detached", "semidetached_house", "terrace"):
        style = 3
        wc = rnd.choice(PLASTER)
    else:
        style = 0
        wc = rnd.choice(PLATTE + PLASTER[:4])
    pc = parse_col(tg.get("building:colour"))
    if pc:
        wc = pc
    jitter = 0.93 + rnd.random() * 0.1
    wc = tuple(min(1.0, c * jitter) for c in wc)
    seed = rnd.random()
    rc = parse_col(tg.get("roof:colour"))
    if rc is None:
        if dome:
            rc = (0.36, 0.52, 0.46) if landmark else (0.3, 0.3, 0.32)
        elif pitched:
            if style == 3 and btype in ("house", "detached", "semidetached_house") and rnd.random() < 0.6:
                rc = rnd.choice([(0.5, 0.27, 0.2), (0.44, 0.24, 0.19), (0.55, 0.32, 0.24)])
            elif landmark and rnd.random() < 0.5:
                rc = (0.36, 0.52, 0.46)
            else:
                rc = rnd.choice([(0.26, 0.27, 0.29), (0.3, 0.3, 0.32), (0.34, 0.33, 0.33), (0.46, 0.27, 0.21)])
        else:
            rc = rnd.choice([(0.42, 0.41, 0.39), (0.36, 0.36, 0.36), (0.48, 0.46, 0.43)])
    key = chunk_key(cx, cz)
    L = bld_layers[key]
    ex = np.asarray(pg.exterior.coords)
    bld_marks.append((key, len(L["walls"].pos), len(L["roofs"].pos), len(L["col"].pos),
                      float(TER.at(ex[:, 0], ex[:, 1]).min()), base < 0.01))
    col = (wc[0], wc[1], wc[2], 1.0)
    parapet = 0.6 if (not pitched and not dome and wall > 7.0 and style in (0, 1, 3)) else 0.0
    rings = [simplify_ring(pg.exterior.coords)] + [simplify_ring(it.coords) for it in pg.interiors]
    rings = [r for r in rings if len(r) >= 3]
    if not rings:
        continue
    entrance = None
    retail = False
    if base < 0.01 and style in (0, 1, 3) and wall >= 3.1 and pg.area >= 32 and ground_roads:
        street = ground_roads[street_index.nearest(pg)]
        point = nearest_points(pg.centroid, street["ls"])[1]
        entrance = frontage(rings[0], (point.x, point.y))
        if entrance is not None:
            a, b = rings[0][entrance], rings[0][(entrance+1) % len(rings[0])]
            length = math.dist(a, b)
            shop = (tg.get("shop") not in (None, "no", "vacant") or btype in ("retail", "commercial")
                    or amenity in ("cafe", "restaurant", "bar", "pharmacy", "fast_food"))
            # Ergänzende Läden nur auf breiten innerstädtischen Straßenfronten.
            retail = length >= 6.5 and wall >= 3.5 and (shop or (
                style in (0, 1, 3) and pg.area > 150 and abs(cx) < 1450 and abs(cz) < 1500
                and street["t"] >= 2 and seed > 0.44 and wall >= 9))
            details["Eingänge"] += 1
            if retail:
                details["Läden"] += 1
            # Keine Markise in die Fahrbahn oder unter eine niedrige Brüstung setzen.
            if wall >= 4 and (retail or (not is_part and style != 3 and length >= 7.2)):
                edge = LineString([a, b])
                if edge.distance(street["ls"]) > street["hw"] + 1.35:
                    canopy(L["walls"], a, b, style, retail, seed)
                    details["Markisen" if retail else "Vordächer"] += 1
    for ri, ring in enumerate(rings):
        n = len(ring)
        for i in range(n):
            x0, z0 = ring[i]
            x1, z1 = ring[(i + 1) % n]
            dx, dz = x1 - x0, z1 - z0
            ln = math.hypot(dx, dz)
            if ln < 0.05:
                continue
            # Innenseite links -> Außennormale rechts
            nrm = (dz / ln, 0.0, -dx / ln)
            top = wall + parapet
            front = ri == 0 and i == entrance
            uv2, height_code = facade_data(style, seed, ln, wall, front, front and retail)
            # Der Sockel wird unten ins Gelände verlängert. UV und Wand müssen dabei gleich lang bleiben.
            bottom = -1.5 if base <= 0.001 else base
            L["walls"].quad((x0, base, z0), (x1, base, z1), (x1, top, z1), (x0, top, z0), nrm,
                            [(0.0, bottom), (ln, bottom), (ln, top), (0.0, top)], uv2, (*wc, height_code))
            if base < 1.0 and btype != "roof":
                ch = min(top, 6.0)
                L["col"].quad((x0, 0.0, z0), (x1, 0.0, z1), (x1, ch, z1), (x0, ch, z0), nrm,
                              [(0, 0), (1, 0), (1, 1), (0, 1)])
    # Balkone an Wohnblöcken (Stil 0): an jeder zweiten Fensterachse, ab dem 1. Obergeschoss
    if style == 0 and not is_part and 8.0 < wall < 45.0 and seed < 0.65 and btype in ("apartments", "residential", "yes"):
        fh = 2.85
        sp = 2.9
        acc = rnd.choice([(0.82, 0.82, 0.8, 1.0), (0.75, 0.45, 0.32, 1.0), (0.85, 0.78, 0.45, 1.0),
                          (0.55, 0.68, 0.55, 1.0), (0.6, 0.65, 0.75, 1.0)])
        ring = rings[0]
        n = len(ring)
        par = int(seed * 1000) % 2
        for i in range(n):
            x0, z0 = ring[i]
            x1, z1 = ring[(i + 1) % n]
            dx, dz = x1 - x0, z1 - z0
            ln = math.hypot(dx, dz)
            if ln < 9.0:
                continue
            ux, uz = dx / ln, dz / ln
            ox, oz = uz, -ux          # nach außen
            cols = int((ln - 0.6) // sp)
            margin = (ln - cols * sp) * 0.5
            for j in range(cols):
                if (j + par) % 2:
                    continue
                cu = margin + (j + 0.5) * sp
                cx0, cz0 = x0 + ux * cu, z0 + uz * cu
                hw2 = min(1.2, sp * 0.45)
                y = fh
                while y < wall - 2.0:
                    a = (cx0 - ux * hw2, cz0 - uz * hw2)
                    b = (cx0 + ux * hw2, cz0 + uz * hw2)
                    a2 = (a[0] + ox * 1.15, a[1] + oz * 1.15)
                    b2 = (b[0] + ox * 1.15, b[1] + oz * 1.15)
                    uv2b = (seed, 5 + 0.0024)
                    W = L["walls"]
                    # Platte (oben, unten, Vorderkante)
                    W.quad((a[0], y, a[1]), (b[0], y, b[1]), (b2[0], y, b2[1]), (a2[0], y, a2[1]), (0.0, 1.0, 0.0),
                           [(0, y), (2.4, y), (2.4, y), (0, y)], uv2b, col)
                    W.quad((a[0], y - 0.18, a[1]), (a2[0], y - 0.18, a2[1]), (b2[0], y - 0.18, b2[1]), (b[0], y - 0.18, b[1]), (0.0, -1.0, 0.0),
                           [(0, y), (0, y), (2.4, y), (2.4, y)], uv2b, col)
                    # Brüstung vorn und an den Seiten
                    W.quad((a2[0], y - 0.18, a2[1]), (b2[0], y - 0.18, b2[1]), (b2[0], y + 1.0, b2[1]), (a2[0], y + 1.0, a2[1]), (ox, 0.0, oz),
                           [(0, y), (2.4, y), (2.4, y + 1), (0, y + 1)], uv2b, acc)
                    W.quad((a[0], y - 0.18, a[1]), (a2[0], y - 0.18, a2[1]), (a2[0], y + 1.0, a2[1]), (a[0], y + 1.0, a[1]), (-ux, 0.0, -uz),
                           [(0, y), (1.1, y), (1.1, y + 1), (0, y + 1)], uv2b, acc)
                    W.quad((b2[0], y - 0.18, b2[1]), (b[0], y - 0.18, b[1]), (b[0], y + 1.0, b[1]), (b2[0], y + 1.0, b2[1]), (ux, 0.0, uz),
                           [(0, y), (1.1, y), (1.1, y + 1), (0, y + 1)], uv2b, acc)
                    W.quad((a2[0], y + 1.0, a2[1]), (b2[0], y + 1.0, b2[1]), (b2[0] - ox * 0.08, y + 1.0, b2[1] - oz * 0.08), (a2[0] - ox * 0.08, y + 1.0, a2[1] - oz * 0.08),
                           (0.0, 1.0, 0.0), [(0, y), (2.4, y), (2.4, y), (0, y)], uv2b, acc)
                    y += fh
    # Dachaufbauten auf großen Flachdächern (Aufzug, Lüftung)
    if not pitched and not dome and pg.area > 180.0 and btype != "roof":
        for k in range(1 + int(pg.area > 900.0) + int(pg.area > 2500.0)):
            try:
                ip = pg.buffer(-3.0)
                if ip.is_empty:
                    break
                rp = ip.representative_point() if k == 0 else Point(
                    rnd.uniform(ip.bounds[0], ip.bounds[2]), rnd.uniform(ip.bounds[1], ip.bounds[3]))
                if not ip.contains(rp):
                    continue
            except Exception:
                break
            bw, bd, bh = rnd.uniform(1.8, 4.5), rnd.uniform(1.5, 3.5), rnd.uniform(1.2, 2.8)
            ang = rnd.random() * math.pi
            ca, sa = math.cos(ang), math.sin(ang)
            cs = [(-bw, -bd), (bw, -bd), (bw, bd), (-bw, bd)]
            cs = [(rp.x + (cx * ca - cz * sa) * 0.5, rp.y + (cx * sa + cz * ca) * 0.5) for cx, cz in cs]
            if not Polygon(cs).exterior.is_ccw:
                cs = cs[::-1]
            ucol = (0.55, 0.55, 0.56, 1.0)
            L["roofs"].add_strip(cs + [cs[0]], wall, wall + bh, False, "world", (seed, 0.0), ucol)
            v = np.array(cs)
            L["roofs"].add_flat(v, [0, 1, 2, 0, 2, 3], wall + bh, (seed, 0.0), ucol)
    # Gesims (auskragendes Band unter der Traufe) für Altbauten und Wahrzeichen
    if style in (3, 4) and not is_part and wall > 7.0 and wall < 45.0:
        ring = rings[0]
        outer = miter_inset(ring, -0.28)
        if outer is not None:
            y0, y1 = wall - 0.55, wall - 0.15
            n = len(ring)
            for i in range(n):
                a0, a1 = ring[i], ring[(i + 1) % n]
                b0, b1 = outer[i], outer[(i + 1) % n]
                dx, dz = b1[0] - b0[0], b1[1] - b0[1]
                ln = math.hypot(dx, dz)
                if ln < 0.05:
                    continue
                nrm = (dz / ln, 0.0, -dx / ln)
                uv2 = (seed, 5 + min(0.999, ln / 1000.0))
                L["walls"].quad((b0[0], y0, b0[1]), (b1[0], y0, b1[1]), (b1[0], y1, b1[1]), (b0[0], y1, b0[1]), nrm,
                                [(0.0, y0), (ln, y0), (ln, y1), (0.0, y1)], uv2, col)
                L["walls"].quad((a0[0], y1, a0[1]), (a1[0], y1, a1[1]), (b1[0], y1, b1[1]), (b0[0], y1, b0[1]),
                                (0.0, 1.0, 0.0), [(0.0, 0.0), (ln, 0.0), (ln, 0.3), (0.0, 0.3)], uv2, col)
                L["walls"].quad((a0[0], y0, a0[1]), (b0[0], y0, b0[1]), (b1[0], y0, b1[1]), (a1[0], y0, a1[1]),
                                (0.0, -1.0, 0.0), [(0.0, 0.0), (0.0, 0.3), (ln, 0.3), (ln, 0.0)], uv2, col)
    # Dach
    rcol = (rc[0], rc[1], rc[2], 1.0)
    done_roof = False
    if pitched and rs == "gabled" and len(rings) == 1:
        done_roof = gable(L, rings[0], wall, rise, tg.get("roof:orientation") == "across", seed, col, rcol)
        if done_roof:
            details["Satteldächer"] += 1
    if not done_roof and pitched and d_in > 0.3:
        for attempt in range(3):
            ins = []
            ok = True
            for ri, ring in enumerate(rings):
                r2 = miter_inset(ring, d_in)
                if r2 is None:
                    ok = False
                    break
                ins.append(r2)
            if ok:
                try:
                    test = Polygon(ins[0], ins[1:])
                    ok = test.is_valid and test.area > 0.4 and test.area < pg.area
                except Exception:
                    ok = False
            if ok:
                ytop = wall + rise
                for ring, r2 in zip(rings, ins):
                    n = len(ring)
                    for i in range(n):
                        a0, a1 = ring[i], ring[(i + 1) % n]
                        b0, b1 = r2[i], r2[(i + 1) % n]
                        pa0, pa1 = np.array((a0[0], wall, a0[1])), np.array((a1[0], wall, a1[1]))
                        pb0, pb1 = np.array((b0[0], ytop, b0[1])), np.array((b1[0], ytop, b1[1]))
                        nrm = np.cross(pa1 - pa0, pb0 - pa0)
                        if nrm[1] < 0:
                            nrm = -nrm
                        ln = np.linalg.norm(nrm)
                        if ln < 1e-6:
                            continue
                        nrm = tuple(nrm / ln)
                        L["roofs"].quad(tuple(pa0), tuple(pa1), tuple(pb1), tuple(pb0), nrm,
                                        [(a0[0], a0[1]), (a1[0], a1[1]), (b1[0], b1[1]), (b0[0], b0[1])],
                                        (seed, 1.0), rcol)
                v, t = triangulate(Polygon(ins[0], ins[1:]))
                L["roofs"].add_flat(v, t, ytop, (seed, 1.0), rcol)
                done_roof = True
                break
            d_in *= 0.5
            rise *= 0.5
    if not done_roof and dome:
        # Kuppel über dem Umriss: Halbkugel auf dem Schwerpunkt
        R = max(2.0, math.sqrt(pg.area / math.pi) * 0.92)
        v, t = triangulate(pg)
        L["roofs"].add_flat(v, t, wall, (seed, 0.0), (0.4, 0.4, 0.4, 1.0))
        segs, rings_n = 20, 8
        for j in range(rings_n):
            a0 = math.pi / 2 * j / rings_n
            a1 = math.pi / 2 * (j + 1) / rings_n
            for i in range(segs):
                b0 = 2 * math.pi * i / segs
                b1 = 2 * math.pi * (i + 1) / segs
                def sp(a, b):
                    return (cx + R * math.cos(a) * math.cos(b), wall + rise * math.sin(a), cz + R * math.cos(a) * math.sin(b))
                p00, p01, p11, p10 = sp(a0, b0), sp(a0, b1), sp(a1, b1), sp(a1, b0)
                mid = np.array(sp((a0 + a1) / 2, (b0 + b1) / 2)) - np.array((cx, wall, cz))
                nrm = tuple(mid / max(1e-6, np.linalg.norm(mid)))
                L["roofs"].quad(p00, p01, p11, p10, nrm, [(p00[0], p00[2]), (p01[0], p01[2]), (p11[0], p11[2]), (p10[0], p10[2])],
                                (seed, 2.0), rcol)
        done_roof = True
    if not done_roof:
        v, t = triangulate(pg)
        L["roofs"].add_flat(v, t, wall, (seed, 0.0), rcol)
    if landmark and name and not is_part and pg.area > 400:
        landmark_names.append([name, round(cx, 1), round(cz, 1), round(wall + rise, 1)])

print("Architektur:", dict(details))
print("Gebäude-Meshes: %.0f s" % (time.time() - t2))

# ---------------------------------------------------------------------------- Bodenschichten je Kachel

# Gebäude auf ihren tiefsten Fußpunkt setzen, Wände 1,5 m in den Boden verlängern
t_sh = time.time()
_next = {}
for i in range(len(bld_marks) - 1, -1, -1):
    key, sw, sr, sc, gb, ground = bld_marks[i]
    L = bld_layers[key]
    ew, er, ec = _next.get(key, (len(L["walls"].pos), len(L["roofs"].pos), len(L["col"].pos)))
    for lay, a, b, bot in ((L["walls"], sw, ew, True), (L["roofs"], sr, er, False), (L["col"], sc, ec, True)):
        pos = lay.pos
        for j in range(a, b):
            q = pos[j]
            y = q[1]
            if bot and ground and y <= 0.001:
                y = -1.5
            pos[j] = (q[0], y + gb, q[2])
    _next[key] = (sw, sr, sc)
print("Gebäude aufs Gelände: %.0f s" % (time.time() - t_sh))

kx0, kx1 = math.floor(XMIN / CHUNK), math.floor((XMAX - 0.01) / CHUNK)
kz0, kz1 = math.floor(ZMIN / CHUNK), math.floor((ZMAX - 0.01) / CHUNK)
chunks = [(i, j) for i in range(kx0, kx1 + 1) for j in range(kz0, kz1 + 1)]

ground_layers = {k: collections.defaultdict(Layer) for k in chunks}


def clip_to(geom, cb):
    if geom is None or geom.is_empty:
        return geom
    x0, z0, x1, z1 = cb.bounds
    try:
        g = shapely.clip_by_rect(geom, x0, z0, x1, z1)
        if not g.is_valid:
            g = g.buffer(0)
        return g
    except Exception:
        return geom.buffer(0).intersection(cb)


t3 = time.time()
all_used = unary_union([used, forest_poly, green_poly])
BELAG_POLY = [road_poly(r) for r in ground_roads]
BELAG_TREE = STRtree(BELAG_POLY)
belag_m2 = collections.Counter()
roads_buf1 = roads_poly_all.buffer(1.0, quad_segs=2)
T_AREA = 0.0
T_EDGE = 0.0
for k in chunks:
    tt0 = time.time()
    cb = box(k[0] * CHUNK, k[1] * CHUNK, (k[0] + 1) * CHUNK, (k[1] + 1) * CHUNK)
    G = ground_layers[k]
    add_area(G["base"], cb.difference(clip_to(all_used, cb)), Y_BASE)
    add_area(G["green"], clip_to(green_poly, cb), Y_GREEN, (0.0, 0.0))
    add_area(G["green"], clip_to(forest_poly, cb), Y_GREEN, (1.0, 0.0))
    for b, teil in belag_teile(clip_to(roads_on_land, cb), cb).items():
        add_area(G["roads"], teil, Y_ROAD, (0.0, float(b)), klein=0.01)   # auch Splitter, sonst entstehen Löcher
        belag_m2[b] += teil.area
    add_area(G["roads"], clip_to(parking_poly, cb), Y_PARK, (1.0, 0.0))
    add_area(G["pave"], clip_to(pave_poly, cb), Y_PAVE, (0.0, 0.0))
    add_area(G["ballast"], clip_to(railbed_poly, cb), Y_PARK, (0.0, 0.0))
    add_area(G["water"], clip_to(water_poly, cb), Y_WATER)
    tt_a = time.time()
    T_AREA += tt_a - tt0
    # Bordsteine und Kanten: Rand der Gehwegfläche
    pv = clip_to(pave_poly, cb.buffer(1.0))
    for pg in polys_of(pv):
        pg = orient(pg, 1.0)
        for ring in [pg.exterior] + list(pg.interiors):
            seg = LineString(ring.coords).simplify(0.25).intersection(cb)
            for ln in lines_of(seg):
                # Innenseite (Gehweg) liegt links: Normale nach rechts (Straße/Boden)
                ring_walls(G["curbs"], ln.coords, 0.0, Y_PAVE, outward_left=False, uv_mode="world")
    # Uferwände
    wv = clip_to(water_poly, cb.buffer(1.0))
    for pg in polys_of(wv):
        pg = orient(pg, 1.0)
        for ring in [pg.exterior] + list(pg.interiors):
            seg = LineString(ring.coords).intersection(cb)
            for ln in lines_of(seg):
                ring_walls(G["banks"], ln.coords, Y_WATER - 0.3, 0.02, outward_left=True, uv_mode="world")
                # Kollision nur dort, wo keine Straße/Brücke ist
                free = ln.difference(roads_buf1) if ln.intersects(roads_poly_all) else ln
                for fl in lines_of(free):
                    ring_walls(G["col"], fl.coords, 0.0, 3.0, outward_left=False)
    T_EDGE += time.time() - tt_a
print("Belag: Asphalt %.0f, Kopfstein %.0f, Betonpflaster %.0f m², Fahrbahn gesamt %.0f m²" % (
    belag_m2[0], belag_m2[1], belag_m2[2], roads_on_land.intersection(unary_union([box(i * CHUNK, j * CHUNK, (i + 1) * CHUNK, (j + 1) * CHUNK) for i, j in chunks])).area))
print("Bodenschichten: %.0f s (Flächen %.0f s, Kanten %.0f s)" % (time.time() - t3, T_AREA, T_EDGE))

# ---------------------------------------------------------------------------- Markierungen

t4 = time.time()
mark_tree_items = []
for r in drive:
    t = r["t"]
    if t in (0, 1, 2, 14) or r["hw"] < 2.75 or r["belag"] == 1:   # auf Kopfstein keine Linien
        continue
    ls = r["ls"]
    hw = r["hw"]
    lanes = r["lanes"]
    lines = []   # (LineString, Breite, Strich)
    two_way = not r["ow"]
    big = t in (6, 8, 10, 12) or (lanes >= 4 and two_way)
    if two_way:
        if big and hw >= 6.0:
            lines.append((ls.offset_curve(0.12), 0.12, None))
            lines.append((ls.offset_curve(-0.12), 0.12, None))
            nl = max(1, (lanes // 2) if lanes else 2)
            if nl >= 2:
                lw = (hw - 0.4) / nl
                for k in range(1, nl):
                    for sgn in (1, -1):
                        lines.append((ls.offset_curve(sgn * lw * k), 0.12, (3.0, 6.0)))
        else:
            lines.append((ls, 0.12, (3.0, 6.0)))
    else:
        nl = lanes if lanes else max(1, int(hw * 2 / 3.3))
        if nl >= 2:
            lw = (2 * hw - 0.8) / nl
            for k in range(1, nl):
                lines.append((ls.offset_curve(-hw + 0.4 + lw * k), 0.12, (3.0, 6.0)))
    if t in (6, 7, 8, 9, 10, 11, 12, 13) and hw >= 4.0:
        lines.append((ls.offset_curve(hw - 0.4), 0.15, None))
        lines.append((ls.offset_curve(-(hw - 0.4)), 0.15, None))
    for g, w, dash in lines:
        for l in lines_of(g):
            mark_tree_items.append((l, w, dash, r["bridge"]))

mark_layers = collections.defaultdict(Layer)
markb_layers = collections.defaultdict(Layer)   # Markierungen auf Brücken (Deckhöhe)
jtree = STRtree(list(junction_union.geoms) if hasattr(junction_union, "geoms") else [junction_union]) \
    if not junction_union.is_empty else None
for l, w, dash, on_br in mark_tree_items:
    g = l
    if jtree is not None:
        hits = jtree.query(l)
        if len(hits):
            cut = unary_union([jtree.geometries[h] for h in hits])
            g = l.difference(cut)
    for piece in lines_of(g):
        if piece.length < 1.0:
            continue
        mid = piece.interpolate(0.5, normalized=True)
        k = chunk_key(mid.x, mid.y)
        if k in ground_layers:
            line_quads((markb_layers if on_br else mark_layers)[k], piece, w, Y_MARK, dash=dash)

# Zebrastreifen und Ampelübergänge
for nid, (x, z, kind) in crossings.items():
    info = node_info.get(nid)
    if not info:
        continue
    lst = info[2]
    ri, k = lst[0]
    r = roads[ri]
    if r["tunnel"] or r["t"] in (0,):
        continue
    p = r["pts"]
    a = p[max(0, k - 1)]
    b = p[min(len(p) - 1, k + 1)]
    dx, dz = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dz)
    if ln < 0.1:
        continue
    dx, dz = dx / ln, dz / ln
    nx, nz = -dz, dx
    hw = r["hw"]
    key = chunk_key(x, z)
    if key not in ground_layers:
        continue
    L = (markb_layers if r["bridge"] else mark_layers)[key]
    if kind == "zebra":
        s = -hw + 0.4
        while s < hw - 0.4:
            c0 = (x + nx * s, z + nz * s)
            c1 = (x + nx * (s + 0.5), z + nz * (s + 0.5))
            line_quads(L, LineString([((c0[0] + c1[0]) / 2 - dx * 1.5, (c0[1] + c1[1]) / 2 - dz * 1.5),
                                      ((c0[0] + c1[0]) / 2 + dx * 1.5, (c0[1] + c1[1]) / 2 + dz * 1.5)]),
                       0.5, Y_MARK + 0.002)
            s += 1.0
    else:
        for off in (-2.0, 2.0):
            line_quads(L, LineString([(x + dx * off - nx * hw, z + dz * off - nz * hw),
                                      (x + dx * off + nx * hw, z + dz * off + nz * hw)]), 0.3, Y_MARK + 0.002,
                       dash=(0.5, 0.5))
print("Markierungen: %.0f s" % (time.time() - t4))

# ---------------------------------------------------------------------------- Gleise, Brücken

rail_layers = collections.defaultdict(Layer)
railb_layers = collections.defaultdict(Layer)   # Gleise auf Brücken
for (pts, _ids), on_br in zip(trams, tram_br):
    ls = LineString(pts)
    for off in (-0.72, 0.72):
        g = ls.offset_curve(off)
        for piece in lines_of(g):
            mid = piece.interpolate(0.5, normalized=True)
            k = chunk_key(mid.x, mid.y)
            if k in ground_layers:
                line_quads((railb_layers if on_br else rail_layers)[k], piece, 0.09, Y_ROAD + 0.03)
for pts, on_br in zip(rails, rail_br):
    ls = LineString(pts)
    for off in (-0.72, 0.72):
        for piece in lines_of(ls.offset_curve(off)):
            mid = piece.interpolate(0.5, normalized=True)
            k = chunk_key(mid.x, mid.y)
            if k in ground_layers:
                line_quads((railb_layers if on_br else rail_layers)[k], piece, 0.08, Y_PARK + 0.14)

bridge_layers = collections.defaultdict(Layer)
colb_layers = collections.defaultdict(Layer)    # Kollision der Brüstungen (Deckhöhe)
DECK_T = 1.2                                    # Dicke des Brückendecks
GROUND_Y = -3.0                                 # Ecken darunter hängen am Gelände (Pfeilerfuß)
lower_poly = unary_union([roads_poly, railbed_poly])


def add_piers(L, ls, hw, step=38.0):
    """Pfeiler alle etwa 38 m: im Wasser immer, an Land nur mit genug Höhe und nicht auf Straßen oder Gleisen."""
    s = 19.0
    while s < ls.length - 5.0:
        p = ls.interpolate(s)
        clear = float(DECKS.at(p.x, p.y)[0] - TER.at(p.x, p.y))
        if water_poly.contains(p) or (clear > 3.5 and not lower_poly.intersects(p.buffer(hw + 1.0))):
            q = ls.interpolate(min(ls.length, s + 1.0))
            dx, dz = q.x - p.x, q.y - p.y
            ln = math.hypot(dx, dz) or 1.0
            dx, dz = dx / ln, dz / ln
            nx, nz = -dz, dx
            a = hw + 0.3
            c = [(p.x - dx * 1.6 + nx * a, p.y - dz * 1.6 + nz * a), (p.x + dx * 1.6 + nx * a, p.y + dz * 1.6 + nz * a),
                 (p.x + dx * 1.6 - nx * a, p.y + dz * 1.6 - nz * a), (p.x - dx * 1.6 - nx * a, p.y - dz * 1.6 - nz * a)]
            ring = c + [c[0]]
            L.add_strip(ring, GROUND_Y - 1.0, Y_ROAD - DECK_T, not Polygon(c).exterior.is_ccw, "world", (1.0, 0.0))
        s += step


for r in bridge_roads:
    ls = r["ls"]
    hw = r["hw"] + 1.4
    mid = ls.interpolate(0.5, normalized=True)
    k = chunk_key(mid.x, mid.y)
    if k not in ground_layers:
        continue
    L = bridge_layers[k]
    # Fahrbahn der Brücke (auf Deckhöhe), Brüstungen, Seitenflächen, Unterseite
    add_area(L, road_poly(r, 1.4, cap="flat"), Y_ROAD + 0.02, (0.0, float(r["belag"])))
    for sgn in (1, -1):
        for piece in lines_of(ls.offset_curve(sgn * hw)):
            c = list(piece.coords)
            ring_walls(L, c, Y_ROAD, 1.05, outward_left=(sgn > 0), uv_mode="world", uv2=(1.0, 0.0))
            ring_walls(L, c, Y_ROAD, 1.05, outward_left=(sgn < 0), uv_mode="world", uv2=(1.0, 0.0))
            ring_walls(L, c, Y_ROAD - DECK_T, Y_ROAD, outward_left=(sgn > 0), uv_mode="world", uv2=(1.0, 0.0))
            line_quads(L, piece, 0.45, 1.05, uv2=(1.0, 0.0))
            for i in range(len(c) - 1):
                colb_layers[k].quad((c[i][0], 0.0, c[i][1]), (c[i + 1][0], 0.0, c[i + 1][1]),
                                    (c[i + 1][0], 2.0, c[i + 1][1]), (c[i][0], 2.0, c[i][1]),
                                    (0.0, 0.0, 1.0), [(0, 0), (1, 0), (1, 1), (0, 1)])
    add_area(L, road_poly(r, 1.4, cap="flat"), Y_ROAD - DECK_T, (1.0, 0.0))
    add_piers(L, ls, hw)

# Eisenbahnbrücken ohne Straße: schmales Deck mit Schotter, Seitenflächen und Pfeiler
road_br_union = unary_union([road_poly(r, 1.4) for r in bridge_roads]) if bridge_roads else Polygon()
for pts, on_br in zip(rails, rail_br):
    if not on_br:
        continue
    ls = LineString(pts)
    if road_br_union.contains(ls.interpolate(0.5, normalized=True)):
        continue
    mid = ls.interpolate(0.5, normalized=True)
    k = chunk_key(mid.x, mid.y)
    if k not in ground_layers:
        continue
    L = bridge_layers[k]
    deck = ls.buffer(3.0, cap_style="flat")
    add_area(L, deck, Y_PARK + 0.1, (1.0, 0.0))
    add_area(L, deck, Y_ROAD - DECK_T, (1.0, 0.0))
    for sgn in (1, -1):
        for piece in lines_of(ls.offset_curve(sgn * 3.0)):
            ring_walls(L, list(piece.coords), Y_ROAD - DECK_T, Y_PARK + 0.6, outward_left=(sgn > 0), uv_mode="world", uv2=(1.0, 0.0))
    add_piers(L, ls, 3.0, 30.0)

# ---------------------------------------------------------------------------- GLB schreiben

os.makedirs(OUTDIR + "/chunks", exist_ok=True)
for f in os.listdir(OUTDIR + "/chunks"):
    if f.endswith(".glb"):
        os.remove(os.path.join(OUTDIR + "/chunks", f))
chunk_list = []
tri_total = 0
for k in chunks:
    meshes = []
    B = bld_layers.get(k)
    G = ground_layers[k]
    pairs = [("walls", B["walls"] if B else None), ("roofs", B["roofs"] if B else None),
             ("base", G.get("base")), ("green", G.get("green")), ("roads", G.get("roads")),
             ("pave", G.get("pave")), ("curbs", G.get("curbs")), ("ballast", G.get("ballast")),
             ("water", G.get("water")), ("banks", G.get("banks")), ("marks", mark_layers.get(k)),
             ("rails", rail_layers.get(k)), ("bridges", bridge_layers.get(k))]
    deck_fn = lambda x, z: DECKS.at(x, z)
    for name, L in pairs:
        if L is None:
            continue
        m = L.mesh(name)
        if m and name not in ("walls", "roofs"):
            if name == "bridges":
                m = drape(m, deck_fn, GRID, ground_fn=TER.at, ground_below=GROUND_Y + 0.5)
            else:
                m = drape(m, TER.at, GRID, normal_fn=TER.normal)
        if m:
            meshes.append(m)
            tri_total += len(m["idx"]) // 3
    for name, src in (("marks_b", markb_layers.get(k)), ("rails_b", railb_layers.get(k))):
        if src is not None and src.n:
            m = drape(src.mesh(name), deck_fn, GRID)
            meshes.append(m)
            tri_total += len(m["idx"]) // 3
    cm = []
    if B and B["col"].n:
        cm.append(B["col"].mesh("col", with_uv2=False, with_col=False))
    if G.get("col") is not None and G["col"].n:
        cm.append(drape(G["col"].mesh("col", with_uv2=False, with_col=False), TER.at, GRID))
    if colb_layers.get(k) is not None and colb_layers[k].n:
        cm.append(drape(colb_layers[k].mesh("col", with_uv2=False, with_col=False), deck_fn, GRID))
    while len(cm) > 1:
        b = cm.pop()
        a = cm[0]
        off = len(a["pos"])
        a["pos"] = np.concatenate([a["pos"], b["pos"]])
        a["nrm"] = np.concatenate([a["nrm"], b["nrm"]])
        a["uv"] = np.concatenate([a["uv"], b["uv"]])
        a["idx"] = np.concatenate([a["idx"], b["idx"] + off])
    meshes.extend(cm)
    if not meshes:
        continue
    fn = "c_%d_%d.glb" % k
    write_glb(OUTDIR + "/chunks/" + fn, meshes)
    chunk_list.append([fn, k[0], k[1]])
    # Speicher freigeben (sonst reicht der Arbeitsspeicher nicht)
    meshes = None
    bld_layers.pop(k, None)
    ground_layers[k] = {}
    for dd in (mark_layers, markb_layers, rail_layers, railb_layers, bridge_layers, colb_layers):
        dd.pop(k, None)
print("GLB: %d Kacheln, %d Dreiecke" % (len(chunk_list), tri_total))

# ---------------------------------------------------------------------------- Bäume, Laternen, Ampeln, Bänke

bld_union_tree = STRtree([pg for pg, _, _ in buildings])
road_tree = STRtree([road_poly(r, 0.5) for r in drive])


def blocked(x, z):
    p = Point(x, z)
    for i in bld_union_tree.query(p):
        if buildings[i][0].contains(p):
            return True
    for i in road_tree.query(p):
        if road_tree.geometries[i].contains(p):
            return True
    return False


tree_out = []
for x, z, h, lt in trees:
    if inside(x, z):
        tree_out.append([round(x, 1), round(z, 1), round(h if h > 2 else rnd.uniform(8, 16), 1), lt])
for pts in tree_rows:
    ls = LineString(pts)
    s = 0.0
    while s < ls.length:
        p = ls.interpolate(s)
        if inside(p.x, p.y) and not blocked(p.x, p.y):
            tree_out.append([round(p.x, 1), round(p.y, 1), round(rnd.uniform(9, 15), 1), 0])
        s += 9.0
# Parks und Wald: verstreut
park_trees = park_poly.difference(used) if not park_poly.is_empty else park_poly
MAX_SCATTER = {"park": 14000, "forest": 12000}
for geom, dens, conifer, key in ((park_trees, 1 / 380.0, 0.1, "park"), (forest_poly, 1 / 130.0, 0.45, "forest")):
    tot = sum(pg.area for pg in polys_of(geom)) * dens
    if tot > MAX_SCATTER[key]:
        dens *= MAX_SCATTER[key] / tot
    for pg in polys_of(geom):
        n = int(pg.area * dens + rnd.random())
        if n <= 0:
            continue
        minx, minz, maxx, maxz = pg.bounds
        tries = 0
        made = 0
        while made < n and tries < n * 4:
            tries += 1
            x, z = rnd.uniform(minx, maxx), rnd.uniform(minz, maxz)
            if not pg.contains(Point(x, z)):
                continue
            tree_out.append([round(x, 1), round(z, 1), round(rnd.uniform(7, 18), 1), 1 if rnd.random() < conifer else 0])
            made += 1
print("Bäume:", len(tree_out))
bush_out = []
tot = sum(pg.area for pg in polys_of(park_trees)) / 160.0
dens = 1.0 / 160.0 * (min(1.0, 18000.0 / tot) if tot > 0 else 1.0)
for pg in polys_of(park_trees):
    n = int(pg.area * dens + rnd.random())
    minx, minz, maxx, maxz = pg.bounds
    made = tries = 0
    while made < n and tries < n * 4:
        tries += 1
        x, z = rnd.uniform(minx, maxx), rnd.uniform(minz, maxz)
        if pg.contains(Point(x, z)):
            bush_out.append([round(x, 1), round(z, 1), round(rnd.uniform(0.7, 1.6), 2)])
            made += 1
print("Büsche:", len(bush_out))

# Laternen: OSM, dazu entlang großer Straßen ergänzt
lamp_pts = [(x, z) for x, z in lamps if inside(x, z)]
lamp_grid = collections.defaultdict(list)
for x, z in lamp_pts:
    lamp_grid[(int(x // 30), int(z // 30))].append((x, z))


def lamp_near(x, z, r=22.0):
    gx, gz = int(x // 30), int(z // 30)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for (a, b) in lamp_grid.get((gx + i, gz + j), []):
                if (a - x) ** 2 + (b - z) ** 2 < r * r:
                    return True
    return False


lamp_out = []
for x, z in lamp_pts:
    if DECKS.inside(x, z, 0.5):
        lamp_out.append([round(x, 1), round(z, 1), 0.0, 0, round(float(DECKS.at(x, z)[0]), 2)])
    else:
        lamp_out.append([round(x, 1), round(z, 1), 0.0, 0])
for r in ground_roads:
    if r["t"] not in (1, 3, 4, 5, 6, 7, 8, 9, 10, 11):
        continue
    ls = r["ls"]
    off = r["hw"] + 0.9
    s = 12.0
    side = 1
    while s < ls.length - 5:
        p = ls.interpolate(s)
        q = ls.interpolate(min(ls.length, s + 1.0))
        dx, dz = q.x - p.x, q.y - p.y
        ln = math.hypot(dx, dz) or 1.0
        nx, nz = -dz / ln * side, dx / ln * side
        x, z = p.x + nx * off, p.y + nz * off
        if inside(x, z) and not lamp_near(x, z) and not junction_union.contains(Point(x, z)) \
                and not blocked(x, z):
            yaw = math.atan2(-nx, -nz)   # Arm zeigt zur Straße
            lamp_out.append([round(x, 1), round(z, 1), round(yaw, 2), 1])
            lamp_grid[(int(x // 30), int(z // 30))].append((x, z))
        s += 34.0 if r["t"] != 1 else 40.0
        side = -side
print("Laternen:", len(lamp_out), "(davon aus OSM", len(lamp_pts), ")")

signal_out = []
for nid, x, z in signals:
    info = node_info.get(nid)
    if not info or not inside(x, z):
        continue
    for ri, k in info[2][:2]:
        r = roads[ri]
        if r["tunnel"]:
            continue
        p = r["pts"]
        a = p[max(0, k - 1)]
        b = p[min(len(p) - 1, k + 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dz)
        if ln < 0.1:
            continue
        dx, dz = dx / ln, dz / ln
        nx, nz = -dz, dx
        for sgn in ((1,) if r["ow"] else (1, -1)):
            # Ampel rechts vor der Kreuzung, Blick zum ankommenden Verkehr
            px = x - dx * sgn * (r["hw"] + 3.0) + nx * -sgn * (r["hw"] + 0.8)
            pz = z - dz * sgn * (r["hw"] + 3.0) + nz * -sgn * (r["hw"] + 0.8)
            yaw = math.atan2(dx * sgn, dz * sgn)
            signal_out.append([round(px, 1), round(pz, 1), round(yaw, 2)])
print("Ampeln:", len(signal_out))

bench_out = [[round(x, 1), round(z, 1)] for x, z in benches if inside(x, z)]

# Haltestellen: auf den Gehweg neben die Straße setzen, Blick zur Straße
stop_out = []
for name, x, z, sh in stops:
    best, br = 1e9, None
    p = Point(x, z)
    for i in road_tree.query(p.buffer(30)):
        r = drive[i]
        d = r["ls"].distance(p)
        if d < best:
            best, br = d, r
    if br is None:
        stop_out.append([name, x, z, sh, 0.0])
        continue
    s = br["ls"].project(p)
    c = br["ls"].interpolate(s)
    a = br["ls"].interpolate(max(0.0, s - 1.0))
    b = br["ls"].interpolate(min(br["ls"].length, s + 1.0))
    dx, dz = b.x - a.x, b.y - a.y
    ln = math.hypot(dx, dz) or 1.0
    rx, rz = -dz / ln, dx / ln          # links der Fahrtrichtung
    rx, rz = -rx, -rz                   # rechts der Fahrtrichtung
    if best < br["hw"] + 0.8:
        x, z = c.x + rx * (br["hw"] + 1.8), c.y + rz * (br["hw"] + 1.8)
    fx, fz = c.x - x, c.y - z
    fl = math.hypot(fx, fz) or 1.0
    yaw = math.atan2(-fx / fl, -fz / fl)
    stop_out.append([name, round(x, 1), round(z, 1), sh, round(yaw, 3)])

# ---------------------------------------------------------------------------- city.json

names = []
name_idx = {}
road_out = []
for r in roads:
    if r["tunnel"]:
        continue
    nm = r["name"]
    if nm not in name_idx:
        name_idx[nm] = len(names)
        names.append(nm)
    flat = []
    for x, z in r["pts"]:
        flat.extend([round(x, 1), round(z, 1)])
    flags = (1 if r["bridge"] else 0) | r["belag"] << 1
    road_out.append([r["t"], r["ow"], flat, r["ids"], r["hw"], flags, name_idx[nm]])

out = {
    "version": 3, "types": TYPES, "half": HALF, "bounds": [XMIN, ZMIN, XMAX, ZMAX], "areas": AREAS, "chunk": CHUNK, "roads": road_out, "names": names,
    "stops": stop_out, "trees": tree_out, "bushes": bush_out, "lamps": lamp_out, "signals": signal_out, "benches": bench_out,
    "chunks": chunk_list, "landmarks": landmark_names,
    "terrain": {"file": "terrain.bin", "href": HREF, "grid": GRID}, "bridges": DECKS.to_json(),
    "trams": [[[round(v, 1) for xz in p for v in xz], ids] for p, ids in trams
              if any(inside(x, z) for x, z in p)],
}
# Dieselben Übergänge wie bei den Straßenmarkierungen, nur im befahrbaren Gebiet.
zebras = sorted({nid for t, _, pts, ids, *_ in road_out if t != 0
                 for nid, x, z in zip(ids, pts[::2], pts[1::2])
                 if nid in crossings and crossings[nid][2] == "zebra" and inside(x, z)})
with open(OUTDIR + "/zebras.json", "w") as f:
    json.dump(zebras, f, separators=(",", ":"))
    f.write("\n")
TER.write_bin(OUTDIR + "/terrain.bin")
with open(OUTDIR + "/city.json", "w") as f:
    json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
print("Fertig in %.0f s, city.json %.1f MB" % (time.time() - t0, os.path.getsize(OUTDIR + "/city.json") / 1e6))

# Dekoration erst nach der Spiellogik erzeugen. Eigener Zufallsstrom und getrennte Daten.
from streetlife import furnish
furnish(OUTDIR, TER, CLIP, drive, SIDEWALK, parking_poly, plaza_poly, pave_poly,
        bld_union_tree, [p for p, _ in trams] + rails, tree_out, bench_out,
        lamp_out, signal_out, stop_out, crossings, junction_union)
