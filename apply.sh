#!/bin/bash
# Push repo-managed config to the deck: user systemd units (Sunshine, Decky's Steam flag). Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
ssh "$H" 'mkdir -p ~/.config/systemd/user/steam-launcher.service.d'
scp -q systemd/*.service "$H":.config/systemd/user/
scp -q systemd/steam-launcher.service.d/*.conf "$H":.config/systemd/user/steam-launcher.service.d/  # from Steam's next start
ssh "$H" 'systemctl --user daemon-reload && systemctl --user enable --now sunshine.service && systemctl --user is-active sunshine.service'

