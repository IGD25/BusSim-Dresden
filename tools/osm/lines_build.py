"""Baut aus lines_raw.json die Buslinien für das Spiel (data/lines.json).
Je Richtung: Weg als Linienzug (Spielkoordinaten) und Halte mit Lage und Position auf dem Weg."""
import json, math, sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
# Sachsen-Auszug von Geofabrik (sachsen-latest.osm.pbf), Pfad über SACHSEN_PBF änderbar
SACHSEN = os.environ.get("SACHSEN_PBF", os.path.join(HERE, "data", "sachsen-latest.osm.pbf"))

RAW = os.path.join(HERE, "data", "lines_raw.json")
OUT = os.path.join(ROOT, "godot", "data", "lines.json")
MX = 111320.0 * math.cos(math.radians(51.045))
MZ = 110540.0
AREAS = [(-3000.0, -2800.0, 5600.0, 4400.0), (5600.0, -1500.0, 9300.0, 1500.0)]

# Linie, Farbe, Richtungen: (Relation, erster Halt, letzter Halt) – None = Anfang bzw. Ende der Relation
LINES = [
    {"ref": "61", "color": "#6cc04a", "dirs": [(548927, None, None), (659695, None, None)]},
    {"ref": "63", "color": "#e0457b", "dirs": [(593666, None, "Körnerplatz"), (611113, "Körnerplatz", None)]},
    {"ref": "85", "color": "#3a9ad9", "dirs": [(356156, None, None), (4575211, None, None)]},
    {"ref": "62", "color": "#f2a33a", "dirs": [(721888, None, None), (721890, None, None)]},
    # 66 (Etappe 32): nur der Teil auf der Karte, Mockritz – Strehlener Platz (BSZ ET) – Marie-Wittich-Straße.
    # Weiter nach Prohlis und Nickern liegt außerhalb der Karte.
    {"ref": "66", "color": "#9b59d0", "dirs": [(4433295, None, "Marie-Wittich-Straße"), (4433531, "Marie-Wittich-Straße", None)]},
]

d = json.load(open(RAW))
R, W, N = d["rels"], d["ways"], d["nodes"]


def P(nid):
    n = N[str(nid)]
    return ((n[0] - 13.7403) * MX, -(n[1] - 51.0508) * MZ)


def stitch(way_ids):
    """Wege der Relation zu einem Knotenzug verbinden. Gibt Knotenliste und Lücken (m) zurück."""
    seqs = [list(W[str(w)]["nodes"]) for w in way_ids if str(w) in W]
    path = []
    gaps = []
    for i, nodes in enumerate(seqs):
        if not path:
            # Richtung des ersten Weges am zweiten ausrichten
            if i + 1 < len(seqs):
                nxt = seqs[i + 1]
                if nodes[0] in (nxt[0], nxt[-1]) and nodes[-1] not in (nxt[0], nxt[-1]):
                    nodes = nodes[::-1]
            path = list(nodes)
            continue
        end = path[-1]
        closed = nodes[0] == nodes[-1]
        if closed and end in nodes:
            # Kreisverkehr: in Fahrtrichtung bis zum Knoten, an dem der nächste Weg anschließt
            k = nodes.index(end)
            ring = nodes[:-1]
            n = len(ring)
            exits = set()
            if i + 1 < len(seqs):
                exits = {seqs[i + 1][0], seqs[i + 1][-1]}
            j = 1
            while j <= n:
                nd = ring[(k + j) % n]
                path.append(nd)
                if nd in exits:
                    break
                j += 1
            continue
        if nodes[0] == end:
            path.extend(nodes[1:])
        elif nodes[-1] == end:
            path.extend(nodes[::-1][1:])
        else:
            # Lücke: nächstes Ende wählen
            pe = P(end)
            d0 = math.dist(pe, P(nodes[0]))
            d1 = math.dist(pe, P(nodes[-1]))
            if d1 < d0:
                nodes = nodes[::-1]
            gaps.append(round(min(d0, d1), 1))
            path.extend(nodes)
    return path, gaps


