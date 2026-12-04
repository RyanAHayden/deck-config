#!/bin/bash
# Set up PartyDeck on the deck: AppImage + launcher, the desktop's Plutonium handlers (BO2 ZM/MP, BO1, WaW)
# repointed at the deck's game library, and a "PartyDeck" Steam shortcut (restarts Steam). Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
PD=~/.local/share/partydeck

ssh "$H" 'mkdir -p ~/.local/bin ~/Applications ~/.local/share/partydeck/handlers /tmp/pd'
scp -q partydeck/partydeck-launch "$H":.local/bin/
scp -q partydeck/fix_handlers.py tools/add_shortcut.py "$H":/tmp/pd/

# AppImage: latest release, only if missing (PartyDeck itself says when there's an update)
ssh "$H" 'test -x ~/Applications/partydeck.AppImage || {
  url=$(curl -fsS https://api.github.com/repos/partydeck/partydeck/releases/latest | grep -o "https://[^\"]*anylinux-x86_64.AppImage" | head -1)
  curl -fL -o ~/Applications/partydeck.AppImage "$url" && chmod +x ~/Applications/partydeck.AppImage; }'

for h in "CoD BO2 Zombies Plutonium" "CoD BO2 MP Plutonium" "CoD BO1 (Plutonium LAN)" "CoD WaW (Plutonium LAN)"; do
	rsync -a --delete "$PD/handlers/$h" "$H":.local/share/partydeck/handlers/
done
ssh "$H" "test -f ~/.local/share/partydeck/settings.json" || scp -q "$PD/settings.json" "$H":.local/share/partydeck/
# The desktop saves enable_kwin_script=false (not Plasma); Gaming Mode needs it on to tile the game windows.
# gamescope's default Wayland backend keeps unmapping its window under the nested KWin while BO2 runs (the
# game then stays hidden behind "Launching..."); the SDL backend shows it.
# Gaming Mode wraps every pad in a Steam Input pad (the Deck's own controls exist only that way): list only those.
ssh "$H" 'sed -i -e "s/\"enable_kwin_script\": false/\"enable_kwin_script\": true/" -e "s/\"gamescope_sdl_backend\": false/\"gamescope_sdl_backend\": true/" -e "s/\"pad_filter_type\": \"[A-Za-z]*\"/\"pad_filter_type\": \"OnlySteamInput\"/" ~/.local/share/partydeck/settings.json'

# Profiles: seed every desktop profile's Plutonium saves with its own settings, then copy just those saves over
python3 partydeck/profile_saves.py "$PD"
for p in "$PD"/profiles/*/; do
	p=$(basename "$p"); [[ $p == .* ]] && continue
	# the skeleton PartyDeck's create_profile makes (it skips profiles whose dir exists; bwrap needs windata)
	ssh "$H" "cd .local/share/partydeck/profiles && mkdir -p '$p/gamesaves' '$p/windata/AppData/Local/Temp' '$p/windata/AppData/LocalLow' \
		'$p/windata/AppData/Roaming' '$p/windata/Documents' '$p/windata/Saved Games' '$p/windata/Desktop' '$p/home/.local/share' \
		'$p/home/.config' '$p/steam/settings' && { test -f '$p/steam/settings/configs.user.ini' || printf '[user::general]\\naccount_name=%s' '$p' > '$p/steam/settings/configs.user.ini'; }"
	for h in "CoD BO2 Zombies Plutonium" "CoD BO2 MP Plutonium" "CoD BO1 (Plutonium LAN)" "CoD WaW (Plutonium LAN)"; do
		[ -d "$PD/profiles/$p/gamesaves/$h" ] && rsync -a --ignore-existing --exclude 'console*.log' --exclude 'games_*.log' \
			"$PD/profiles/$p/gamesaves/$h" "$H:.local/share/partydeck/profiles/$p/gamesaves/"
	done
done

# game library = the one holding BO2 (SD card)
ssh "$H" 'lib=$(dirname "$(dirname "$(dirname "$(ls -d /run/media/deck/*/steamapps/common/"Call of Duty Black Ops II" ~/.local/share/Steam/steamapps/common/"Call of Duty Black Ops II" 2>/dev/null | head -1)")")")
  python3 /tmp/pd/fix_handlers.py "$lib"'

# Steam shortcut: Steam rewrites shortcuts.vdf on exit, so add it to a copy and swap it in once steam exits
ssh "$H" 'cat > /tmp/pd/shortcut.sh' <<'SH'
set -e
v=$(ls -t ~/.local/share/Steam/userdata/*/config/shortcuts.vdf | head -1); g=$(dirname "$v")/grid
cp "$v" "$v.bak-partydeck"
out=$(python3 /tmp/pd/add_shortcut.py "$v" /tmp/pd/shortcuts.vdf PartyDeck "$HOME/.local/bin/partydeck-launch" "$HOME/Applications" "$g" "--kwin --fullscreen")
echo "$out"
case $out in exists*) exit 0;; esac
~/.local/share/Steam/steam.sh -shutdown >/dev/null 2>&1 &
for i in $(seq 120); do pgrep -x steam >/dev/null || break; sleep 0.5; done
cp /tmp/pd/shortcuts.vdf "$v"
echo swapped
SH
ssh "$H" 'bash /tmp/pd/shortcut.sh'
