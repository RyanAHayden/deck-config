#!/bin/bash
# partydeck-autojoin.sh MODE GAMEDIR: partydeck.bat starts this beside each Plutonium instance, on the Linux side.
# BO1/BO2/WaW can't join another local instance from their menus, so when another instance starts a match (its console
# log shows the server loading a map) this writes a connect to its host port into this instance's
# players/partydeck_connect.cfg for a moment; partydeck_join.cfg execs that twice a second. For BO2 Zombies it also
# keeps MIN PLAYERS (zombies_minplayers) at the instance count. Exits when the game does (partydeck.bat's flag) or
# its overlay goes away.
mode=$1 gd=$2
case $mode in
	t6*) st=plutonium/storage/t6 log=main/console_${mode#t6}.log;;
	t4*) st=Plutonium/storage/t4 log=main/console.log;;
	*) st=Plutonium/storage/t5 log=main/console.log;;
esac
cfg=$gd/$st/players flag=$gd/${st%%/*}/partydeck_exit
mkdir -p "$cfg"; rm -f "$cfg/partydeck_connect.cfg"
starts() {  # matches started in a log (BO1's menus are a map too)
	case $mode in t6*) grep -a -c -- '------- Game Initialization -------' "$1";; *) grep -a '^Server: ' "$1" | grep -v -c -e frontend -e 'Set client';; esac
}
declare -A seen
while [ -d "$gd/$st" ] && [ ! -e "$flag" ]; do
	n=0
	for o in "${gd%/*}"/game-*; do
		[ -d "$o/$st" ] || continue
		n=$((n + 1)); [ "$o" = "$gd" ] && continue
		c=$(starts "$o/$st/$log" 2>/dev/null); c=${c:-0}
		# not when this one is in a match already (connected since its last disconnect), e.g. on a map restart
		if [ -n "${seen[$o]}" ] && [ "$c" -gt "${seen[$o]}" ] && [ "$(grep -a -o -E 'Attempting to connect|EXE_[A-Z_]+' \
			"$gd/$st/$log" 2>/dev/null | tail -1)" != "Attempting to connect" ]; then
			port=$(grep -a -o -E '(bound socket to|Opening IP socket:) localhost:[0-9]+' "$o/$st/$log" | tail -1 | cut -d: -f2)  # BO1/BO2 | WaW
			# left 10 s in case the game is busy for a moment; clearing pd_join stops its loop, so it connects once
			[ -n "$port" ] && echo "set pd_join \"\"; connect 127.0.0.1:$port" > "$cfg/partydeck_connect.cfg" &&
				(sleep 10; rm -f "$cfg/partydeck_connect.cfg") &
		fi
		seen[$o]=$c  # also when a new log (instance restarted) starts lower
	done
	if [ "$mode" = t6zm ]; then
		[ "$(cat "$cfg/partydeck_players.cfg" 2>/dev/null)" = "set zombies_minplayers $n" ] ||
			echo "set zombies_minplayers $n" > "$cfg/partydeck_players.cfg"
	fi
	sleep 2
done
