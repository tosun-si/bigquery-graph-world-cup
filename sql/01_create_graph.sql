CREATE OR REPLACE PROPERTY GRAPH fifa_world_cup_2026.world_cup_graph
  NODE TABLES (
    fifa_world_cup_2026.players AS Player KEY (player_name, team),
    fifa_world_cup_2026.teams   AS Team   KEY (team),
    fifa_world_cup_2026.matches AS Match  KEY (match_id)
  )
  EDGE TABLES (
    fifa_world_cup_2026.player_matches AS PlayedIn
      KEY (player_name, team, match_id)
      SOURCE KEY (player_name, team) REFERENCES Player (player_name, team)
      DESTINATION KEY (match_id) REFERENCES Match (match_id),
    fifa_world_cup_2026.team_matches AS TeamPlayed
      KEY (team, match_id)
      SOURCE KEY (team) REFERENCES Team (team)
      DESTINATION KEY (match_id) REFERENCES Match (match_id),
    fifa_world_cup_2026.players AS MemberOf
      KEY (player_name, team)
      SOURCE KEY (player_name, team) REFERENCES Player (player_name, team)
      DESTINATION KEY (team) REFERENCES Team (team)
  );
