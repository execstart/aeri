#!/usr/bin/env bash
# Puts Aeri's source at a commit into a new folder and applies the FreeBSD port.
# usage: source.sh <version> <commit> <new folder>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
version=$1 commit=$2 out=$3
upstream=${UPSTREAM:-https://github.com/grapedjuice/aeri.git}

git init -q "$out"
cd "$out"
git fetch -q --depth 1 "$upstream" "$commit"
git checkout -q --detach FETCH_HEAD
[ "$(git rev-parse HEAD)" = "$commit" ]
has=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
[ "$has" = "$version" ] || { echo "::error::the tag says $version, Cargo.toml says $has"; exit 1; }

# The three libraries the port changes, as published. egui's two must be the version that
# this Aeri uses, or the patched copy would silently be ignored.
dl=$(mktemp -d); trap 'rm -rf "$dl"' EXIT
while read -r _ file; do
    crate=${file%.crate} name=${crate%-*} ver=${crate##*-}
    curl -sfL --retry 3 -o "$dl/$file" "https://static.crates.io/crates/$name/$file"
    if [ "$name" != pulseaudio ] && ! grep -qx "version = \"$ver\"" < <(grep -A1 -x "name = \"$name\"" Cargo.lock); then
        echo "::error::Aeri $version no longer uses $name $ver: the port needs that library's new version"; exit 1
    fi
done < "$here/crates.sha256"
(cd "$dl" && sha256sum --quiet -c "$here/crates.sha256")
while read -r _ file; do
    crate=${file%.crate}
    tar -xzf "$dl/$file" -C vendor
    mv "vendor/$crate" "vendor/${crate%-*}"
done < "$here/crates.sha256"

git apply "$here/aeri-freebsd.patch" || { echo "::error::the FreeBSD patch doesn't fit Aeri $version any more and needs an update"; exit 1; }

# The crates only FreeBSD needs. When Aeri's lock file has changed, cargo adds them again and
# leaves every version Aeri has locked as it is.
if git apply "$here/cargo-lock.patch" 2>/dev/null; then
    echo "Cargo.lock: patched"
else
    cp Cargo.lock "$dl/before"
    cargo fetch --target x86_64-unknown-freebsd
    echo "::notice::cargo-lock.patch doesn't fit Aeri $version; cargo added FreeBSD's crates instead"
    diff -U1 "$dl/before" Cargo.lock || true
fi
cargo fetch --locked --target x86_64-unknown-freebsd
