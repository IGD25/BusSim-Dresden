"""Prüft die gebauten GLBs und liefert Kamerastandorte für den Sichttest."""
import json
from pathlib import Path
import struct
import numpy as np


def wall_data(path):
    blob = path.read_bytes()
    size = struct.unpack_from("<I", blob, 12)[0]
    doc = json.loads(blob[20:20+size])
    for mesh in doc["meshes"]:
        if mesh["name"] != "walls":
            continue
        def read(attr, dim):
            ref = mesh["primitives"][0]["attributes"][attr]
            acc = doc["accessors"][ref]
            view = doc["bufferViews"][acc["bufferView"]]
            start = 28 + size + view["byteOffset"]
            data = np.frombuffer(blob, "<f4", acc["count"] * dim, offset=start).reshape(-1, dim)
            assert np.isfinite(data).all(), (path, attr)
            return data
        return read("POSITION", 3), read("NORMAL", 3), read("TEXCOORD_0", 2), read("TEXCOORD_1", 2)


def main():
    directory = Path("godot/data/chunks")
    doors, shades, peaks = 0, 0, 0
    shots = []
    for path in sorted(directory.glob("*.glb")):
        data = wall_data(path)
        if data is None:
            continue
        pos, normal, uv, code = data
        front = (code[:, 0] < -0.5) & (code[:, 1] < 0)
        doors += int(front.sum()) // 4
        shades += int((code[:, 1] == 6).sum()) // 8
        peaks += int((code[:, 1] == 7).sum()) // 6
        if path.stem not in ("c_-1_-1", "c_-1_0", "c_0_-1", "c_0_0"):
            continue
        # Bei einer Markise liegt die Vorderkante direkt nach der Stoffbahn.
        for i in np.flatnonzero((code[:, 1] == 6) & (uv[:, 0] == 0) & (np.abs(uv[:, 1] - 1.12) < 0.001) & (normal[:, 1] == 0)):
            mid = (pos[i] + pos[i+1]) * 0.5
            if max(abs(mid[0]), abs(mid[2])) > 500:
                continue
            nx, _, nz = normal[i]
            view = mid + np.array([nx * 8 + nz * 5, 0.0, nz * 8 - nx * 5])
            target = mid + np.array([0, 1.4, 0])
            shot = ",".join("%.3f" % n for n in (*view, *target))
            shots.append((20, abs(uv[i+1, 0] - 12) + 0.014 * np.linalg.norm(mid), shot))
        for i in np.flatnonzero(front & (uv[:, 0] == 0) & (uv[:, 1] < 0)):
            w = -code[i, 1]
            if not 8.0 < w < 32.0:
                continue
            mid = (pos[i] + pos[i+1]) * 0.5
            mid[1] += 1.5
            if max(abs(mid[0]), abs(mid[2])) > 500:
                continue
            nx, _, nz = normal[i]
            view = mid + np.array([nx * 10 + nz * 5, 2.7, nz * 10 - nx * 5])
            target = mid + np.array([0, 4.7, 0])
            shot = ",".join("%.3f" % n for n in (*view, *target))
            shots.append((int(-code[i, 0]) - 1, abs(w-15) + 0.04 * np.linalg.norm(mid), shot))
    print("Einträge in den GLB-Dateien", doors, "Eingänge,", shades, "Markisen,", peaks, "Satteldächer")
    assert min(doors, shades, peaks) > 0
    shots.sort(key=lambda t: t[1])
    selected = []
    for styles in ((20,), (11, 8, 9), (3,), (0,), (1,)):
        match = next((s for t, _, s in shots if t in styles), None)
        if match:
            selected.append("--cam=" + match)
    assert selected
    print("Kameras", selected)
    Path("kameras.txt").write_text("\n".join(selected) + "\n")


if __name__ == "__main__":
    main()
