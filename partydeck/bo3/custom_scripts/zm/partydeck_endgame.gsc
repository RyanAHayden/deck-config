// PartyDeck (deck-config partydeck/bo3): stay on the GAME OVER screen instead of leaving after
// zombie_intermission_time (15 s). Player input is dead there (pause menu too): partydeck_game_over makes
// ui_scripts/partydeck open RESTART / CHANGE MAP on the host; its choice comes back the same way.
#namespace partydeck_endgame;

// autoexec: callback::on_start_gametype doesn't run in Zombies
function autoexec hold_game_over()
{
	SetDvar("partydeck_game_over", 0);
	level waittill("end_game");
	// end_game() waits this long after its game-over sequence: a day (a year overflows: "wait is too long")
	level.zombie_vars["zombie_intermission_time"] = 86400;
	SetDvar("partydeck_game_over", 1);
	// 4 = the menu is up (it opens after 6 s). Without it (a game started by an in-game restart or map change
	// doesn't have the ui_scripts), leave as usual after 15 s.
	for (i = 0; i < 150 && GetDvarInt("partydeck_game_over") == 1; i++)
		wait 0.1;
	// the menu's choice (RESTART also sets partydeck_relaunch for the lobby): leave the way a game normally ends
	while (GetDvarInt("partydeck_game_over") == 4)
		wait 0.1;
	// 3 = RESTART: the same map again, everyone still in (the ui_scripts don't survive it, so the next GAME OVER
	// leaves after 15 s); 2 = CHANGE MAP / MENU
	if (GetDvarInt("partydeck_game_over") == 3)
	{
		SetDvar("partydeck_game_over", 0);
		map_restart(false);
		return;
	}
	ExitLevel(0);
}
