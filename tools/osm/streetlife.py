"""Zusätzliche Ausstattung auf freien Flächen der aufgebauten Stadt.

Alle Grundrisse prüfen wir hier beim Kartenbau in Metern, auch die Ecken.
Im Spiel genügt je Objekt [Typ, x, z, Drehung um Y, Farbnummer].
"""
import json
import math
import random
from collections import Counter, defaultdict
from pathlib import Path

import shapely
from shapely import LineString, Point, Polygon, STRtree


def furnish(outdir, terrain, clip, drive, sidewalks, parking, plazas, pave, buildings,
            tracks, trees, benches, lamps, signals, stops, crossings, junctions):
    rng = random.Random(32061)
    props, occupied = [], defaultdict(list)
    fixed = STRtree([Point(x, z) for group in (trees, benches, lamps, signals)
                     for x, z, *_ in group])
    stops_tree = STRtree([Point(x, z) for _, x, z, *_ in stops])
    paths = STRtree([LineString(p) for p in tracks])
    cross = STRtree([Point(x, z) for x, z, *_ in crossings.values()])
    # Die Gehwegkante liegt zu nah am regulären Laufweg (1,60 m) für breite Möbel.
    # An Plätzen zusätzlich Abstand zum laufenden Verkehr lassen.
    roads = STRtree([r["ls"].buffer(r["hw"] + 0.21, quad_segs=5) for r in drive])
    for area in (clip, junctions, parking, pave):
        shapely.prepare(area)

    def put(kind, x, z, yaw, w, d, surface, tint=None):
        x, z, yaw = round(x, 2), round(z, 2), round(yaw, 4)
        c, s = math.cos(yaw), math.sin(yaw)
        shape = Polygon([(x + i*w*c + j*d*s, z - i*w*s + j*d*c)
                         for i, j in [(-1,-1), (1,-1), (1,1), (-1,1)]])
        if not clip.contains(shape) or not surface.contains(shape):
            return False
        if roads.query(shape, predicate="intersects").size:
            return False
        if kind != 0 and junctions.intersects(shape):
            return False
        for tree, clearance in ((fixed, 0.68), (stops_tree, 5.2), (buildings, 0.55),
                                (paths, 1.95), (cross, 4.5)):
            if tree.query(shape, predicate="dwithin", distance=clearance).size:
                return False
        gx, gz = math.floor(x / 8), math.floor(z / 8)
        for i in range(gx-1, gx+2):
            for j in range(gz-1, gz+2):
                if any(shape.distance(q) < 0.32 for q in occupied.get((i, j), ())):
                    return False
        if kind in (3, 4) and terrain.normal(x, z)[1] < 0.999:
            return False
        occupied[gx, gz].append(shape)
        props.append([kind, x, z, yaw, rng.randrange(120) if tint is None else tint])
        return True

    # Auf den tatsächlichen Stellflächen Reihen an der langen Kante ausrichten.
    # Alle zwei Reihen bleibt eine Fahrgasse frei.
    def grid(poly, spacing, depth, aisle):
        rect = list(poly.minimum_rotated_rectangle.exterior.coords)
        edges = [(b[0]-a[0], b[1]-a[1]) for a, b in zip(rect, rect[1:])]
        dx, dz = max(edges, key=lambda e: math.hypot(*e))
        width, height = math.hypot(dx, dz), min(math.hypot(*e) for e in edges)
        if height < depth or width < spacing:
            return
        dx, dz = dx / width, dz / width
        mx, mz = (rect[0][0]+rect[2][0])/2, (rect[0][1]+rect[2][1])/2
        n = min(90, int(width // spacing))
        m = min(26, int(height // depth))
        while m * depth + (m // 2) * aisle > height:
            m -= 1
        for j in range(m):
            v = (j - (m-1)/2) * depth + ((j+1)//2 - (m//2)/2) * aisle
            for i in range(n):
                u = (i - (n-1)/2) * spacing
                yield mx + dx*u - dz*v, mz + dz*u + dx*v, math.atan2(-dz, dx), j

    for pg in shapely.get_parts(parking):
        if pg.geom_type != "Polygon" or pg.area < 24:
            continue
        rate = rng.uniform(0.35, 0.83)
        for x, z, a, row in grid(pg, 2.85, 5.45, 4.8):
            if rng.random() < rate:
                put(0, x, z, a + math.pi * ((row % 2) ^ (rng.random() < 0.28)), 1.09, 2.64, parking)

    # Im Zentrum kleine Marktzeilen, anderswo Tischgruppen. Keine erfundenen
    # Verkaufsstellen auf dem Fahrweg, in Gebäuden oder an Gleisen.
    # Freie Randbereiche am Altmarkt. Der Mittelgang bleibt als Sichtachse offen.
    for i, x in enumerate(range(-92, 83, 7)):
        if abs(x) < 12:
            continue
        for row in (0, 1):
            z = 78 + 0.214*x - (12 if row == 0 else 21)
            put(3 if row == 0 else 4, x, z, math.pi - 0.21, 1.96, 1.86,
                pave, (i // 3 + row) % 6)

    for pg in shapely.get_parts(plazas):
        if pg.geom_type != "Polygon" or pg.area < 130:
            continue
        center = pg.centroid
        if center.distance(Point(0, 0)) > 1300 and rng.random() > 0.45:
            continue
        room = min(24, 2 + int(pg.area / 210))
        hue = rng.randrange(6)
        for x, z, a, row in grid(pg, 5.5, 6.6, 3.2):
            if rng.random() > 0.52 or not pg.contains(Point(x, z)):
                continue
            stall = math.hypot(x, z) < 410 and row % 3 != 1
            if put(4 if stall else 3, x, z, a + math.pi*(row%2), 1.96, 1.86,
                   pave, rng.randrange(120) if stall else hue):
                room -= 1
                if room == 0:
                    break

    # Schmale Elemente nur am Rand, ca. einen Meter neben dem Laufweg.
    for r in drive:
        if r["bridge"] or r["t"] not in (1, 3, 4, 6, 8) or not r["name"]:
            continue
        ls = r["ls"]
        central = ls.distance(Point(0, 0)) < 1150
        step = 12 if central else (32 if r["t"] >= 4 else 58)
        for side in (-1, 1):
            t = rng.uniform(3.0, step + 3.0)
            while t < ls.length - 2:
                p, q = ls.interpolate(t - 1), ls.interpolate(t + 1)
                t += rng.uniform(0.84, 1.16) * step
                if p.distance(q) < 1.96:
                    continue
                dx, dz = (q.x-p.x)/2, (q.y-p.y)/2
                off = side * (r["hw"] + 0.65)
                x, z = (p.x+q.x)/2 - off*dz, (p.y+q.y)/2 + off*dx
                angle = math.atan2(-dz, dx) + (math.pi if side < 0 else 0)
                k = rng.choices((1, 2, 5), (5, 2, 3 if central else 1))[0]
                if k == 5 and sidewalks[r["t"]] < 2.6:
                    k = 2
                put(k, x, z, angle, {1:1.04, 2:1.08, 5:0.54}[k], 0.39, pave)
    counts = Counter(p[0] for p in props)
    print("Stadtleben", dict(sorted(counts.items())), "im Zentrum", sum(
        1 for k,x,z,*_ in props if x*x+z*z < 300**2))
    assert all(counts[k] > 0 for k in range(6))
    Path(outdir, "streetlife.json").write_text(json.dumps(props, separators=(",", ":")))
