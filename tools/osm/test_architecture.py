"""Geometrieprüfungen ohne OSM-Download oder Spielstart."""
import unittest
from architecture import canopy, facade_data, frontage, gable


class Mesh:
    def __init__(self):
        self.faces = []

    def tri(self, *args):
        self.faces.append(args)

    quad = tri


class ArchitectureTest(unittest.TestCase):
    def setUp(self):
        self.ring = [(0, 0), (12, 0), (12, 8), (0, 8)]
        self.layers = {"walls": Mesh(), "roofs": Mesh()}

    def test_strassenseite(self):
        for i, p in enumerate([(6, -8), (22, 4), (6, 15), (-9, 4)]):
            self.assertEqual(frontage(self.ring, p), i)
        self.assertIsNone(frontage(self.ring, (100, 4)))
        self.assertIsNone(frontage(self.ring, (6, 4)))

    def test_satteldach(self):
        for across in (True, False):
            for i in range(4):
                layers = {"walls": Mesh(), "roofs": Mesh()}
                ring = self.ring[i:] + self.ring[:i]
                self.assertTrue(gable(layers, ring, 6, 3, across, 0.3, (), ()))
                triangles, slopes = layers["walls"].faces, layers["roofs"].faces
                self.assertEqual((len(triangles), len(slopes)), (2, 2))
                ridge = {(0, 9, 4), (12, 9, 4)} if not across else {(6, 9, 0), (6, 9, 8)}
                self.assertEqual({face[2] for face in triangles}, ridge)
                for f in slopes:
                    self.assertEqual(set(f[2:4]), ridge)
                    self.assertGreater(f[4][1], 0)

    def test_ungeeignete_grundrisse(self):
        for ring in [self.ring[:3], [(0,0), (10,0), (8,4), (0,4)], [(0,0), (1,0), (1,5), (0,5)]]:
            self.assertFalse(gable(self.layers, ring, 6, 3, False, 0.3, (), ()))
        self.assertFalse(self.layers["walls"].faces)

    def test_markise(self):
        for shop in (True, False):
            layer = Mesh()
            canopy(layer, self.ring[0], self.ring[1], 0, shop, 0.85)
            for x, y, z in layer.faces[0][:4] + layer.faces[1][:4]:
                self.assertTrue(0 < x < 12 and -1.13 < z <= 0 and y > 2.4)

    def test_wanddaten(self):
        for style in range(5):
            for front in (True, False):
                (x, y), height = facade_data(style, 0.99999, 14.5, 15, front, front)
                self.assertEqual((int(-x) - 1) % 8, style)
                self.assertEqual(y < 0, front)
                self.assertEqual(abs(y), 14.5)
                self.assertAlmostEqual(height * 63.75, 15)


if __name__ == "__main__":
    unittest.main()
