#!/bin/sh
# Turns the compiled Aeri binary into a FreeBSD package.
# usage: make-pkg.sh <source dir> <binary dir> <output dir>
set -eu
SRC=$(realpath "$1"); BIN=$(realpath "$2"); mkdir -p "$3"; OUT=$(realpath "$3")
PKG=${PKG:-pkg}
VERSION=${VERSION:-$(sed -n 's/^version = "\(.*\)"/\1/p' "$SRC/Cargo.toml" | head -n 1)_${REVISION:-1}}
ABI=${ABI:-$($PKG config ABI)}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

# "name: {origin, version}" for each package name given: as installed, else as the repository has it
deps() {
    for name in "$@"; do
        line=
        if [ -n "${DEPS_FILE:-}" ]; then line=$(grep "^  $name:" "$DEPS_FILE" || true)
        else
            for query in query rquery; do
                [ -n "$line" ] || line=$($PKG $query '  %n: {origin: "%o", version: "%v"}' "$name" 2>/dev/null | head -n 1 || true)
            done
        fi
        [ -n "$line" ] || { echo "unknown dependency: $name" >&2; exit 1; }
        printf '%s\n' "$line"
    done
}

root=$W/root; local=$root/usr/local; lic=$local/share/licenses/aeri-$VERSION
mkdir -p "$local/bin" "$local/share/applications" "$local/share/icons/hicolor/256x256/apps" "$lic"
install -m 755 "$BIN/ytm-rs" "$local/bin/ytm-rs"
ln -s ytm-rs "$local/bin/aeri"
install -m 644 "$SRC/linux/ytm-rs.desktop" "$local/share/applications/ytm-rs.desktop"
install -m 644 "$SRC/assets/icon/icon.png" "$local/share/icons/hicolor/256x256/apps/ytm-rs.png"
install -m 644 "$SRC/LICENSE" "$lic/GPLv3"
install -m 644 "$SRC/linux/LICENSE-openssl.txt" "$lic/OpenSSL"

list=$(deps alsa-lib alsa-plugins ca_root_nss dbus desktop-file-utils gstreamer1-plugins-good gtk3 \
    libX11 libXcursor libXi libXrandr libglvnd libxkbcommon mesa-dri node python3 wayland webkit2-gtk_41)
cat > "$W/+MANIFEST" <<EOF
name: aeri
version: "$VERSION"
origin: multimedia/aeri
comment: "Native YouTube Music client"
desc: "Aeri is a fast, native YouTube Music client written in Rust. It used to be called ytm-rs, which is still the name of its command."
maintainer: "local@localhost"
www: "https://github.com/grapedjuice/aeri"
abi: "$ABI"
prefix: /usr/local
categories: [multimedia, audio]
licenselogic: single
licenses: [GPLv3]
deps: {
$list
}
EOF
(cd "$root" && find . \( -type f -o -type l \) | sed 's|^\.||' | sort) > "$W/plist"
$PKG create -M "$W/+MANIFEST" -r "$root" -p "$W/plist" -o "$OUT"
ls -l "$OUT"