def project(pts, cum, p, s_min):
    """Punkt auf den Linienzug projizieren; nur ab Wegposition s_min (Halte kommen der Reihe nach)."""
    best = (1e18, 0.0, 0)
    for i in range(len(pts) - 1):
        if cum[i + 1] < s_min - 1.0:
            continue
        ax, az = pts[i]
        bx, bz = pts[i + 1]
        dx, dz = bx - ax, bz - az
        L2 = dx * dx + dz * dz or 1e-9
        t = max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / L2))
        qx, qz = ax + dx * t, az + dz * t
        dd = math.hypot(p[0] - qx, p[1] - qz)
        s = cum[i] + t * math.sqrt(L2)
        if s < s_min - 1.0:
            continue
        if dd < best[0] - 1e-6:
            best = (dd, s, i)
    return best


def clean_name(nm):
    nm = nm.replace("Dorfstra0e", "Dorfstraße")   # Tippfehler in OSM
    for pre in ("Dresden, ", "Dresden "):
        if nm.startswith(pre):
            nm = nm[len(pre):]
    return nm


out = []
ok = True
for L in LINES:
    dirs = []
    for rid, first, last in L["dirs"]:
        r = R[str(rid)]
        ways = [m[1] for m in r["members"] if m[0] == "w" and m[2] in ("", "forward", "backward")]
        nodes, gaps = stitch(ways)
        pts = [P(n) for n in nodes if str(n) in N]
        # doppelte Punkte entfernen
        clean = [pts[0]]
        for p in pts[1:]:
            if math.dist(p, clean[-1]) > 0.3:
                clean.append(p)
        pts = clean
        cum = [0.0]
        for a, b in zip(pts, pts[1:]):
            cum.append(cum[-1] + math.dist(a, b))
        # Halte in Reihenfolge der Relation (Haltepositionen; ohne Namen: Name vom Bahnsteig daneben)
        members = r["members"]
        stops = []
        s_min = 0.0
        for idx, m in enumerate(members):
            if m[0] != "n" or not m[2].startswith("stop") or str(m[1]) not in N:
                continue
            nm = N[str(m[1])][2]
            if not nm:
                for m2 in members[idx + 1: idx + 3]:
                    if m2[2].startswith("platform") and m2[0] == "n" and str(m2[1]) in N:
                        nm = N[str(m2[1])][2]
                        break
            p = P(m[1])
            if stops and nm and clean_name(nm) == stops[-1]["name"] and math.dist(p, (stops[-1]["x"], stops[-1]["z"])) < 200.0:
                continue   # zweiter Haltepunkt derselben Haltestelle (z. B. Ullersdorfer Platz)
            if not nm:
                # Name vom nächsten benannten Haltepunkt (Bahnsteig oder Halt einer anderen Linie)
                best_d = 80.0
                for nid2, n2 in N.items():
                    if n2[2] and abs(n2[1] - N[str(m[1])][1]) < 0.001:
                        dd2 = math.dist(p, P(nid2))
                        if dd2 < best_d:
                            best_d, nm = dd2, n2[2]
            dd, s, _ = project(pts, cum, p, s_min)
            stops.append({"name": clean_name(nm) or "?", "x": round(p[0], 1), "z": round(p[1], 1), "s": round(s, 1), "off": round(dd, 1)})
            s_min = s
        # Kürzen auf den gewünschten Abschnitt
        i0 = 0
        i1 = len(stops) - 1
        if first:
            i0 = next(i for i, st in enumerate(stops) if st["name"] == first)
        if last:
            i1 = next(i for i, st in enumerate(stops) if st["name"] == last)
        stops = stops[i0: i1 + 1]
        s0 = max(0.0, stops[0]["s"] - 40.0)
        s1 = min(cum[-1], stops[-1]["s"] + 25.0)
        # Linienzug auf [s0, s1] schneiden
        seg = []
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            if cum[i + 1] < s0 or cum[i] > s1:
                continue
            la = cum[i + 1] - cum[i] or 1e-9
            if cum[i] < s0:
                t = (s0 - cum[i]) / la
                seg.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            elif not seg:
                seg.append(a)
            if cum[i + 1] > s1:
                t = (s1 - cum[i]) / la
                seg.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
                break
            seg.append(b)
        for st in stops:
            st["s"] = round(st["s"] - s0, 1)
        length = sum(math.dist(a, b) for a, b in zip(seg, seg[1:]))
        outside = sum(1 for x, z in seg if not any(a[0] <= x <= a[2] and a[1] <= z <= a[3] for a in AREAS))
        gaps_in = [g for g in gaps if g > 2.0]
        far_stops = [(st["name"], st["off"]) for st in stops if st["off"] > 25.0]
        back = sum(1 for a, b in zip(stops, stops[1:]) if b["s"] <= a["s"])
        print("%s  %s -> %s: %d Halte, %.1f km, Lücken %s, Punkte außerhalb %d, Halte weit weg %s, rückwärts %d" % (
            L["ref"], stops[0]["name"], stops[-1]["name"], len(stops), length / 1000.0, gaps_in, outside, far_stops, back))
        if outside or back or far_stops or any(g > 30.0 for g in gaps_in):
            ok = False
        to = stops[-1]["name"]
        dirs.append({"to": to, "display": to.split(",")[0], "from": stops[0]["name"], "length": round(length, 1),
                     "path": [round(v, 1) for p in seg for v in p], "stops": stops})
    out.append({"ref": L["ref"], "color": L["color"], "dirs": dirs})

