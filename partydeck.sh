#!/bin/bash
# Set up PartyDeck on the deck: launcher (installs/updates PartyDeck), the desktop's CoD handlers (Plutonium BO2 ZM/MP, BO1, WaW; BO3 EZZ boiii)
# repointed at the deck's game library, and a "PartyDeck" Steam shortcut (restarts Steam). Safe to rerun.
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
PD=~/.local/share/partydeck

# BO3: this machine's handler and profiles first get the deck-config BO3 mods (JOIN LOCAL PARTY, pause SETTINGS,
# no launch intro); the copies below carry them to the deck
python3 partydeck/bo3/install.py
# BO2: the instances join whichever one starts a match (see partydeck/bo2/install.py)
python3 partydeck/bo2/install.py

ssh "$H" 'mkdir -p ~/.local/bin ~/Applications ~/.local/share/partydeck/handlers /tmp/pd'
# New file renamed over the old: a running launcher (bash reads its script as it goes) keeps the old one
scp -q partydeck/partydeck-launch "$H":.local/bin/partydeck-launch.new
ssh "$H" 'chmod +x ~/.local/bin/partydeck-launch.new && mv ~/.local/bin/partydeck-launch.new ~/.local/bin/partydeck-launch'
scp -q partydeck/fix_handlers.py tools/add_shortcut.py "$H":/tmp/pd/
scp -qr partydeck/grid "$H":/tmp/pd/  # art, named by suffix after the appid

# PartyDeck itself: the launcher installs/updates the SteamOS build from RyanAHayden/partydeck-patched
ssh "$H" '~/.local/bin/partydeck-launch --update'

# Handlers were renamed 2026-12-06: move the deck's old handler and profile save dirs to the new names (no-op after)
ssh "$H" 'cd ~/.local/share/partydeck && for m in "CoD BO1 (Plutonium LAN)=CoD BO1 Zombies" "CoD BO2 Zombies Plutonium=CoD BO2 Zombies" \
  "CoD BO2 MP Plutonium=CoD BO2 MP" "CoD WaW (Plutonium LAN)=CoD WaW Zombies" "BO3=CoD BO3 Zombies"; do o=${m%%=*} n=${m#*=}
  [ -d "handlers/$o" ] && rm -rf "handlers/$o"
  for g in profiles/*/gamesaves; do [ -d "$g/$o" ] && [ ! -e "$g/$n" ] && mv "$g/$o" "$g/$n"; done; done; true'
for h in "CoD BO2 Zombies" "CoD BO2 MP" "CoD BO1 Zombies" "CoD WaW Zombies" "CoD BO3 Zombies"; do
	rsync -a --delete "$PD/handlers/$h" "$H":.local/share/partydeck/handlers/
done
ssh "$H" "test -f ~/.local/share/partydeck/settings.json" || scp -q "$PD/settings.json" "$H":.local/share/partydeck/
# PartyDeck settings (KWin script, gamescope SDL backend, Steam Input pads only) are pinned by partydeck-launch.

# Profiles: seed every desktop profile's Plutonium saves with its own settings, then copy just those saves over
python3 partydeck/profile_saves.py "$PD"
for p in "$PD"/profiles/*/; do
	p=$(basename "$p"); [[ $p == .* ]] && continue
	# the skeleton PartyDeck's create_profile makes (it skips profiles whose dir exists; bwrap needs windata)
	ssh "$H" "cd .local/share/partydeck/profiles && mkdir -p '$p/gamesaves' '$p/windata/AppData/Local/Temp' '$p/windata/AppData/LocalLow' \
		'$p/windata/AppData/Roaming' '$p/windata/Documents' '$p/windata/Saved Games' '$p/windata/Desktop' '$p/home/.local/share' \
		'$p/home/.config' '$p/steam/settings' && { test -f '$p/steam/settings/configs.user.ini' || printf '[user::general]\\naccount_name=%s' '$p' > '$p/steam/settings/configs.user.ini'; }"
	for h in "CoD BO2 Zombies" "CoD BO2 MP" "CoD BO1 Zombies" "CoD WaW Zombies" "CoD BO3 Zombies"; do
		[ -d "$PD/profiles/$p/gamesaves/$h" ] && rsync -a --ignore-existing --exclude 'console*.log' --exclude 'games_*.log' \
			"$PD/profiles/$p/gamesaves/$h" "$H:.local/share/partydeck/profiles/$p/gamesaves/"
	done
	# BO3 (EZZ boiii, in the handler's overlay so Steam's own BO3 stays stock): its data, and the launcher settings
	# (skip intros) and graphics that the --ignore-existing copy above wouldn't update
	b="$PD/profiles/$p/windata/AppData/Local/boiii/data"
	[ -d "$b" ] && ssh "$H" "mkdir -p '.local/share/partydeck/profiles/$p/windata/AppData/Local/boiii' '.local/share/partydeck/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players'" &&
		rsync -a --delete "$b" "$H:.local/share/partydeck/profiles/$p/windata/AppData/Local/boiii/"
	b="$PD/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players"
	[ -f "$b/properties.json" ] && rsync -a "$b/properties.json" "$H:.local/share/partydeck/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players/"
	# graphics light enough for several at once (partydeck/bo3/install.py)
	[ -f "$b/config.ini" ] && rsync -a "$b/config.ini" "$H:.local/share/partydeck/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players/"
	# LAN list = the local instances' ports (EZZ gives each the first free one from 27017), so joining another
	# instance is Server Browser > LAN on the controller
	[ -f "$b/user/lan_servers.txt" ] && ssh "$H" "mkdir -p '.local/share/partydeck/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players/user'" &&
		rsync -a "$b/user/lan_servers.txt" "$H:.local/share/partydeck/profiles/$p/gamesaves/CoD BO3 Zombies/boiii_players/user/"
