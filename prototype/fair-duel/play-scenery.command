#!/bin/zsh
set -e
cd "${0:A:h}"
godot_bin="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
"$godot_bin" --headless --path . --editor --import
exec "$godot_bin" --path . res://scenery/huaili-old-locust.tscn
