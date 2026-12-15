#!/bin/sh
# Run every test suite.
set -eu
cd "$(dirname "$0")/.."
python3 -m unittest discover -s tests/py
LUA="${LUA:-$( [ -x /opt/homebrew/opt/lua@5.4/bin/lua ] && echo /opt/homebrew/opt/lua@5.4/bin/lua || echo lua )}"
if [ -f tests/lua/run.lua ]; then "$LUA" tests/lua/run.lua; fi
