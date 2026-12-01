#!/bin/bash
# Push repo-managed config to the deck: user systemd units (Sunshine). Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
ssh "$H" 'mkdir -p ~/.config/systemd/user'
scp -q systemd/*.service "$H":.config/systemd/user/
ssh "$H" 'systemctl --user daemon-reload && systemctl --user enable --now sunshine.service && systemctl --user is-active sunshine.service'

