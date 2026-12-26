CREATE OR REPLACE PROPERTY GRAPH fifa_world_cup_2026.player_network
  NODE TABLES (
    fifa_world_cup_2026.players AS Player
      KEY (player_name, team)
      LABEL Player PROPERTIES (player_name, player_search_name, team, club, position, matches_played)
  )
  EDGE TABLES (
    fifa_world_cup_2026.pp_club_teammates AS ClubTeammates
      KEY (src_name, src_team, dst_name, dst_team)
      SOURCE KEY (src_name, src_team) REFERENCES Player (player_name, team)
      DESTINATION KEY (dst_name, dst_team) REFERENCES Player (player_name, team)
      LABEL CLUB_TEAMMATE PROPERTIES (club),
    fifa_world_cup_2026.pp_shared_pitch AS SharedPitch
      KEY (src_name, src_team, dst_name, dst_team)
      SOURCE KEY (src_name, src_team) REFERENCES Player (player_name, team)
      DESTINATION KEY (dst_name, dst_team) REFERENCES Player (player_name, team)
      LABEL SHARED_PITCH PROPERTIES (matches_together)
  );
