"""Gelände für build_city.py: Höhenabfrage, Brückendecks und das Auflegen der Geometrie aufs Gelände.

Höhen kommen aus data/hoehe_basis.npz (siehe terrain_prep.py), 20-m-Raster, bilinear.
Spielhöhe y = Geländehöhe über NN - HREF (Altmarkt liegt damit bei etwa y = 0).

Flache Schichten (Boden, Straßen, Gehwege, Wasser, Markierungen ...) werden an den Linien des
20-m-Rasters zerschnitten. So liegen alle Ecken auf denselben Rasterlinien, benachbarte Flächen
passen ohne Risse zusammen, und innerhalb einer Rasterzelle ist das Gelände fast eben.
"""
import os
import struct

import numpy as np
import shapely
from shapely.geometry import LineString
from shapely.ops import linemerge, unary_union

HERE = os.path.dirname(os.path.abspath(__file__))
HREF = 113.0


class Terrain:
    def __init__(self, path=None, flat=False):
        d = np.load(path or os.path.join(HERE, "data", "hoehe_basis.npz"))
        self.h = (d["h"].astype(np.float64) - HREF)
        if flat:
            self.h[:] = 0.0
        self.x0 = float(d["x0"])
        self.z0 = float(d["z0"])
        self.g = float(d["g"])
        self.nz, self.nx = self.h.shape

    # ------------------------------------------------------------------ Abfrage
    def at(self, x, z):
        """Bilineare Höhe; x, z als Zahl oder numpy-Array."""
        x = np.asarray(x, dtype=np.float64)
        z = np.asarray(z, dtype=np.float64)
        fx = np.clip((x - self.x0) / self.g, 0.0, self.nx - 1.000001)
        fz = np.clip((z - self.z0) / self.g, 0.0, self.nz - 1.000001)
        i = np.floor(fx).astype(np.int64)
        j = np.floor(fz).astype(np.int64)
        tx = fx - i
        tz = fz - j
        h = self.h
        a = h[j, i] * (1 - tx) + h[j, i + 1] * tx
        b = h[j + 1, i] * (1 - tx) + h[j + 1, i + 1] * tx
        r = a * (1 - tz) + b * tz
        return float(r) if r.ndim == 0 else r

    def normal(self, x, z):
        e = 2.0
        dx = (self.at(x + e, z) - self.at(x - e, z)) / (2 * e)
        dz = (self.at(x, z + e) - self.at(x, z - e)) / (2 * e)
        n = np.stack([-np.asarray(dx), np.ones_like(np.asarray(dx, dtype=np.float64)), -np.asarray(dz)], -1)
        return n / np.linalg.norm(n, axis=-1, keepdims=True)

    def write_bin(self, path):
        """Datei für Godot: Kopf (Kennung, nx, nz, x0, z0, g, href) und float32-Höhen zeilenweise (z)."""
        with open(path, "wb") as f:
            f.write(b"DDHM")
            f.write(struct.pack("<iiffff", self.nx, self.nz, self.x0, self.z0, self.g, HREF))
            f.write(self.h.astype("<f4").tobytes())


# ---------------------------------------------------------------------------- Brücken

