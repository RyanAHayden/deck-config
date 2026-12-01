#!/bin/bash
# Runs ON the deck (apply.sh copies it over): Millennium Steam themes without touching SteamOS's read-only /usr.
# Libraries go in ~/.local/lib/millennium. The x64 bootstrap finds libmillennium_hhx64.so beside itself, but the
# main library only via MILLENNIUM_RUNTIME_PATH_X64 (else /usr/lib/millennium), set in environment.d for both
# Gaming Mode (steam-launcher.service) and Desktop. A drop-in relinks before every Gaming Mode Steam start,
# because Steam updates can drop the libXtst.so.6 links. Safe to rerun; VERSION=… to change release.
set -euo pipefail
VERSION=${VERSION:-3.7.0-beta.2}  # ponytail: pinned to match the desktop's AUR build; bump both together
LIB=~/.local/lib/millennium
STEAM=~/.local/share/Steam

if [ "$(cat "$LIB/.version" 2>/dev/null)" != "$VERSION" ]; then
  tmp=$(mktemp -d)
  base="https://github.com/SteamClientHomebrew/Millennium/releases/download/v$VERSION/millennium-v$VERSION-linux-x86_64"
  curl -fsSL -o "$tmp/millennium-v$VERSION-linux-x86_64.tar.gz" "$base.tar.gz"
  (cd "$tmp" && curl -fsSL "$base.sha256" | sha256sum -c --status)
  mkdir -p "$LIB"
  tar xzf "$tmp"/*.tar.gz -C "$tmp"
  cp "$tmp"/usr/lib/millennium/* "$LIB/"
  chmod +x "$LIB"/libmillennium_pvs64 "$LIB"/libmillennium_luavm_*  # the tarball ships them non-executable
  echo "$VERSION" > "$LIB/.version"
  rm -rf "$tmp"
fi

# Same links as Millennium's install.sh, pointed at $LIB (home is visible inside the steamrt64 container)
link='mkdir -p %h/.local/share/Steam/steamrt64 %h/.local/share/Steam/ubuntu12_64 &&
ln -sf %h/.local/lib/millennium/libmillennium_bootstrap_x64.so %h/.local/share/Steam/steamrt64/libXtst.so.6 &&
ln -sf %h/.local/lib/millennium/libmillennium_bootstrap_hhx64.so %h/.local/share/Steam/ubuntu12_64/libXtst.so.6 &&
ln -sf %h/.local/lib/millennium/libmillennium_hhx64.so %h/.local/share/Steam/ubuntu12_64/libmillennium_hhx64.so'
sh -c "${link//%h/$HOME}"

mkdir -p ~/.config/environment.d ~/.config/systemd/user/steam-launcher.service.d
echo "MILLENNIUM_RUNTIME_PATH_X64=$LIB/libmillennium_x64.so" > ~/.config/environment.d/millennium.conf
printf '[Service]\nExecStartPre=/bin/sh -c "%s"\n' "$(echo "$link" | tr '\n' ' ')" \
  > ~/.config/systemd/user/steam-launcher.service.d/millennium.conf
systemctl --user set-environment "MILLENNIUM_RUNTIME_PATH_X64=$LIB/libmillennium_x64.so"
systemctl --user daemon-reload

# ponytail: same list as ~/dotfiles/setup.sh; Millennium updates the clones itself
mkdir -p "$STEAM/millennium/themes"
for repo in SaiyajinK/Minimal-Dark-for-Steam; do
  [ -d "$STEAM/millennium/themes/${repo#*/}" ] || git clone -q --depth 1 "https://github.com/$repo" "$STEAM/millennium/themes/${repo#*/}"
done
echo "millennium $VERSION ready; restart Steam to load it"