# Haltestellen-Schilder ergänzen, wo die Stadt an einem Linienhalt kein Schild hat (city.json)
CITY = os.path.join(ROOT, "godot", "data", "city.json")
try:
    city = json.load(open(CITY))
except FileNotFoundError:
    city = None
if city is not None:
    roads = []
    for r in city["roads"]:
        f = r[2]
        roads.append(([(f[i], f[i + 1]) for i in range(0, len(f), 2)], float(r[4])))

    def near_road(px, pz):
        best = (1e18, None, None, 0.0)
        for pts, hw in roads:
            for (ax, az), (bx, bz) in zip(pts, pts[1:]):
                if min(ax, bx) - 30 > px or max(ax, bx) + 30 < px or min(az, bz) - 30 > pz or max(az, bz) + 30 < pz:
                    continue
                dx, dz = bx - ax, bz - az
                L2 = dx * dx + dz * dz or 1e-9
                t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
                qx, qz = ax + dx * t, az + dz * t
                dd = math.hypot(px - qx, pz - qz)
                if dd < best[0]:
                    best = (dd, (qx, qz), (dx / math.sqrt(L2), dz / math.sqrt(L2)), hw)
        return best

    added = 0
    for L in out:
        for dd in L["dirs"]:
            path = [(dd["path"][i], dd["path"][i + 1]) for i in range(0, len(dd["path"]), 2)]
            for st in dd["stops"]:
                x, z = st["x"], st["z"]
                if any(math.hypot(c[1] - x, c[2] - z) < 40.0 for c in city["stops"]):
                    continue
                # Fahrtrichtung am Halt aus dem Linienweg, Schild rechts daneben
                k = min(range(len(path) - 1), key=lambda i: math.hypot(path[i][0] - x, path[i][1] - z))
                dx, dz = path[k + 1][0] - path[k][0], path[k + 1][1] - path[k][1]
                ln = math.hypot(dx, dz) or 1.0
                rx, rz = -dz / ln, dx / ln   # rechts der Fahrtrichtung (x Ost, z Süd)
                dist, q, _, hw = near_road(x, z)
                off = (hw if dist < 15 else 3.5) + 1.8
                sx, sz = x + rx * off, z + rz * off
                fx, fz = x - sx, z - sz
                fl = math.hypot(fx, fz) or 1.0
                yaw = math.atan2(-fx / fl, -fz / fl)
                city["stops"].append([st["name"], round(sx, 1), round(sz, 1), 0, round(yaw, 3)])
                added += 1
    with open(CITY, "w") as f:
        json.dump(city, f, ensure_ascii=False, separators=(",", ":"))
    print("Schilder ergänzt:", added)

if "--print" in sys.argv:
    for L in out:
        for dd in L["dirs"]:
            print("==", L["ref"], dd["from"], "->", dd["to"])
            for st in dd["stops"]:
                print("   %-40s s=%7.0f  off %.1f" % (st["name"], st["s"], st["off"]))
with open(OUT, "w") as f:
    json.dump({"version": 1, "source": "OpenStreetMap", "lines": out}, f, ensure_ascii=False, separators=(",", ":"))
print("OK" if ok else "PRÜFEN", OUT)
