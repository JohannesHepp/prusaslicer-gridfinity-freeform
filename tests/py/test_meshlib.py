import os
import struct
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "assets-gen"))

from meshlib import Mesh, write_stl  # noqa: E402
from polygon import signed_area, simplify, triangulate  # noqa: E402


def cube_mesh():
    m = Mesh()
    p = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]
    faces = [(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7), (0, 1, 5), (0, 5, 4),
             (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7)]
    for a, b, c in faces:
        m.add_triangle(p[a], p[b], p[c])
    return m


class PolygonTest(unittest.TestCase):
    def test_signed_area_is_positive_for_ccw(self):
        self.assertAlmostEqual(signed_area([(0, 0), (2, 0), (2, 1), (0, 1)]), 2.0)
        self.assertAlmostEqual(signed_area([(0, 1), (2, 1), (2, 0), (0, 0)]), -2.0)

    def test_simplify_drops_duplicate_and_collinear_points(self):
        pts = [(0, 0), (1, 0), (1, 0), (2, 0), (2, 1), (0, 1), (0, 0)]
        self.assertEqual(simplify(pts), [(0, 0), (2, 0), (2, 1), (0, 1)])

    def test_square_gives_two_triangles(self):
        self.assertEqual(len(triangulate([(0, 0), (1, 0), (1, 1), (0, 1)])), 2)

    def test_concave_l_shape_is_fully_covered(self):
        pts = [(0, 0), (2, 0), (2, 1), (1, 1), (1, 2), (0, 2)]
        tris = triangulate(pts)
        self.assertEqual(len(tris), 4)
        area = sum(abs(signed_area([pts[a], pts[b], pts[c]])) for a, b, c in tris)
        self.assertAlmostEqual(area, 3.0)


class MeshTest(unittest.TestCase):
    def test_vertices_are_welded(self):
        m = Mesh()
        self.assertEqual(m.vertex((1.0, 2.0, 3.0)), m.vertex((1.0000000001, 2.0, 3.0)))
        self.assertEqual(m.vertex((0.0, 0.0, 0.0)), m.vertex((-0.0, 0.0, 0.0)))

    def test_degenerate_triangle_is_dropped(self):
        m = Mesh()
        self.assertIsNone(m.add_triangle((0, 0, 0), (0, 0, 0), (1, 0, 0)))
        self.assertEqual(m.triangles, [])

    def test_cube_is_closed_with_unit_volume(self):
        m = cube_mesh()
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume(), 1.0)
        self.assertEqual(m.bounds(), ((0, 0, 0), (1, 1, 1)))

    def test_open_mesh_is_not_closed(self):
        m = cube_mesh()
        m.triangles.pop()
        self.assertFalse(m.is_closed_and_oriented())

    def test_orient_outward_flips_inverted_mesh(self):
        m = cube_mesh()
        m.triangles = [(a, c, b) for a, b, c in m.triangles]
        self.assertLess(m.signed_volume(), 0)
        m.orient_outward()
        self.assertAlmostEqual(m.signed_volume(), 1.0)

    def test_add_cap_matches_boundary_winding(self):
        m = Mesh()
        bottom = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)]
        top = [(x, y, 1) for x, y, _ in bottom]
        for i in range(4):
            j = (i + 1) % 4
            m.add_triangle(bottom[i], bottom[j], top[j])
            m.add_triangle(bottom[i], top[j], top[i])
        tris = triangulate([(x, y) for x, y, _ in bottom])
        m.add_cap(bottom, tris)
        m.add_cap(top, tris)
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(abs(m.signed_volume()), 1.0)

    def test_write_stl_writes_header_count_and_records(self):
        m = cube_mesh()
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "cube.stl")
            write_stl(path, m, "cube")
            with open(path, "rb") as f:
                data = f.read()
        self.assertEqual(len(data), 84 + 50 * 12)
        self.assertEqual(struct.unpack("<I", data[80:84])[0], 12)


if __name__ == "__main__":
    unittest.main()
