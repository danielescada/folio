#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p releases
stage=$(mktemp -d releases/.appimage-XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT
app="$stage/AppDir"
mkdir -p "$app/usr/share/icons/hicolor/scalable/apps"
cp -a app/build/linux/x64/release/bundle/. "$app/usr/"
cp LICENSE "$app/usr/"
cp app/linux/appimage/org.folio.writer.svg "$app/usr/share/icons/hicolor/scalable/apps/"
cp app/linux/appimage/{AppRun,org.folio.writer.desktop,org.folio.writer.svg} "$app/"
chmod 755 "$app" "$app/AppRun"
rsvg-convert "$app/org.folio.writer.svg" > "$app/org.folio.writer.png"
version=$(awk '/^version:/ {print $2; exit}' app/pubspec.yaml)
export VERSION="${version%%+*}"
ARCH=x86_64 "${APPIMAGETOOL:-appimagetool}" -n --runtime-file "${APPIMAGE_RUNTIME:?}" "$app" "$stage/Folio-x86_64.AppImage"
mv -f "$stage/Folio-x86_64.AppImage" releases/Folio-x86_64.AppImage