class Decks:
    """Brückendecks: zusammenhängende Brückenwege als Kette, Höhe linear zwischen den Enden,
    nie unter dem Gelände. Die Ketten gehen auch an Godot (gleiche Höhen für die Fahrphysik)."""

    CLEAR = 4.8      # lichte Höhe über Straßen und Gleisen darunter
    RAMP = 0.08      # größte Steigung, mit der das Deck auf diese Höhe ansteigt

    def __init__(self, terrain, items, under=None):
        # items: Liste (LineString, halbe Breite, "road" oder "rail"); under: Flächen, unter denen
        # die Brücke mindestens CLEAR Meter Platz lassen muss (Straßen und Gleise darunter)
        self.T = terrain
        self.chains = []   # dict(coords (N,2), s (N), h (N), hw, kind)
        if not items:
            self.tree = None
            return
        if under is not None and not under.is_empty:
            shapely.prepare(under)
        for kind in ("road", "rail"):
            sub = [(ls, hw) for ls, hw, k in items if k == kind]
            if not sub:
                continue
            merged = linemerge(unary_union([ls for ls, _ in sub]))
            geoms = list(merged.geoms) if hasattr(merged, "geoms") else [merged]
            hw_tree = shapely.STRtree([ls for ls, _ in sub])
            for g in geoms:
                if g.length < 1.0:
                    continue
                n = max(2, int(np.ceil(g.length / 5.0)) + 1)
                ss = np.linspace(0.0, g.length, n)
                pts = shapely.line_interpolate_point(g, ss)
                xy = shapely.get_coordinates(pts)
                ter = self.T.at(xy[:, 0], xy[:, 1])
                h0, h1 = ter[0], ter[-1]
                lin = h0 + (h1 - h0) * ss / g.length
                h = np.maximum(lin, ter)
                if under is not None and not under.is_empty:
                    below = shapely.contains_xy(under, xy[:, 0], xy[:, 1])
                    # an den Enden schließen die eigenen Zufahrten an: dort nicht anheben
                    below &= (ss > 12.0) & (ss < g.length - 12.0)
                    h = np.where(below, np.maximum(h, ter + self.CLEAR), h)
                    # Rampen: das Deck steigt höchstens mit RAMP an (in beide Richtungen)
                    ds = np.diff(ss)
                    for i in range(1, n):
                        h[i] = max(h[i], h[i - 1] - self.RAMP * ds[i - 1])
                    for i in range(n - 2, -1, -1):
                        h[i] = max(h[i], h[i + 1] - self.RAMP * ds[i])
                near = hw_tree.query(g, predicate="intersects")
                hw = max([sub[i][1] for i in near] or [4.0])
                self.chains.append({"coords": xy, "s": ss, "h": h, "hw": hw, "line": LineString(xy), "kind": kind})
        self.tree = shapely.STRtree([c["line"] for c in self.chains]) if self.chains else None

    def at(self, x, z, fallback=None):
        """Deckhöhe der nächsten Brückenkette (bis 40 m entfernt), sonst Gelände."""
        x = np.atleast_1d(np.asarray(x, dtype=np.float64))
        z = np.atleast_1d(np.asarray(z, dtype=np.float64))
        out = self.T.at(x, z) if fallback is None else np.asarray(fallback, dtype=np.float64).copy()
        if self.tree is None or len(x) == 0:
            return out
        pts = shapely.points(x, z)
        pi, ci = self.tree.query_nearest(pts, max_distance=40.0, all_matches=False)
        if len(pi) == 0:
            return out
        for c in np.unique(ci):
            sel = pi[ci == c]
            ch = self.chains[c]
            s = shapely.line_locate_point(ch["line"], pts[sel])
            out[sel] = np.interp(s, ch["s"], ch["h"])
        return out

    def inside(self, x, z, extra=1.5):
        """True, wenn der Punkt auf einem Brückendeck liegt."""
        if self.tree is None:
            return False
        p = shapely.points(x, z)
        for i in self.tree.query(p.buffer(40.0)):
            ch = self.chains[i]
            if ch["kind"] == "road" and ch["line"].distance(p) <= ch["hw"] + extra:
                return True
        return False

    def to_json(self):
        """Nur Straßenbrücken: auf Eisenbahnbrücken fährt kein Fahrzeug."""
        out = []
        for ch in self.chains:
            if ch["kind"] != "road":
                continue
            flat = []
            for (x, z), h in zip(ch["coords"], ch["h"]):
                flat.extend([round(float(x), 2), round(float(z), 2), round(float(h), 2)])
            out.append([round(float(ch["hw"]), 2), flat])
        return out


# ---------------------------------------------------------------------------- Zerschneiden und Auflegen

def _split_axis(tris, axis, G):
    """Teilt Dreiecke (N,3,A) an den Linien coord = k*G der Achse (0 = x, 2 = z), bis keines mehr eine kreuzt."""
    done = []
    work = tris
    eps = 1e-6
    for _ in range(4000):
        if len(work) == 0:
            break
        c = work[:, :, axis]
        cmin = c.min(1)
        cmax = c.max(1)
        line = (np.floor(cmin / G + eps) + 1.0) * G
        cross = cmax > line + eps * G
        done.append(work[~cross])
        w = work[cross]
        if len(w) == 0:
            work = w
            break
        L = line[cross]
        side = w[:, :, axis] >= L[:, None]          # True = rechts der Linie
        cnt = side.sum(1)
        # Einzelne Ecke (allein auf ihrer Seite) nach vorne drehen, Reihenfolge (Wicklung) bleibt
        lone_right = cnt == 1
        lone = np.where(lone_right[:, None], side, ~side)
        k = np.argmax(lone, axis=1)
        idx = (np.arange(3)[None, :] + k[:, None]) % 3
        r = np.take_along_axis(w, idx[:, :, None], axis=1)
        v0, v1, v2 = r[:, 0], r[:, 1], r[:, 2]
        a0 = v0[:, axis]
        t1 = ((L - a0) / (v1[:, axis] - a0))[:, None]
        t2 = ((L - a0) / (v2[:, axis] - a0))[:, None]
        p1 = v0 + (v1 - v0) * t1
        p2 = v0 + (v2 - v0) * t2
        p1[:, axis] = L
        p2[:, axis] = L
        A = np.stack([v0, p1, p2], 1)
        B = np.stack([p1, v1, v2], 1)
        C = np.stack([p1, v2, p2], 1)
        # Teil links der Linie ist fertig, Teil rechts kann weitere Linien kreuzen
        left_is_A = ~lone_right
        new_done = [A[left_is_A], B[~left_is_A], C[~left_is_A]]
        new_work = [A[~left_is_A], B[left_is_A], C[left_is_A]]
        done.extend(new_done)
        work = np.concatenate(new_work)
    done.append(work)
    out = np.concatenate([d for d in done if len(d)]) if any(len(d) for d in done) else tris[:0]
    # winzige Splitter entfernen
    e1 = out[:, 1, [0, 2]] - out[:, 0, [0, 2]]
    e2 = out[:, 2, [0, 2]] - out[:, 0, [0, 2]]
    ar = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0])
    ln = np.maximum(np.abs(out[:, 1, 1] - out[:, 0, 1]), np.abs(out[:, 2, 1] - out[:, 0, 1]))
    keep = (ar > 1e-6) | (ln > 1e-3)      # senkrechte Flächen haben keine Grundfläche
    return out[keep]


