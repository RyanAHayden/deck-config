# deck-config

Setup for the Steam Deck (`deck`, SteamOS, user `deck`). Small on purpose.

- `apply.sh` — push managed config to the deck. Currently: `systemd/sunshine.service`, a user unit
  that starts the Sunshine flatpak with the session (Gaming Mode and Desktop). Web UI: https://deck:47990.
- `pull.sh` — snapshot the deck into `state/` (shortcuts, flatpaks, AppImages, enabled user units,
  Proton per shortcut, RetroArch config). Run it after changing things on the deck and commit the diff.
- `tools/shortcuts.py` — reads Steam's binary `shortcuts.vdf` as JSON.

Editing shortcuts.vdf: Steam rewrites it on exit, so write the new file to /tmp, run
`steam.sh -shutdown`, and copy it in the moment `steam` exits (the session restarts Steam).
Never `pkill -f <name>` from an ssh command whose text contains `<name>`; it kills the ssh shell.

Not here on purpose: Syncthing config (has its API key), EmuDeck's tree (on the SD card, rebuilt by EmuDeck),
grid art (366 files; SteamGridDB can refetch it).