done

# BO1/BO2 profile main/ dirs made before the handlers had one hide the join defaults (see partydeck/bo2/install.py)
ssh "$H" 'for m in ~/.local/share/partydeck/profiles/*/gamesaves/{"CoD BO1 Zombies"/Plutonium/storage/t5,"CoD BO2 Zombies"/plutonium/storage/t6,"CoD BO2 MP"/plutonium/storage/t6}/main; do
  [ -d "$m" ] && { setfattr -x user.fuseoverlayfs.opaque "$m" 2>/dev/null; rm -f "$m/.wh..wh..opq"; }; done; true'

# game library = the one holding BO2 (SD card)
ssh "$H" 'lib=$(dirname "$(dirname "$(dirname "$(ls -d /run/media/deck/*/steamapps/common/"Call of Duty Black Ops II" ~/.local/share/Steam/steamapps/common/"Call of Duty Black Ops II" 2>/dev/null | head -1)")")")
  python3 /tmp/pd/fix_handlers.py "$lib"'

# EZZ won't start without a Windows Steam client in the prefix ("Steam must be installed"): the desktop's prefixes
# have one, the deck's PartyDeck-made ones only an empty Steam dir. Copy the files it checks/loads into each.
F="$PD/prefixes/1/drive_c/Program Files (x86)/Steam"
for n in $(ssh "$H" 'ls ~/.local/share/partydeck/prefixes/ 2>/dev/null'); do
	ssh "$H" "test -d '.local/share/partydeck/prefixes/$n/drive_c'" &&
		rsync -a --mkpath "$F"/{steam.exe,steamclient64.dll,steamclient.dll,tier0_s64.dll,vstdlib_s64.dll} \
			"$H:.local/share/partydeck/prefixes/$n/drive_c/Program Files (x86)/Steam/"
done

# Steam shortcut: Steam rewrites shortcuts.vdf on exit, so add it to a copy and swap it in once steam exits
ssh "$H" 'cat > /tmp/pd/shortcut.sh' <<'SH'
set -e
v=$(ls -t ~/.local/share/Steam/userdata/*/config/shortcuts.vdf | head -1); g=$(dirname "$v")/grid
cp "$v" "$v.bak-partydeck"
out=$(python3 /tmp/pd/add_shortcut.py "$v" /tmp/pd/shortcuts.vdf PartyDeck "$HOME/.local/bin/partydeck-launch" "$HOME/Applications" "$g" "--kwin --fullscreen")
echo "$out"
aid=${out##* }; mkdir -p "$g"; for f in /tmp/pd/grid/* /tmp/pd/grid/.png; do cp -n "$f" "$g/$aid$(basename "$f")"; done
case $out in exists*) exit 0;; esac
~/.local/share/Steam/steam.sh -shutdown >/dev/null 2>&1 &
for i in $(seq 120); do pgrep -x steam >/dev/null || break; sleep 0.5; done
cp /tmp/pd/shortcuts.vdf "$v"
echo swapped
SH
ssh "$H" 'bash /tmp/pd/shortcut.sh'
