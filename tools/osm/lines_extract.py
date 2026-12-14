"""Liest alle Dresdner Buslinien (DVB/VVO) aus dem Sachsen-Auszug und speichert Rohdaten
(Relationen, Wege, Knoten mit Lage und Namen) nach lines_raw.json. Danach baut lines_build.py daraus die Linien."""
import osmium, json, time
import os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
# Sachsen-Auszug von Geofabrik (sachsen-latest.osm.pbf), Pfad über SACHSEN_PBF änderbar
SACHSEN = os.environ.get("SACHSEN_PBF", os.path.join(HERE, "data", "sachsen-latest.osm.pbf"))

IN = SACHSEN
OUT = os.path.join(HERE, "data", "lines_raw.json")
t0 = time.time()
rels = {}


class R(osmium.SimpleHandler):
    def relation(self, r):
        t = r.tags
        if t.get("type") != "route" or t.get("route") != "bus":
            return
        net = t.get("network", "") + "|" + t.get("operator", "")
        if not ("VVO" in net or "DVB" in net or "Dresden" in net):
            return
        rels[r.id] = {
            "ref": t.get("ref", ""), "name": t.get("name", ""), "from": t.get("from", ""), "to": t.get("to", ""),
            "members": [[m.type, m.ref, m.role] for m in r.members],
        }


R().apply_file(IN)
need_w = set(m[1] for r in rels.values() for m in r["members"] if m[0] == "w")
wnodes = {}


class W(osmium.SimpleHandler):
    def way(self, w):
        if w.id in need_w:
            wnodes[w.id] = {"nodes": [n.ref for n in w.nodes], "name": w.tags.get("name", "")}


W().apply_file(IN)
need_n = set(n for w in wnodes.values() for n in w["nodes"]) | set(m[1] for r in rels.values() for m in r["members"] if m[0] == "n")
nodes = {}


class N(osmium.SimpleHandler):
    def node(self, n):
        if n.id in need_n and n.location.valid():
            nodes[n.id] = [n.location.lon, n.location.lat, n.tags.get("name", "")]


N().apply_file(IN)
with open(OUT, "w") as f:
    json.dump({"rels": rels, "ways": wnodes, "nodes": nodes}, f)
print("Relationen %d, Wege %d, Knoten %d, %.0f s" % (len(rels), len(wnodes), len(nodes), time.time() - t0))
