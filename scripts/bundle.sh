#!/bin/sh
# Prepare the plugin folder for release: fresh STL assets plus the license.
set -eu
cd "$(dirname "$0")/.."
BUNDLE=plugin/de.johanneshepp.gridfinity-freeform
rm -rf "$BUNDLE/assets"
scripts/build.sh
cp LICENSE "$BUNDLE/LICENSE.txt"
