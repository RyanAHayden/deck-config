// PartyDeck (deck-config partydeck/bo2, for BO1): on GAME OVER stay on the screen (instead of leaving after
// zombie_intermission_time, 15 s) and let any player pick: A (jump) restarts the map with everyone still in,
// X (use) leaves the way a game normally ends.
#include maps\_utility;
#include common_scripts\utility;

init()
{
	if ( getdvar( "mapname" ) == "frontend" || !getdvarint( "zombiemode" ) )
	{
		return;
	}
	level thread hold_game_over();
}

hold_game_over()
{
	level waittill( "end_game" );
	level.zombie_vars["zombie_intermission_time"] = 86400; // end_game() waits this long: a day (longer is "wait is too long")
	wait 6; // GAME OVER first
	hint = newhudelem();
	hint.alignx = "center";
	hint.aligny = "middle";
	hint.horzalign = "center";
	hint.vertalign = "middle";
	hint.y = 120;
	hint.fontscale = 2;
	hint.sort = 1001;
	hint.foreground = 1;
	hint settext( "RESTART: [A]      MENU: [X]" );
	for ( ;; )
	{
		players = get_players();
		for ( i = 0; i < players.size; i++ )
		{
			if ( players[i] jumpbuttonpressed() )
			{
				cmdexec( "map_restart" );
				return;
			}
			if ( players[i] usebuttonpressed() )
			{
				exitlevel( false );
				return;
			}
		}
		wait 0.05;
	}
}
