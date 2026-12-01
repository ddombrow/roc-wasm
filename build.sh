#!/bin/sh
set -e
cd "$(dirname "$0")"
zig build-obj platform/host.zig -target wasm32-freestanding -O ReleaseSmall -fPIC \
  -ffunction-sections -fdata-sections -femit-bin=platform/targets/wasm32/host.wasm
roc build --target=wasm32 --output=hello.wasm main.roc
