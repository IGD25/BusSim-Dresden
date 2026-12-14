import osmium, time, sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
# Sachsen-Auszug von Geofabrik (sachsen-latest.osm.pbf), Pfad über SACHSEN_PBF änderbar
SACHSEN = os.environ.get("SACHSEN_PBF", os.path.join(HERE, "data", "sachsen-latest.osm.pbf"))
IN = SACHSEN
OUT = os.path.join(HERE, "data", "dresden_cut3.osm.pbf")
LON_MIN, LON_MAX, LAT_MIN, LAT_MAX = 13.685, 13.880, 51.005, 51.083
t = time.time()
kept_ways = set()
nn = nw = nr = 0
with osmium.BackReferenceWriter(OUT, ref_src=IN, overwrite=True) as wr:
    for o in osmium.FileProcessor(IN).with_locations():
        if o.is_node():
            if o.location.valid() and LON_MIN <= o.location.lon <= LON_MAX and LAT_MIN <= o.location.lat <= LAT_MAX:
                if len(o.tags):
                    wr.add_node(o); nn += 1
        elif o.is_way():
            ok = False
            for nd in o.nodes:
                if nd.location.valid() and LON_MIN <= nd.location.lon <= LON_MAX and LAT_MIN <= nd.location.lat <= LAT_MAX:
                    ok = True; break
            if ok:
                kept_ways.add(o.id); wr.add_way(o); nw += 1
        elif o.is_relation():
            if o.tags.get("type") in ("multipolygon", "building"):
                for m in o.members:
                    if m.type == "w" and m.ref in kept_ways:
                        wr.add_relation(o); nr += 1
                        break
print("nodes", nn, "ways", nw, "rels", nr, "sec", round(time.time() - t))
