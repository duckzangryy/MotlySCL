#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$(sed -n 's/^version = "\([^"]*\)"/\1/p' desktop/Cargo.toml | head -n 1)
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
chmod 755 "$root"
mkdir -p "$root/usr/bin" "$root/usr/share/applications" "$root/usr/share/icons/hicolor/256x256/apps" "$root/usr/share/doc/motly-scl" dist
install -m 755 "${MOTLY_BINARY:-desktop/target/release/motly-scl}" "$root/usr/bin/motly-scl"
install -m 644 packaging/linux/motly-scl.desktop "$root/usr/share/applications/"
install -m 644 desktop/assets/icon.png "$root/usr/share/icons/hicolor/256x256/apps/motly-scl.png"
install -m 644 LICENSE THIRD_PARTY_NOTICES.md "$root/usr/share/doc/motly-scl/"
for format in deb rpm; do
  if [[ $format == deb ]]; then
    dependencies=(-d libasound2 -d libgcc-s1 -d libc6 -d libx11-6 -d libxkbcommon0 -d libwayland-client0)
  else
    dependencies=(-d alsa-lib -d libgcc -d glibc -d libX11 -d libxkbcommon -d wayland-libs-client)
  fi
  fpm -f -s dir -t "$format" -n motly-scl -v "$version" --architecture amd64 \
    --description 'Native SoundCloud desktop player' --license GPL-3.0 \
    --url https://github.com/duckzangryy/MotlySCL --maintainer 'MotlySCL contributors' \
    "${dependencies[@]}" \
    -p "dist/motly-scl-${version}-ARCH.${format}" -C "$root" .
done
# linuxdeploy collects dynamic library dependencies and creates the AppRun launcher.
ARCH=x86_64 LDAI_OUTPUT="$(pwd)/dist/motly-scl-${version}-x86_64.AppImage" \
  "$LINUXDEPLOY" --appdir "$root" --executable "$root/usr/bin/motly-scl" \
  --desktop-file packaging/linux/motly-scl.desktop --icon-file "$root/usr/share/icons/hicolor/256x256/apps/motly-scl.png" --output appimage
