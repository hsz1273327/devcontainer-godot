#!/usr/bin/env bash
set -euo pipefail

EXPECTED_GODOT_VERSION="${EXPECTED_GODOT_VERSION:-4.7.2}"
EXPECTED_VARIANT="${EXPECTED_VARIANT:-${GODOT_VARIANT:-standard}}"

echo "--> Checking Godot CLI and gdtoolkit versions"
GODOT_VER_OUT="$(godot --version)"
echo "godot --version: ${GODOT_VER_OUT}"
if [[ "${GODOT_VER_OUT}" != "${EXPECTED_GODOT_VERSION}"* ]]; then
    echo "ERROR: Expected Godot version ${EXPECTED_GODOT_VERSION}, got: ${GODOT_VER_OUT}" >&2
    exit 1
fi

godot4 --version
gdlint --version
gdformat --version
gdparse --version || true

echo "--> Checking /usr/local/bin path isolation for Godot tools"
for tool in godot godot4 gdlint gdformat gdparse gdradon; do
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

echo "--> Verifying headless Godot script execution, gdlint, gdformat, and C++ build"
TMP_PROJ="$(mktemp -d)"
trap 'rm -rf "${TMP_PROJ}"' EXIT

cat <<'EOF' > "${TMP_PROJ}/project.godot"
config_version=5

[application]
config/name="SmokeTest"
EOF

cat <<'EOF' > "${TMP_PROJ}/main.gd"
extends SceneTree


func _init() -> void:
	print("smoke_ok")
	quit()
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
    gdlint main.gd
    gdformat --check main.gd
    GODOT_OUT="$(godot --headless --path "${TMP_PROJ}" --script main.gd)"
    echo "${GODOT_OUT}"
    echo "${GODOT_OUT}" | grep -q "smoke_ok"
    scons -Q
    ./native_check | grep -q "cpp_ok"
)
