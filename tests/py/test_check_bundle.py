import hashlib
import io
import os
import sys
import unittest
import zipfile

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "scripts"))

import check_bundle  # noqa: E402


def make_zip(files, dirs=(), manifest=None):
    if manifest is None:
        manifest = "".join(f"{hashlib.sha256(data).hexdigest()}  {name}\n"
                           for name, data in sorted(files.items()))
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for d in dirs:
            z.writestr(d, b"")
        for name, data in files.items():
            z.writestr(name, data)
        z.writestr("manifest.txt", manifest)
        z.writestr("manifest.sig", b"sig")
    buf.seek(0)
    return zipfile.ZipFile(buf)


class CheckBundleTest(unittest.TestCase):
    def test_flat_bundle_passes(self):
        z = make_zip({"manifest.json": b"{}", "a.stl": b"solid"})
        self.assertEqual(check_bundle.problems(z), [])

    def test_folder_entry_fails(self):
        z = make_zip({"manifest.json": b"{}", "assets/a.stl": b"solid"}, dirs=["assets/"])
        self.assertEqual(check_bundle.problems(z), ["not in manifest.txt: assets/"])

    def test_wrong_hash_fails(self):
        z = make_zip({"a.stl": b"solid"}, manifest=f"{'0' * 64}  a.stl\n")
        self.assertEqual(check_bundle.problems(z), ["hash does not match: a.stl"])

    def test_unlisted_file_fails(self):
        z = make_zip({"a.stl": b"solid"}, manifest="")
        self.assertEqual(check_bundle.problems(z), ["not in manifest.txt: a.stl"])


if __name__ == "__main__":
    unittest.main()
