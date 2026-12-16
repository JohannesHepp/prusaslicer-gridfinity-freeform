import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "assets-gen"))

import build_assets  # noqa: E402


class BuildAssetsTest(unittest.TestCase):
    def test_names_match_the_lua_contract(self):
        names = [name for name, _ in build_assets.build_all()]
        self.assertEqual(len(names), 174)
        self.assertEqual(len(set(names)), 174)
        for expected in ("foot_solid.stl", "foot_corner.stl", "foot_run32.stl", "foot_run2.stl",
                         "cell_hollow_t0.8.stl", "cell_hollow_t2.0.stl", "shell_t1.5_corner.stl",
                         "shell_t1.5_run16.stl", "frame_corner_t1.5.stl",
                         "tube_t1.5_h7.stl", "tube_t1.5_h2.25.stl", "lip_std_run42.stl", "lip_std_run2.stl",
                         "lip_std_corner.stl", "trim_corner.stl", "plate_run42.stl", "plate_run2.stl",
                         "plate_ridge_run42.stl", "plate_ridge_run2.stl", "plate_corner.stl",
                         "plate_inner_corner.stl", "plate_trim_corner.stl"):
            self.assertIn(expected, names)

    def test_main_writes_every_file(self):
        with tempfile.TemporaryDirectory() as d:
            build_assets.main(d)
            files = os.listdir(d)
        self.assertEqual(len(files), 174)


if __name__ == "__main__":
    unittest.main()
