#!/bin/sh
# Build assets and symlink the bundle into PrusaSlicer 3's plugin folder. Then use Plugins -> Rescan.
set -eu
cd "$(dirname "$0")/.."
scripts/build.sh
DEST="$HOME/Library/Application Support/PrusaSlicer3-dev/lua"
mkdir -p "$DEST"
if [ -L "$DEST/com.jhepp.gridfinity-spike" ]; then rm "$DEST/com.jhepp.gridfinity-spike"; fi
ln -sfn "$PWD/plugin/de.johanneshepp.gridfinity-freeform" "$DEST/de.johanneshepp.gridfinity-freeform"
echo "linked $DEST/de.johanneshepp.gridfinity-freeform"
