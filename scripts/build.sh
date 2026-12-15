#!/bin/sh
# Generate the plugin's STL assets.
set -eu
cd "$(dirname "$0")/.."
python3 assets-gen/build_assets.py plugin/de.johanneshepp.ultimate-gridfinity/assets
