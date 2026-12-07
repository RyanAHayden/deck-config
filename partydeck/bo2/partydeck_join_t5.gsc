// PartyDeck: the auto-join loop (partydeck_join.cfg) runs only in the menus, since its wait holds the command buffer and
// with it every button bind. BO1's menus are a map too, so this runs there and in matches.
main()
{
	if ( getdvar( "mapname" ) == "frontend" )
	{
		if ( getdvar( "pd_join" ) == "" )
		{
			setdvar( "pd_join", "vstr pd_join_loop" );
			cmdexec( "vstr pd_join" );
		}
		return;
	}
	setdvar( "pd_join", "" );
	// the others connect after the match has started (the lobby only ever has the host): let them in
	setdvar( "hot_joinAllowed", 1 );
}
