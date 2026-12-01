#!/bin/bash
# Push repo-managed config to the deck: user systemd units (Sunshine). Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
ssh "$H" 'mkdir -p ~/.config/systemd/user'
scp -q systemd/*.service "$H":.config/systemd/user/
ssh "$H" 'systemctl --user daemon-reload && systemctl --user enable --now sunshine.service && systemctl --user is-active sunshine.service'

# Millennium themes (see millennium.sh). First run seeds the desktop's theme config (active theme + options);
# after that the deck keeps its own, since Millennium rewrites it from the in-app settings.
scp -q millennium.sh "$H":/tmp/millennium.sh
ssh "$H" 'bash /tmp/millennium.sh && rm /tmp/millennium.sh'
cfg=~/dotfiles/.config/millennium/config.json
if [ -f "$cfg" ] && ! ssh "$H" test -f .config/millennium/config.json; then
  ssh "$H" 'mkdir -p ~/.config/millennium'
  scp -q "$cfg" "$H":.config/millennium/config.json
fi
