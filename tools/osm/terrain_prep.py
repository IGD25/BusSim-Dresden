"""Rechnet die Höhenkacheln (DGM1 Sachsen, GeoTIFF in ZIPs) auf ein 20-m-Raster in Spielkoordinaten um.

Eingabe:  tools/osm/data/dgm/dgm1_33<E>_<N>_2_sn_tiff.zip  (29 Kacheln, nicht im Git)
Ausgabe:  tools/osm/data/hoehe_basis.npz                  (klein, im Git; build_city.py liest nur diese Datei)

Spielkoordinaten wie in build_city.py: x = Ost, z = Süd, Ursprung Altmarkt, Meter.
Quelle der Höhen: Geodaten Sachsen (Datenlizenz Deutschland - Namensnennung - Version 2.0).
"""
import glob
import io
import math
import os
import re
import sys
import zipfile

import numpy as np
import tifffile
from pyproj import Transformer
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates

HERE = os.path.dirname(os.path.abspath(__file__))
DGM_DIR = os.environ.get("DGM_DIR", os.path.join(HERE, "data", "dgm"))
OUT = os.path.join(HERE, "data", "hoehe_basis.npz")

LAT0 = 51.045
MX = 111320.0 * math.cos(math.radians(LAT0))
MZ = 110540.0
ALT_LON, ALT_LAT = 13.7403, 51.0508

# Raster in Spielkoordinaten (etwas größer als die Karte, für den Boden außen herum)
G = 20.0
GX0, GX1 = -6000.0, 12000.0
GZ0, GZ1 = -5600.0, 7200.0
CELL = 4  # DGM1 wird zuerst auf 4 m gemittelt


def main() -> int:
    files = sorted(glob.glob(os.path.join(DGM_DIR, "dgm1_33*_2_sn_tiff.zip")))
    if not files:
        print("Keine DGM-Kacheln in", DGM_DIR)
        return 1
    tiles = {}
    for f in files:
        m = re.search(r"dgm1_33(\d+)_(\d+)_2_sn", os.path.basename(f))
        e, n = int(m[1]), int(m[2])
        z = zipfile.ZipFile(f)
        info = [i for i in z.infolist() if i.filename.endswith(".tif")][0]
        tfw = [i for i in z.infolist() if i.filename.endswith(".tfw")][0]
        w = [float(v) for v in z.read(tfw).decode().split()]
        assert abs(w[0] - 1.0) < 1e-6 and abs(w[3] + 1.0) < 1e-6, f
        assert abs(w[4] - (e * 1000 + 0.5)) < 1e-3 and abs(w[5] - (n * 1000 + 2000 - 0.5)) < 1e-3, f
        a = tifffile.imread(io.BytesIO(z.read(info))).astype(np.float32)
        a[a < -100] = np.nan
        s = a.shape[0] // CELL
        tiles[(e, n)] = np.nanmean(a.reshape(s, CELL, s, CELL), axis=(1, 3))
        print("  %s  %.1f..%.1f m" % (os.path.basename(f), np.nanmin(a), np.nanmax(a)))
    e0 = min(k[0] for k in tiles)
    e1 = max(k[0] for k in tiles) + 2
    n0 = min(k[1] for k in tiles)
    n1 = max(k[1] for k in tiles) + 2
    per = 2000 // CELL
    W = (e1 - e0) * 1000 // CELL
    H = (n1 - n0) * 1000 // CELL
    utm = np.full((H, W), np.nan, np.float32)   # Zeile 0 = Norden
    for (e, n), b in tiles.items():
        c = (e - e0) * 1000 // CELL
        r = (n1 - n - 2) * 1000 // CELL
        utm[r:r + per, c:c + per] = b
    # Lücken (außerhalb der Kacheln) mit dem nächsten Wert füllen, danach glätten
    miss = np.isnan(utm)
    idx = distance_transform_edt(miss, return_distances=False, return_indices=True)
    utm = utm[tuple(idx)]
    utm = gaussian_filter(utm, 2.0)              # 8 m: Bordsteine, Mauern, Böschungskanten weich

    nx = int((GX1 - GX0) / G) + 1
    nz = int((GZ1 - GZ0) / G) + 1
    xs = GX0 + np.arange(nx) * G
    zs = GZ0 + np.arange(nz) * G
    X, Z = np.meshgrid(xs, zs)
    lon = ALT_LON + X / MX
    lat = ALT_LAT - Z / MZ
    tr = Transformer.from_crs("EPSG:4326", "EPSG:25833", always_xy=True)
    E, N = tr.transform(lon, lat)
    col = (E - e0 * 1000.0) / CELL - 0.5
    row = (n1 * 1000.0 - N) / CELL - 0.5
    hm = map_coordinates(utm, [row, col], order=1, mode="nearest").astype(np.float32)
    have = np.zeros(hm.shape, bool)
    for (e, n) in tiles:
        have |= (E >= e * 1000) & (E < e * 1000 + 2000) & (N >= n * 1000) & (N < n * 1000 + 2000)
    # Außerhalb der Kacheln: glatt aus dem Rand fortsetzen (Laplace-Füllung), keine Streifen
    fill = hm.copy()
    fill[~have] = float(np.mean(hm[have]))
    for it in range(400):
        sm = gaussian_filter(fill, 3.0, mode="nearest")
        fill[~have] = sm[~have]
    hm = fill
    # Übergang an der Kachelgrenze weich machen
    edge = distance_transform_edt(have) * G
    k = np.clip(edge / 200.0, 0.0, 1.0)
    hm = (hm * k + gaussian_filter(hm, 2.0, mode="nearest") * (1.0 - k)).astype(np.float32)
    np.savez_compressed(OUT, h=hm, x0=GX0, z0=GZ0, g=G, have=have)
    print("Raster %d x %d (20 m), %.1f..%.1f m, aus Kacheln: %.0f %%  ->  %s" % (
        nx, nz, hm.min(), hm.max(), 100.0 * have.mean(), OUT))
    def at(x, z):
        return hm[int(round((z - GZ0) / G)), int(round((x - GX0) / G))]
    print("Altmarkt %.1f m, Hauptbahnhof %.1f m, Körnerplatz %.1f m, Bühlau %.1f m, Südhöhe %.1f m" % (
        at(0, 0), at(-150, 1300), at(5600, 200), at(8200, -200), at(-500, 3800)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
