#!/bin/sh
# Generate the plugin's STL assets at the top of the bundle folder. The bundle has no
# subfolders: PrusaSlicer refuses a marketplace zip that holds a folder entry.
set -eu
cd "$(dirname "$0")/.."
BUNDLE=plugin/de.johanneshepp.gridfinity-freeform
rm -rf "$BUNDLE/assets"
rm -f "$BUNDLE"/*.stl
python3 assets-gen/build_assets.py "$BUNDLE"
