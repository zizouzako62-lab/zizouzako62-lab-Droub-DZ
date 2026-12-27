#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
godot --headless --import
./tools/test.sh
godot --headless --export-release Windows
godot --headless --export-release Linux
