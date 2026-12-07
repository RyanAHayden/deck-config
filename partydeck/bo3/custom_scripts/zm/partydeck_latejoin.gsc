// PartyDeck (deck-config partydeck/bo3): the other instances auto-join once the host's game is up, so they arrive in
// round 1 and would only watch until round 2. Spawn a player who joins as a spectator during round 1 straight away.
#using scripts\shared\callbacks_shared;
#using scripts\shared\flag_shared;

#namespace partydeck_latejoin;

function autoexec init()
{
	callback::on_connect(&spawn_late_joiner);
}

function spawn_late_joiner()
{
	self endon("disconnect");
	level endon("end_game");
	level flag::wait_till("initial_blackscreen_passed");
	wait 3;  // let the game put them in spectate first
	if (level.round_number <= 1 && self.sessionstate == "spectator" && isdefined(level.spawnplayer))
		self [[level.spawnplayer]]();
}
