# deck-config

Setup for the Steam Deck (`deck`, SteamOS, user `deck`). Small on purpose.

- `apply.sh` — push managed config to the deck. Currently: `systemd/sunshine.service`, a user unit
  that starts the Sunshine flatpak with the session (Gaming Mode and Desktop). Web UI: https://deck:47990.
- `millennium.sh` — run by `apply.sh` on the deck: Millennium Steam themes in `~/.local/lib/millennium` (SteamOS `/usr`
  is read-only), `MILLENNIUM_RUNTIME_PATH_X64` in `environment.d`, and a `steam-launcher.service` drop-in that relinks
  Steam's `libXtst.so.6` before each Gaming Mode start (Steam updates drop it). Themes cloned to
  `~/.local/share/Steam/millennium/themes`; first apply seeds `~/.config/millennium/config.json` from the desktop's dotfiles.
  Gaming Mode (Big Picture UI) isn't skinned by desktop themes like Minimal Dark; Desktop Mode Steam is.
- `pull.sh` — snapshot the deck into `state/` (shortcuts, flatpaks, AppImages, enabled user units,
  Proton per shortcut, RetroArch config). `state/` is gitignored: it's personal (paths, account id), so it
  stays local. The Steam account is detected (most recently used `userdata` folder); set `STEAM_ID` to pick one.
- `tools/shortcuts.py` — reads Steam's binary `shortcuts.vdf` as JSON.
- `tools/add_shortcut.py IN OUT NAME EXE STARTDIR GRIDDIR [LAUNCHOPTS]` — appends a non-Steam shortcut
  (no-op if the name exists) and prints its appid; put art in GRIDDIR as `<appid>.png`, `<appid>p.png`,
  `<appid>_hero.png`, `<appid>_logo.png`, `<appid>_icon.png`. An EXE that starts with `"` is used as-is, so
  EmuDeck-style entries (`"…/launchers/eden.sh" -f -g "game.nsp"`) work.
- `tools/pads8.py QT_CONFIG` — Eden: clones player 1's Steam Virtual Gamepad mapping to players 2–8
  (gamepad N-1) and connects them all, so any controller Steam Input sees can join. Run with Eden closed.

Editing shortcuts.vdf: Steam rewrites it on exit, so write the new file to /tmp, run
`steam.sh -shutdown`, and copy it in the moment `steam` exits (the session restarts Steam).
Never `pkill -f <name>` from an ssh command whose text contains `<name>`; it kills the ssh shell.

Not here on purpose: Syncthing config (has its API key), EmuDeck's tree (on the SD card, rebuilt by EmuDeck),
grid art (366 files; SteamGridDB can refetch it).