def drape(mesh, height_fn, G, ground_fn=None, ground_below=-2.0, normal_fn=None):
    """Zerschneidet ein Mesh (dict aus Layer.mesh) am Raster und legt es aufs Gelände.

    height_fn(x, z) -> Höhe, die zur ursprünglichen y-Koordinate addiert wird.
    ground_fn: Ecken mit y < ground_below hängen stattdessen am Gelände (Brückenpfeiler)."""
    if mesh is None:
        return None
    pos, nrm, uv, idx = mesh["pos"], mesh["nrm"], mesh["uv"], mesh["idx"]
    parts = [pos, nrm, uv]
    has_uv2 = mesh.get("uv2") is not None
    has_col = mesh.get("col") is not None
    if has_uv2:
        parts.append(mesh["uv2"])
    if has_col:
        parts.append(mesh["col"])
    attr = np.concatenate([p.astype(np.float64) for p in parts], 1)
    tris = attr[idx.reshape(-1, 3)]
    tris = _split_axis(tris, 0, G)
    tris = _split_axis(tris, 2, G)
    v = tris.reshape(-1, attr.shape[1])
    # gleiche Ecken zusammenlegen (kleinere Dateien)
    key = np.ascontiguousarray(np.round(v, 4).astype(np.float32))
    uniq, inv = np.unique(key.view(np.dtype((np.void, key.dtype.itemsize * key.shape[1]))).reshape(-1), return_inverse=True)
    inv = inv.reshape(-1)
    first = np.zeros(len(uniq), np.int64)
    first[inv[::-1]] = np.arange(len(v))[::-1]
    v = v[first]
    new_idx = inv.reshape(-1).astype(np.uint32)
    x, y, z = v[:, 0], v[:, 1], v[:, 2]
    hh = height_fn(x, z)
    if ground_fn is not None:
        low = y < ground_below
        if low.any():
            hh = hh.copy()
            hh[low] = ground_fn(x[low], z[low])
    v[:, 1] = y + hh
    up = np.abs(v[:, 4]) > 0.9
    if up.any():
        nf = normal_fn or None
        if nf is not None:
            n = nf(x[up], z[up])
            n *= np.sign(v[up, 4])[:, None]
            v[np.where(up)[0], 3:6] = n
    o = 0
    out = dict(mesh)
    out["pos"] = v[:, 0:3].astype(np.float32)
    out["nrm"] = v[:, 3:6].astype(np.float32)
    out["uv"] = v[:, 6:8].astype(np.float32)
    o = 8
    if has_uv2:
        out["uv2"] = v[:, o:o + 2].astype(np.float32)
        o += 2
    if has_col:
        out["col"] = v[:, o:o + 4].astype(np.float32)
    out["idx"] = new_idx
    return out


def shift_y(layer, start, dy, bottom_below=None, bottom_to=None):
    """Verschiebt die Ecken eines Layers ab Index start um dy (Gebäude auf ihren Fußpunkt).
    Ecken mit y <= bottom_below werden vorher auf bottom_to gesetzt (Sockel ins Gelände)."""
    pos = layer.pos
    for i in range(start, len(pos)):
        p = pos[i]
        y = p[1]
        if bottom_below is not None and y <= bottom_below:
            y = bottom_to
        pos[i] = (p[0], y + dy, p[2])
