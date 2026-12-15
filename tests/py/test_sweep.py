import math
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "assets-gen"))

from sweep import arc_path, line_path, loft, rounded_rect_ring, sweep  # noqa: E402


class RingTest(unittest.TestCase):
    def test_ring_has_68_points_and_spans_half(self):
        ring = rounded_rect_ring(20.75, 3.75, 0.0, 1.0)
        self.assertEqual(len(ring), 68)
        self.assertAlmostEqual(max(p[0] for p in ring), 20.75)
        self.assertTrue(all(p[2] == 1.0 for p in ring))

    def test_clamped_radius_keeps_straight_edges_at_half_minus_inset(self):
        ring = rounded_rect_ring(20.75, 3.75, 4.15, 0.0)
        self.assertAlmostEqual(max(p[0] for p in ring), 16.6, places=6)
        self.assertAlmostEqual(min(p[1] for p in ring), -16.6, places=6)


class LoftTest(unittest.TestCase):
    def test_box_loft_is_closed_with_volume(self):
        def ring(z):
            return [(0, 0, z), (2, 0, z), (2, 3, z), (0, 3, z)]
        m = loft([ring(0), ring(4)])
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume(), 24.0, places=6)

    def test_clockwise_rings_still_give_positive_volume(self):
        def ring(z):
            return [(0, 3, z), (2, 3, z), (2, 0, z), (0, 0, z)]
        m = loft([ring(0), ring(4)])
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume(), 24.0, places=6)

    def test_rounded_rect_prism_volume(self):
        m = loft([rounded_rect_ring(20.75, 3.75, 0.0, 0.0), rounded_rect_ring(20.75, 3.75, 0.0, 2.0)])
        expected = (41.5 ** 2 - (4 - math.pi) * 3.75 ** 2) * 2.0
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.002)


class SweepTest(unittest.TestCase):
    def test_line_sweep_volume_is_area_times_length(self):
        m = sweep(line_path(0.0, 5.0), [(0, 0), (1, 0), (1, 2), (0, 2)])
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume(), 10.0, places=6)
        self.assertEqual(m.bounds(), ((0, 0, 0), (5, 1, 2)))

    def test_concave_profile_sweep_is_closed(self):
        prof = [(0, 0), (2, 0), (2, 1), (1, 1), (1, 2), (0, 2)]
        m = sweep(line_path(0.0, 3.0), prof)
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume(), 9.0, places=6)

    def test_quarter_tube_volume_and_quadrant(self):
        m = sweep(arc_path(3.75, 180, 270), [(0, 0), (1, 0), (1, 7), (0, 7)])
        expected = math.pi / 4 * (3.75 ** 2 - 2.75 ** 2) * 7
        self.assertTrue(m.is_closed_and_oriented())
        self.assertAlmostEqual(m.signed_volume() / expected, 1.0, delta=0.01)
        lo, hi = m.bounds()
        self.assertAlmostEqual(lo[0], -3.75)
        self.assertAlmostEqual(hi[0], 0.0)
        self.assertAlmostEqual(lo[1], -3.75)

    def test_sweep_rejects_inset_beyond_arc_radius(self):
        with self.assertRaises(ValueError):
            sweep(arc_path(1.0, 180, 270), [(0, 0), (2, 0), (2, 1), (0, 1)])


if __name__ == "__main__":
    unittest.main()
