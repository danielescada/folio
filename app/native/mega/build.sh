#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export CGO_ENABLED=1 GOTOOLCHAIN=local
out="$1"
build_mega() {
    mkdir -p "$1"
    go build -mod=vendor -buildvcs=false -trimpath -buildmode=c-shared -ldflags="-s -w" -o "$1/libfolio_mega.so" .
}
if [ "$#" -eq 1 ]; then
    build_mega "$out"
else
    export GOOS=android
    bin="$2/toolchains/llvm/prebuilt/linux-x86_64/bin"
    export CGO_LDFLAGS="-Wl,-z,max-page-size=16384"
    GOARCH=arm64 CC="$bin/aarch64-linux-android26-clang" build_mega "$out/arm64-v8a"
    GOARCH=arm GOARM=7 CC="$bin/armv7a-linux-androideabi26-clang" build_mega "$out/armeabi-v7a"
    GOARCH=amd64 CC="$bin/x86_64-linux-android26-clang" build_mega "$out/x86_64"
fi
