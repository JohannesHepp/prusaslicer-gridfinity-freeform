"""Check a signed bundle zip the way PrusaSlicer does when it installs it.

PrusaSlicer hashes every file listed in manifest.txt and refuses the bundle if any zip entry,
folder entries included, is missing from that list (only manifest.txt and manifest.sig may be).
Usage: python3 scripts/check_bundle.py <bundle.zip>
"""
import hashlib
import sys
import zipfile

UNLISTED_OK = {"manifest.txt", "manifest.sig"}


def problems(z):
    listed = {}
    for line in z.read("manifest.txt").decode().splitlines():
        digest, name = line.split("  ", 1)
        listed[name] = digest
    out = [f"hash does not match: {name}" for name, digest in listed.items()
           if hashlib.sha256(z.read(name)).hexdigest() != digest]
    out += [f"not in manifest.txt: {name}" for name in z.namelist()
            if name not in listed and name not in UNLISTED_OK]
    return out


def main(path):
    with zipfile.ZipFile(path) as z:
        found = problems(z)
    for p in found:
        print(f"::error::{p}")
    if found:
        raise SystemExit(f"{path}: PrusaSlicer would refuse this bundle")
    print(f"{path}: every entry is listed and matches manifest.txt")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: check_bundle.py <bundle.zip>")
    main(sys.argv[1])
