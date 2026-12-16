import math
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "assets-gen"))

import pieces  # noqa: E402
import profiles as P  # noqa: E402
from polygon import signed_area, triangulate  # noqa: E402

K = math.sqrt(2) - 1


def rr_area(inset):
    h = P.BIN_HALF - inset
    r = max(P.BIN_R - inset, 0.01)
    return (2 * h) ** 2 - (4 - math.pi) * r * r


def banded_volume(points):
    """Exact (Simpson) volume of rounded-rect bands with linearly varying inset."""
    v = 0.0
    for (i0, z0), (i1, z1) in zip(points, points[1:]):
        v += abs(z1 - z0) / 6 * (rr_area(i0) + 4 * rr_area((i0 + i1) / 2) + rr_area(i1))
    return v


class PiecesTest(unittest.TestCase):
    def assertSolid(self, m):
        self.assertTrue(m.is_closed_and_oriented())
        self.assertGreater(m.signed_volume(), 0)

    def test_solid_foot(self):
        m = pieces.foot_solid()
        self.assertSolid(m)
        lo, hi = m.bounds()
        self.assertAlmostEqual(lo[2], 0.0)
        self.assertAlmostEqual(hi[2], 4.75)
        self.assertAlmostEqual(hi[0], 20.75)
        self.assertAlmostEqual(m.signed_volume() / banded_volume(P.FOOT_OUTER), 1.0, delta=0.01)

    def test_pocket_profile_thick_wall_has_no_lower_chamfer(self):
        p = pieces.pocket_profile(1.5)
        self.assertEqual(len(p), 3)
        self.assertAlmostEqual(p[0][0], 1.5 * K)
        self.assertAlmostEqual(p[0][1], 6.25)
        self.assertAlmostEqual(p[-1][0], 3.65)
        self.assertAlmostEqual(p[-1][1], 1.5)

    def test_pocket_profile_thin_wall_keeps_lower_chamfer(self):
        p = pieces.pocket_profile(0.8)
        self.assertEqual(len(p), 4)
        self.assertAlmostEqual(p[-1][0], 2.95 + 0.8 * K)
        self.assertAlmostEqual(p[-1][1], 0.8)

    def test_hollow_cell_every_thickness(self):
        for t in P.THICKNESSES:
            with self.subTest(t=t):
                m = pieces.hollow_cell(t)
                self.assertSolid(m)
                lo, hi = m.bounds()
                self.assertAlmostEqual(hi[2], 4.75 + t)
                self.assertAlmostEqual(hi[0], 21.1)
                expected = banded_volume(P.FOOT_OUTER) + 42.2 * 42.2 * t - banded_volume(pieces.pocket_profile(t))
                self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.015)

    def test_hollow_cell_frame_covers_the_grid_corner(self):
        # Four cells meet at (21, 21). Frames that only touch there leave a pinhole, which PrusaSlicer 3
        # surrounds with perimeters, so every frame must reach past that point.
        m = pieces.hollow_cell(1.5)
        for z in (4.75, 6.25):
            with self.subTest(z=z):
                past = [v for v in m.vertices if abs(v[2] - z) < 1e-6 and v[0] > 21.05 and v[1] > 21.05]
                self.assertTrue(past)

    def test_hollow_cell_uses_much_less_material_than_solid(self):
        solid = pieces.foot_solid().signed_volume() + (41.5 ** 2) * (7 - 4.75)
        self.assertLess(pieces.hollow_cell(1.5).signed_volume(), 0.6 * solid)

    def test_foot_corner_and_run(self):
        c = pieces.foot_corner()
        self.assertSolid(c)
        lo, hi = c.bounds()
        self.assertAlmostEqual(lo[0], -3.75)
        self.assertAlmostEqual(hi[0], 0.0, places=5)
        r = pieces.foot_run(8.0)
        self.assertSolid(r)
        self.assertAlmostEqual(r.signed_volume(), abs(signed_area(pieces.foot_profile(3.8))) * 8.0, places=5)

    def test_shell_profiles_are_simple_for_every_thickness(self):
        for t in P.THICKNESSES:
            with self.subTest(t=t):
                for prof in (pieces.shell_profile(t), pieces.shell_profile(t, P.CORNER_MAX_INSET)):
                    self.assertEqual(len(triangulate(prof)), len(prof) - 2)
                self.assertLessEqual(max(i for i, _ in pieces.shell_profile(t, 3.7)), 3.7)

    def test_shell_run_and_corner_every_thickness(self):
        for t in P.THICKNESSES:
            with self.subTest(t=t):
                r = pieces.shell_run(t, 8.0)
                self.assertSolid(r)
                self.assertAlmostEqual(r.signed_volume(), abs(signed_area(pieces.shell_profile(t))) * 8.0, places=4)
                self.assertSolid(pieces.shell_corner(t))

    def test_frame_corner(self):
        m = pieces.frame_corner(1.5)
        self.assertSolid(m)
        expected = (4.0 ** 2 - math.pi * 3.75 ** 2 / 4) * 1.5
        self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.01)
        lo, hi = m.bounds()
        self.assertAlmostEqual(lo[0], -4.0)
        self.assertAlmostEqual(hi[2], 1.5)

    def test_tube(self):
        m = pieces.tube(1.5, 7.0)
        self.assertSolid(m)
        expected = math.pi / 4 * (3.75 ** 2 - 2.25 ** 2) * 7.0
        self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.01)

    def test_lip_run_and_corner(self):
        m = pieces.lip_run(42.0)
        self.assertSolid(m)
        self.assertAlmostEqual(m.signed_volume(), abs(signed_area(P.LIP_STD)) * 42.0, places=5)
        lo, hi = m.bounds()
        self.assertAlmostEqual(lo[2], -1.8)
        self.assertAlmostEqual(hi[2], 4.4)
        c = pieces.lip_corner()
        self.assertSolid(c)
        lo, hi = c.bounds()
        self.assertAlmostEqual(hi[0], 0.0, places=5)
        self.assertAlmostEqual(lo[0], -3.75)

    def test_trim_corner(self):
        m = pieces.trim_corner()
        self.assertSolid(m)
        expected = (4.75 ** 2 - math.pi * 3.75 ** 2 / 4) * 2.5
        self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.01)

    def test_plate_runs(self):
        half, full = pieces.plate_run(8.0), pieces.plate_ridge_run(8.0)
        self.assertSolid(half)
        self.assertSolid(full)
        self.assertAlmostEqual(half.signed_volume(), 7.93125 * 8, places=4)
        self.assertAlmostEqual(full.signed_volume(), 15.8625 * 8, places=4)
        self.assertEqual(half.bounds(), ((0.0, 0.0, 0.0), (8.0, 2.85, 4.65)))
        self.assertEqual(full.bounds(), ((0.0, -2.85, 0.0), (8.0, 2.85, 4.65)))

    def test_plate_corners(self):
        for piece, volume in ((pieces.plate_corner(), 37.178), (pieces.plate_inner_corner(), 53.294)):
            with self.subTest(volume=volume):
                self.assertSolid(piece)
                self.assertAlmostEqual(piece.signed_volume(), volume, places=2)
                lo, hi = piece.bounds()
                for got, want in zip(lo + hi, (-4.0, -4.0, 0.0, 0.0, 0.0, 4.65)):
                    self.assertAlmostEqual(got, want, places=5)

    def test_plate_trim_corner(self):
        m = pieces.plate_trim_corner()
        self.assertSolid(m)
        lo, hi = m.bounds()   # no bigger than the plate: PrusaSlicer counts it in the object's size
        for got, want in zip(lo + hi, (-4.0, -4.0, 0.0, 0.0, 0.0, 4.65)):
            self.assertAlmostEqual(got, want, places=5)
        self.assertAlmostEqual(m.signed_volume(), (16 - math.pi * 3.99 ** 2 / 4) * 4.65, delta=0.15)


if __name__ == "__main__":
    unittest.main()
