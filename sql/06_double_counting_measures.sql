-- Same question as 05, through the graph measures: AGG() evaluates a measure once per node key.
SELECT Player_team,
       AGG(Player_total_goals) AS goals,
       COUNT(*)               AS knockout_appearances
FROM GRAPH_EXPAND("fifa_world_cup_2026.world_cup_graph_measures", start_node => "Appearance")
WHERE Player_team = 'France' AND Appearance_stage_order > 1
GROUP BY Player_team;
