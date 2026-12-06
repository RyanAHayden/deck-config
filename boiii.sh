#!/bin/bash
# "BO3 (boiii)" Steam shortcut running EZZ boiii (the PartyDeck BO3 handler's copy) in BO3's own Proton prefix,
# on this machine and the deck. Restarts Steam on each. Safe to rerun. Usage: ./boiii.sh [local|deck|both]
set -euo pipefail
cd "$(dirname "$0")"
H=${DECK:-deck}
HD=~/.local/share/partydeck/handlers/"CoD BO3 Zombies"
SRC=~/.local/share/partydeck/prefixes/1/drive_c/"Program Files (x86)"/Steam  # Windows Steam files EZZ checks for
S=/tmp/boiii-setup
rm -rf $S && mkdir -p $S/steam
cp "$HD/overlay/boiii.exe" tools/add_shortcut.py $S/
cp -r "$HD/profile_copy_windata/AppData/Local/boiii" $S/
cp "$SRC"/{tier0_s64.dll,vstdlib_s64.dll} $S/steam/

cat > $S/run.sh <<'SH'
set -euo pipefail
S=/tmp/boiii-setup ST=~/.local/share/Steam
G=$ST/steamapps/common/"Call of Duty Black Ops III"
PFX=$ST/steamapps/compatdata/311210/pfx
[ -f "$G/BlackOps3.exe" ] || { echo "no BO3 at $G"; exit 1; }
[ -d "$PFX" ] || { echo "start BO3 from Steam once to make its prefix"; exit 1; }
# old X Labs boiii.exe (dead updater) kept aside
[ -f "$G/boiii.exe" ] && ! cmp -s "$G/boiii.exe" $S/boiii.exe && mv -n "$G/boiii.exe" "$G/boiii.exe.xlabs"
cp $S/boiii.exe "$G/boiii.exe"
# files only (not steam.exe/steamclient*: Proton manages those) so Steam's own BO3 is unaffected
cp -n $S/steam/* "$PFX/drive_c/Program Files (x86)/Steam/"
L=$PFX/drive_c/users/steamuser/AppData/Local
[ -d "$L/boiii/data" ] && [ ! -e "$L/boiii.xlabs-bak" ] && cp -a "$L/boiii" "$L/boiii.xlabs-bak"
mkdir -p "$L/boiii" && cp -r $S/boiii/. "$L/boiii/"

v=$(ls -t $ST/userdata/*/config/shortcuts.vdf | head -1); g=$(dirname "$v")/grid; c=$ST/config/config.vdf
out=$(python3 $S/add_shortcut.py "$v" $S/shortcuts.vdf "BO3 (boiii)" "$G/boiii.exe" "$G" "$g" \
  "STEAM_COMPAT_DATA_PATH=$ST/steamapps/compatdata/311210 %command% -noupdate")
echo "$out"; aid=${out##* }
lc=$ST/appcache/librarycache/311210; mkdir -p "$g"
cp -n $lc/library_600x900.jpg "$g/${aid}p.jpg"; cp -n $lc/library_hero.jpg "$g/${aid}_hero.jpg"
cp -n $lc/logo.png "$g/${aid}_logo.png"; cp -n $lc/header.jpg "$g/${aid}.jpg"; cp -n $lc/logo.png "$g/${aid}_icon.png"
python3 - "$c" $S/config.vdf "$aid" <<'PY'
import sys
src, dst, aid = sys.argv[1:]
t = open(src).read()
if f'\t"{aid}"\n' not in t.split('"CompatToolMapping"', 1)[1].split("\n\t\t\t\t}", 1)[0]:
    i = t.index('"CompatToolMapping"'); i = t.index("{\n", i) + 2
    t = t[:i] + f'\t\t\t\t\t"{aid}"\n\t\t\t\t\t{{\n\t\t\t\t\t\t"name"\t\t"proton_11"\n\t\t\t\t\t\t"config"\t\t""\n\t\t\t\t\t\t"priority"\t\t"250"\n\t\t\t\t\t}}\n' + t[i:]
open(dst, "w").write(t)
PY
case $out in exists*) cmp -s $S/config.vdf "$c" && exit 0;; esac
cp "$v" "$v.bak-boiii"; cp "$c" "$c.bak-boiii"
# Steam rewrites both files on exit: swap them in the moment it exits
pgrep -x steam >/dev/null && { $ST/steam.sh -shutdown >/dev/null 2>&1 & for i in $(seq 120); do pgrep -x steam >/dev/null || break; sleep 0.5; done; }
[ "${out%% *}" = added ] && cp $S/shortcuts.vdf "$v"
cp $S/config.vdf "$c"
echo swapped
SH

case ${1:-both} in local|both) bash $S/run.sh;; esac
case ${1:-both} in deck|both) ssh "$H" "rm -rf $S" && scp -qr $S "$H:/tmp/" && ssh "$H" "bash $S/run.sh";; esac
