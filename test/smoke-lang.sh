#!/usr/bin/env bash
set -euo pipefail

EXPECTED_GODOT_VERSION="${EXPECTED_GODOT_VERSION:-4.7.2}"
EXPECTED_VARIANT="${EXPECTED_VARIANT:-${GODOT_VARIANT:-standard}}"

echo "--> Checking Godot CLI, godot-xvfb, and gdtoolkit versions"
GODOT_VER_OUT="$(godot --headless --version)"
echo "godot --headless --version: ${GODOT_VER_OUT}"
if [[ "${GODOT_VER_OUT}" != "${EXPECTED_GODOT_VERSION}"* ]]; then
    echo "ERROR: Expected Godot version ${EXPECTED_GODOT_VERSION}, got: ${GODOT_VER_OUT}" >&2
    exit 1
fi

godot4 --version
gdlint --version
gdformat --version
gdparse --version || true
command -v xvfb-run

echo "--> Checking /usr/local/bin path isolation for Godot tools"
for tool in godot godot4 godot-xvfb gdlint gdformat gdparse gdradon; do
    TOOL_PATH="$(command -v "${tool}")"
    if [ "${TOOL_PATH}" != "/usr/local/bin/${tool}" ]; then
        echo "ERROR: Expected ${tool} at /usr/local/bin/${tool}, got ${TOOL_PATH}" >&2
        exit 1
    fi
done

if [ "${EXPECTED_VARIANT}" = "dotnet" ]; then
    echo "--> Checking .NET SDK for dotnet variant"
    dotnet --version
fi

echo "--> Checking C/C++ GDExtension toolchain"
gcc --version | head -n 1
g++ --version | head -n 1
scons --version | head -n 2
cmake --version | head -n 1
ninja --version
make --version | head -n 1
pkg-config --version

echo "--> Verifying headless logic, offscreen Xvfb PNG capture, gdlint/gdformat, and C++ build"
TMP_PROJ="$(mktemp -d)"
TMP_PNG="$(mktemp /tmp/smoke-XXXXXX.png)"
trap 'rm -rf "${TMP_PROJ}"; rm -f "${TMP_PNG}"' EXIT

cat <<'EOF' > "${TMP_PROJ}/project.godot"
config_version=5

[application]
config/name="SmokeTest"
run/main_scene="res://capture.tscn"
EOF

cat <<'EOF' > "${TMP_PROJ}/main.gd"
extends SceneTree


func _init() -> void:
	print("smoke_ok")
	quit()
EOF

cat <<'EOF' > "${TMP_PROJ}/capture.gd"
extends Control

@export var output_path: String = "/tmp/smoke.png"
var _frames: int = 0


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.45, 0.85, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var label := Label.new()
	label.text = "Godot Xvfb Smoke OK / 中文渲染"
	label.position = Vector2(40, 40)
	add_child(label)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames >= 3:
		var img := get_viewport().get_texture().get_image()
		if not _has_distinct_pixels(img):
			push_error("Rendered viewport image appears solid/blank")
			get_tree().quit(1)
			return
		var target_path := OS.get_environment("SMOKE_PNG_PATH")
		if target_path.is_empty():
			target_path = output_path
		var err := img.save_png(target_path)
		if err != OK:
			push_error("Failed to save PNG: %s" % err)
			get_tree().quit(1)
			return
		print("capture_ok")
		get_tree().quit(0)


func _has_distinct_pixels(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return false
	var first := img.get_pixel(0, 0)
	var step_x: int = maxi(1, int(w / 32.0))
	var step_y: int = maxi(1, int(h / 32.0))
	for y in range(0, h, step_y):
		for x in range(0, w, step_x):
			if not img.get_pixel(x, y).is_equal_approx(first):
				return true
	return false
EOF

cat <<'EOF' > "${TMP_PROJ}/capture.tscn"
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://capture.gd" id="1_cap"]

[node name="CaptureRoot" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_cap")
EOF

cat <<'EOF' > "${TMP_PROJ}/native_check.cpp"
#include <iostream>

int main() {
	std::cout << "cpp_ok" << std::endl;
	return 0;
}
EOF

cat <<'EOF' > "${TMP_PROJ}/SConstruct"
env = Environment()
env.Program(target="native_check", source=["native_check.cpp"])
EOF

(
    cd "${TMP_PROJ}"
    gdlint main.gd capture.gd
    gdformat --check main.gd capture.gd

    HEADLESS_OUT="$(godot --headless --path "${TMP_PROJ}" --script main.gd)"
    echo "${HEADLESS_OUT}"
    echo "${HEADLESS_OUT}" | grep -q "smoke_ok"

    CAPTURE_OUT="$(SMOKE_PNG_PATH="${TMP_PNG}" godot-xvfb --path "${TMP_PROJ}" res://capture.tscn)"
    echo "${CAPTURE_OUT}"
    echo "${CAPTURE_OUT}" | grep -q "capture_ok"

    python3 - "${TMP_PNG}" <<'PYEOF'
import os
import struct
import sys

path = sys.argv[1]
if not os.path.isfile(path):
    raise SystemExit(f"ERROR: Screenshot not found: {path}")

size = os.path.getsize(path)
if size < 1024:
    raise SystemExit(f"ERROR: Screenshot too small ({size} bytes): {path}")

with open(path, "rb") as f:
    header = f.read(24)

if len(header) < 24 or not header.startswith(b"\x89PNG\r\n\x1a\n"):
    raise SystemExit("ERROR: Invalid PNG magic header")

if header[12:16] != b"IHDR":
    raise SystemExit("ERROR: Missing IHDR chunk")

width, height = struct.unpack(">II", header[16:24])
if width <= 0 or height <= 0:
    raise SystemExit(f"ERROR: Invalid PNG dimensions {width}x{height}")

print(f"Verified offscreen PNG {width}x{height}, {size} bytes.")
PYEOF

    scons -Q
    ./native_check | grep -q "cpp_ok"
)
