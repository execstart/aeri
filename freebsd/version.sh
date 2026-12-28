#!/usr/bin/env bash
# Decides what to build, as key=value lines for $GITHUB_OUTPUT.
# usage: version.sh [<Aeri version>]   (default: Aeri's newest stable tag)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
upstream=${UPSTREAM:-https://github.com/grapedjuice/aeri.git}

version=${1:-}; version=${version#v}
refs=$(git ls-remote --tags "$upstream")
if [ -z "$version" ]; then
    # Only plain x.y.z tags: nightlies and other prereleases are never picked.
    version=$(sed -nE 's|.*refs/tags/v([0-9]+\.[0-9]+\.[0-9]+)$|\1|p' <<<"$refs" | sort -V | tail -n 1)
fi
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "not a stable version: '$version'" >&2; exit 1; }

# The commit behind the tag: the ^{} line for an annotated tag, else the tag itself.
commit=$(awk -v t="refs/tags/v$version" '$2 == t {plain=$1} $2 == t "^{}" {peeled=$1} END {print peeled ? peeled : plain}' <<<"$refs")
[ -n "$commit" ] || { echo "Aeri has no tag v$version" >&2; exit 1; }

revision=$(awk -v v="$version" '$1 == v {print $2}' "$here/revisions")
[[ $revision =~ ^[0-9]*$ ]] || { echo "bad revision for $version: '$revision'" >&2; exit 1; }
pkgversion=$version${revision:+_$revision}

echo "version=$version"
echo "commit=$commit"
echo "pkgversion=$pkgversion"
echo "tag=freebsd-$pkgversion"
