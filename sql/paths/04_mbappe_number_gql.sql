GRAPH fifa_world_cup_2026.player_network
MATCH ANY SHORTEST (a:Player {player_search_name: "kylian mbappe"})-[e]-{1,@DEPTH@}(b:Player)
-- ANY SHORTEST also returns a itself through a 2-hop round trip (a -> x -> a): exclude it.
FILTER NOT (b.player_name = a.player_name AND b.team = a.team)
RETURN ARRAY_LENGTH(e) AS mbappe_number, COUNT(*) AS players
NEXT
RETURN mbappe_number, players ORDER BY mbappe_number;
