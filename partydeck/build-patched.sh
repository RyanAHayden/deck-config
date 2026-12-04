#!/bin/bash
# Rebuild a PartyDeck release AppImage with auto-profile.patch (new players get the next unused saved profile
# instead of a random guest). Only the main binary changes: build it from the release's source, swap it into the
# extracted AppImage, repack the DwarFS payload behind the same runtime.
#   build-patched.sh <official.AppImage> [out.AppImage]      (default out: ~/Applications/partydeck.AppImage)
# Needs cargo, git, gh. The AppImage bundles its own glibc, so a desktop build runs on the Deck.
set -euo pipefail
in=$(realpath "$1"); out=$(realpath -m "${2:-$HOME/Applications/partydeck.AppImage}")
patch=$(realpath "$(dirname "$0")/auto-profile.patch")
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; cd "$w"

ver=$(basename "$in" | grep -o 'v[0-9][0-9.]*\(-[a-z]\)\?' | head -1)
[ -n "$ver" ] || { echo "name the release file like partydeck-v0.8.7-f-....AppImage (the version picks the source tag)" >&2; exit 1; }
echo "release $ver"
git clone -q --depth 1 --branch "$ver" https://github.com/partydeck/partydeck src
git -C src apply "$patch"
cargo build --release --manifest-path src/Cargo.toml

"$in" --appimage-extract >/dev/null
root=AppDir  # (squashfs-root is a link to it)
rm -f "$root/shared/bin/partydeck"
strip -o "$root/shared/bin/partydeck" src/target/release/partydeck

mk=$(gh api repos/mhx/dwarfs/releases/latest --jq '.assets[].browser_download_url' | grep -E 'dwarfs-universal-.*-Linux-x86_64$' | grep -v -E 'clang|upx' | head -1)
curl -fsSL -o dwarfs-universal "$mk"; chmod +x dwarfs-universal  # picks its tool from argv0: keep this name
./dwarfs-universal --tool=mkdwarfs -i "$root" -o payload.dwarfs -l7 --log-level=warn
head -c "$("$in" --appimage-offset)" "$in" > new.AppImage
cat payload.dwarfs >> new.AppImage; chmod +x new.AppImage
mv new.AppImage "$out"
echo "wrote $out"
