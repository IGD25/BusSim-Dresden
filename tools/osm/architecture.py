"""Bauteile der Dresdner Straßenfassaden. Alle Längen sind in Metern."""
import math


def frontage(ring, street):
    """Längste gut sichtbare Außenwand in Richtung der nächsten Straße bevorzugen."""
    best, choice = 0.0, None
    for i, a in enumerate(ring):
        b = ring[(i + 1) % len(ring)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        width = math.hypot(dx, dz)
        if width < 4.5:
            continue
        sx, sz = street[0] - (a[0] + b[0]) / 2, street[1] - (a[1] + b[1]) / 2
        dist = math.hypot(sx, sz)
        if not 0.1 < dist < 55.0:
            continue
        facing = (sx * dz - sz * dx) / (width * dist)
        score = min(width, 20.0) * facing / (dist + 6.0)
        if facing > 0.5 and score > best:
            best, choice = score, i
    return choice


def facade_data(style, seed, width, height, front, shop):
    # v30: negative X-Werte trennen das neue Format von älteren Karten.
    # Stil und Gebäudefarbe bleiben je Haus gleich. Das Vorzeichen von Y
    # markiert die Eingangsseite, der Betrag ist die ungerundete Wandlänge.
    code = 1 + style + (8 if shop else 0) + min(0.99, max(0.01, seed))
    return (-code, -width if front else width), min(255, round(height * 4)) / 255.0


def canopy(layer, a, b, style, shop, seed):
    """Schräge Stoffmarkise oder schmales Metalldach über der mittleren Türachse."""
    length = math.dist(a, b)
    ux, uz = (b[0] - a[0]) / length, (b[1] - a[1]) / length
    spacing = {0: 2.9, 1: 3.0, 3: 3.2}[style]
    count = int((length - 0.6) / spacing)
    center = length / 2 + (0.0 if count % 2 else spacing / 2)
    if shop:
        half, center = min(length * 0.5 - 0.28, 12.0), length * 0.5
        colors = [(0.23, 0.40, 0.38), (0.58, 0.23, 0.18), (0.25, 0.34, 0.47), (0.73, 0.49, 0.23)]
        color = colors[int(seed * len(colors)) % len(colors)]
        depth, top, drop, lip = 1.12, 3.04, 0.42, 0.18
    else:
        half, color = 1.18, (0.27, 0.31, 0.33)
        depth, top, drop, lip = 0.85, 2.64, 0.08, 0.11

    def point(u, y, d):
        return (a[0] + ux * u + uz * d, y, a[1] + uz * u - ux * d)

    left, right = center - half, center + half
    back_l, back_r = point(left, top, 0), point(right, top, 0)
    edge_l, edge_r = point(left, top - drop, depth), point(right, top - drop, depth)
    low_l, low_r = point(left, top - drop - lip, depth), point(right, top - drop - lip, depth)
    uv2, col = (seed, 6.0 if shop else 5.0), (*color, 1.0)
    span = 2 * half
    layer.quad(back_l, back_r, edge_r, edge_l, (uz * drop, depth, -ux * drop),
               [(0, 0), (span, 0), (span, depth), (0, depth)], uv2, col)
    layer.quad(edge_l, edge_r, low_r, low_l, (uz, 0, -ux),
               [(0, depth), (span, depth), (span, depth + lip), (0, depth + lip)], uv2, col)
    for p, q, r, sign in ((back_l, edge_l, low_l, -1), (back_r, edge_r, low_r, 1)):
        layer.tri(p, q, r, (sign * ux, 0, sign * uz), [(0, 0), (0, 1), (0, 1 + lip)], (seed, 5.0), col)


def gable(layers, ring, wall, rise, across, seed, plaster, tiles):
    """Echter First auf annähernd rechteckigem Grundriss, sonst bisheriges Dach."""
    if len(ring) != 4 or rise < 0.3:
        return False
    edges = [(ring[(i+1) % 4][0] - x, ring[(i+1) % 4][1] - z) for i, (x, z) in enumerate(ring)]
    lengths = [math.hypot(*v) for v in edges]
    if min(lengths) < 2.5:
        return False
    for i, (x, z) in enumerate(edges):
        u, v = edges[i-1]
        if abs(x*u + z*v) > 0.10 * lengths[i] * lengths[i-1]:
            return False
    # Die zwei kurzen Kanten tragen die Giebel, außer bei roof:orientation=across.
    first = int((lengths[0] > lengths[1]) != across)
    p = [(x, wall, z) for x, z in ring]
    ridge = {}
    for i in (first, first + 2):
        j = (i + 1) % 4
        ridge[i] = ((p[i][0]+p[j][0])/2, wall+rise, (p[i][2]+p[j][2])/2)
        dx, dz = edges[i]
        length = lengths[i]
        layers["walls"].tri(p[i], p[j], ridge[i], (dz/length, 0, -dx/length),
                            [(0, 0), (length, 0), (length/2, rise)], (seed, 7.0), plaster)
    for i in ((first+1) % 4, (first+3) % 4):
        j = (i+1) % 4
        a, b = ridge[j], ridge[(i-1) % 4]
        dx, dz = edges[i]
        nrm = (dz * rise, dx * (b[2]-p[i][2]) - dz * (b[0]-p[i][0]), -dx * rise)
        layers["roofs"].quad(p[i], p[j], a, b, nrm,
                             [(q[0], q[2]) for q in (p[i], p[j], a, b)], (seed, 1.0), tiles)
    return True
