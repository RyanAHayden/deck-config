// PartyDeck (WaW): the auto-join loop (partydeck_join.cfg) holds the command buffer, and with it every button bind, so
// the host stops it when a match map loads (WaW's menus aren't a map, so unlike BO1 nothing restarts it there: the party
// goes back to the lobby together). The others connect after the match has started: let them in.
main()
{
	setdvar( "pd_join", "" );
	setdvar( "hot_joinAllowed", 1 );
}
