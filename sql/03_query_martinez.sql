-- Run against world_cup_graph (correct key) and world_cup_graph_naive (KEY player_name).
GRAPH fifa_world_cup_2026.world_cup_graph
MATCH (p:Player {player_name: 'Emiliano Martínez'})-[:PlayedIn]->(m:Match)
RETURN p.team, p.position, COUNT(*) AS matches, SUM(m.home_score + m.away_score) AS goals_in_his_matches
GROUP BY p.team, p.position;
