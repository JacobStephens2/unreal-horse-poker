#!/usr/bin/env bash
# Builds the browser version into Archive/Wasm, a folder of plain files for any
# web server that sends the headers in Archive/Wasm/_headers.
#
#   WASM_EMSDK_ROOT=<emsdk folder> ./build_web.sh [Shipping|Development]
#
# Needs Unreal 5.9 with its web module, and Emscripten 6.0.10:
#   git clone https://github.com/emscripten-core/emsdk && cd emsdk
#   ./emsdk install 6.0.10 && ./emsdk activate 6.0.10
#
# UE  Unreal Engine folder (default: the Epic Games Launcher's 5.9)
set -euo pipefail
cd "$(dirname "$0")"
UE="${UE:-/Users/Shared/Epic Games/UE_5.9}"
: "${WASM_EMSDK_ROOT:?set this to the folder of Emscripten 6.0.10}"
export WASM_EMSDK_ROOT
CONFIG="${1:-Shipping}"

python3 Build/Wasm/make_page.py "$UE/Engine" "$PWD"

rm -rf Archive/Wasm Archive/Wasm-Debug Saved/Web

uat() {
  "$UE/Engine/Build/BatchFiles/RunUAT.command" BuildCookRun -project="$PWD/CardGame.uproject" \
    -platform=Wasm -clientconfig="$CONFIG" -stage -pak -iostore -package -unattended -utf8output \
    -AdditionalCookerOptions="-unattended -nopause -nosplash -nullrhi" "$@"
}
# Computers and phones need textures in different formats. Build the game once,
# pack it for each, then join the two. A player only downloads the set they need.
# Compressing is slow, so leave it to the last step.
uat -build -cook -WasmNoBrotli -stagingdirectory="$PWD/Saved/Web/Bc"
uat -skipbuild -cook -cookflavor=ASTC -WasmNoBrotli -stagingdirectory="$PWD/Saved/Web/Astc"
uat -skipbuild -skipcook -stagingdirectory="$PWD/Saved/Web/Bc" \
  -WasmAddTextureSet="$PWD/Saved/Web/Astc/Wasm_ASTC" -archive -archivedirectory="$PWD/Archive"
