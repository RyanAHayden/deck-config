// PartyDeck (deck-config partydeck/bo3): MIN PLAYERS. The others auto-join after the host's game is up; hold the start
// (no zombie spawns, everyone frozen, WAITING FOR PLAYERS) until as many players as PartyDeck instances are in and
// playing (partydeck_latejoin.gsc spawns them from spectate), or 90 s. ui_scripts/partydeck counts the instances in
// the menus and sets partydeck_minplayers.
#namespace partydeck_minplayers;

function autoexec init()
{
	level thread hold_start();
}

function hold_start()
{
	n = GetDvarInt("partydeck_minplayers");
	if (n <= 1)
		return;
	SetDvar("ai_disableSpawn", 1);
	while (GetPlayers().size < 1)
		wait 0.1;
	hint = NewHudElem();
	hint.alignX = "center";
	hint.alignY = "middle";
	hint.horzAlign = "center";
	hint.vertAlign = "middle";
	hint.y = -60;
	hint.fontScale = 2;
	hint.sort = 1001;
	hint.foreground = 1;
	hint SetText("WAITING FOR PLAYERS");
	for (i = 0; i < 900; i++)
	{
		playing = 0;
		foreach (player in GetPlayers())
		{
			if (player.sessionstate == "playing")
			{
				playing++;
				player FreezeControls(true);  // re-applied: the game's own intro unfreezes them
			}
		}
		SetDvar("partydeck_latejoin", "minplayers " + playing + "/" + n);
		if (playing >= n)
			break;
		wait 0.1;
	}
	hint Destroy();
	foreach (player in GetPlayers())
		player FreezeControls(false);
	SetDvar("ai_disableSpawn", 0);
}
