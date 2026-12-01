#!/bin/bash
# Snapshot the deck's setup into state/ (read-only on the deck). Commit the diff afterwards.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
U=/home/deck/.local/share/Steam/userdata/STEAM_ID/config
ssh "$H" "cat $U/shortcuts.vdf" | python3 tools/shortcuts.py > state/shortcuts.json
ssh "$H" 'flatpak list --app --columns=application,installation' | sort > state/flatpaks.txt
ssh "$H" 'ls -1 ~/Applications' > state/applications.txt
ssh "$H" 'systemctl --user list-unit-files --state=enabled --no-legend' | awk '{print $1}' | sort > state/user-units-enabled.txt
ssh "$H" 'sed -n "/CompatToolMapping/,/^\t\t\t\t}/p" ~/.local/share/Steam/config/config.vdf' > state/compat-tools.vdf
ssh "$H" 'cat ~/.var/app/org.libretro.RetroArch/config/retroarch/retroarch.cfg' > state/retroarch.cfg
git status --short state/
