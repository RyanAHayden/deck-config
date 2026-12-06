// PartyDeck (deck-config partydeck/bo2): the other instances join the host's match only once it has started (their
// connect comes when the host's server starts), and a player joining a round already under way only watches until
// the next one. Spawn a player who joins as a spectator during round 1 straight away.
#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\zombies\_zm_utility;

init()
{
	level thread on_player_connect();
}

on_player_connect()
{
	for (;;)
	{
		level waittill("connected", player);
		player thread spawn_late_joiner();
	}
}

spawn_late_joiner()
{
	self endon("disconnect");
	level endon("end_game");
	flag_wait("initial_blackscreen_passed");
	wait 3;  // let the game put them in spectate first
	if (level.round_number <= 1 && self.sessionstate == "spectator" && isdefined(level.spawnplayer))
		self [[level.spawnplayer]]();
}
