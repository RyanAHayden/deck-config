// PartyDeck (deck-config partydeck/bo2): on GAME OVER stay on the screen (instead of leaving after
// zombie_intermission_time, 15 s) and let any player pick: A (jump) restarts the map with everyone still in,
// X (use) leaves the way a game normally ends.
#include common_scripts\utility;
#include maps\mp\_utility;

init()
{
	level thread hold_game_over();
}

hold_game_over()
{
	level waittill("end_game");
	level.zombie_vars["zombie_intermission_time"] = 86400;  // end_game() waits this long: a day (longer is "wait is too long")
	wait 6;  // GAME OVER first
	hint = newhudelem();
	hint.alignx = "center";
	hint.aligny = "middle";
	hint.horzalign = "center";
	hint.vertalign = "middle";
	hint.y = 120;
	hint.fontscale = 2;
	hint.sort = 1001;
	hint.foreground = 1;
	hint settext("RESTART: [A]      MENU: [X]");
	for (;;)
	{
		foreach (player in get_players())
		{
			if (player jumpbuttonpressed())
				map_restart(false);
			if (player usebuttonpressed())
				exitlevel(0);
		}
		wait 0.05;
	}
}
