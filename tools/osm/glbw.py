"""Minimaler GLB-Schreiber: mehrere benannte Meshes (je ein Node) in einer Datei.
Attribute: POSITION, NORMAL, TEXCOORD_0, TEXCOORD_1, COLOR_0 (optional), Indizes uint32."""
import json, struct
import numpy as np


def _pad4(b: bytes, fill=b"\x00") -> bytes:
    return b + fill * ((4 - len(b) % 4) % 4)


def write_glb(path, meshes):
    """meshes: Liste von dicts {name, pos (N,3), nrm (N,3), uv (N,2), uv2 (N,2) opt, col (N,4) opt, idx (M,)}"""
    buf = bytearray()
    views, accs, gmeshes, nodes = [], [], [], []

    def add_view(arr: np.ndarray, target):
        off = len(buf)
        data = arr.tobytes()
        buf.extend(data)
        while len(buf) % 4:
            buf.append(0)
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target:
            v["target"] = target
        views.append(v)
        return len(views) - 1

    def add_acc(arr, ctype, typ, target, minmax=False):
        vi = add_view(arr, target)
        a = {"bufferView": vi, "componentType": ctype, "count": int(arr.shape[0]), "type": typ}
        if minmax:
            a["min"] = [float(x) for x in arr.min(axis=0)]
            a["max"] = [float(x) for x in arr.max(axis=0)]
        accs.append(a)
        return len(accs) - 1

    for m in meshes:
        pos = np.ascontiguousarray(m["pos"], dtype=np.float32)
        if pos.shape[0] == 0:
            continue
        idx = np.ascontiguousarray(m["idx"], dtype=np.uint32)
        attrs = {"POSITION": add_acc(pos, 5126, "VEC3", 34962, True)}
        if m.get("nrm") is not None:
            n = np.asarray(m["nrm"], dtype=np.float32)
            ln = np.linalg.norm(n, axis=1, keepdims=True)
            ln[ln < 1e-9] = 1.0
            attrs["NORMAL"] = add_acc(np.ascontiguousarray(n / ln, dtype=np.float32), 5126, "VEC3", 34962)
        if m.get("uv") is not None:
            attrs["TEXCOORD_0"] = add_acc(np.ascontiguousarray(m["uv"], dtype=np.float32), 5126, "VEC2", 34962)
        if m.get("uv2") is not None:
            attrs["TEXCOORD_1"] = add_acc(np.ascontiguousarray(m["uv2"], dtype=np.float32), 5126, "VEC2", 34962)
        if m.get("col") is not None:
            attrs["COLOR_0"] = add_acc(np.ascontiguousarray(m["col"], dtype=np.float32), 5126, "VEC4", 34962)
        ia = add_acc(idx, 5125, "SCALAR", 34963)
        gmeshes.append({"name": m["name"], "primitives": [{"attributes": attrs, "indices": ia, "mode": 4}]})
        nodes.append({"name": m["name"], "mesh": len(gmeshes) - 1})

    gltf = {
        "asset": {"version": "2.0", "generator": "busim-dresden"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": gmeshes,
        "accessors": accs,
        "bufferViews": views,
        "buffers": [{"byteLength": len(buf)}],
    }
    js = _pad4(json.dumps(gltf, separators=(",", ":")).encode("utf-8"), b" ")
    bb = _pad4(bytes(buf))
    total = 12 + 8 + len(js) + 8 + len(bb)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack("<II", len(bb), 0x004E4942))
        f.write(bb)
