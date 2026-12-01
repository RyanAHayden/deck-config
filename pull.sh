#!/bin/bash
# Snapshot the deck's setup into state/ (read-only on the deck). state/ is local only (gitignored).
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
# STEAM_ID=<your 32-bit Steam account id>; unset = the deck's most recently used userdata folder
STEAM_ID=${STEAM_ID:-$(ssh "$H" 'ls -t ~/.local/share/Steam/userdata | head -1')}
U=/home/deck/.local/share/Steam/userdata/$STEAM_ID/config
mkdir -p state
ssh "$H" "cat $U/shortcuts.vdf" | python3 tools/shortcuts.py > state/shortcuts.json
ssh "$H" 'flatpak list --app --columns=application,installation' | sort > state/flatpaks.txt
ssh "$H" 'ls -1 ~/Applications' > state/applications.txt
ssh "$H" 'systemctl --user list-unit-files --state=enabled --no-legend' | awk '{print $1}' | sort > state/user-units-enabled.txt
ssh "$H" 'sed -n "/CompatToolMapping/,/^\t\t\t\t}/p" ~/.local/share/Steam/config/config.vdf' > state/compat-tools.vdf
ssh "$H" 'cat ~/.var/app/org.libretro.RetroArch/config/retroarch/retroarch.cfg' > state/retroarch.cfg
ls -l state/
