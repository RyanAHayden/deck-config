// PartyDeck (deck-config partydeck/bo3): the other instances auto-join once the host's game is up, so they arrive in
// round 1 and would only watch until round 2. Spawn a player who joins as a spectator during round 1 straight away.
// Each step goes to the dvar partydeck_latejoin, which ui_scripts/partydeck copies to /dev/shm/partydeck-bo3-settings.log.
#using scripts\shared\callbacks_shared;

#namespace partydeck_latejoin;

function autoexec init()
{
	SetDvar("partydeck_latejoin", "init");
	callback::on_connect(&spawn_late_joiner);
}

function spawn_late_joiner()
{
	self endon("disconnect");
	level endon("end_game");
	SetDvar("partydeck_latejoin", "connect " + self.name + " " + self.sessionstate);
	// the game puts a late joiner in spectate a little after connecting: watch for it for 20 s
	for (i = 0; i < 20; i++)
	{
		wait 1;
		if (isdefined(level.round_number) && level.round_number > 1)
			return;
		if (self.sessionstate == "spectator")
		{
			SetDvar("partydeck_latejoin", "spawn " + self.name + " spawnplayer " + isdefined(level.spawnplayer));
			if (isdefined(level.spawnplayer))
				self [[level.spawnplayer]]();
			return;
		}
	}
	SetDvar("partydeck_latejoin", "not spectating " + self.name + " " + self.sessionstate);
}
