NODE TABLES (
  `gb-poc-373711.fifa_world_cup_2026_dataform.player_nodes` AS Player KEY (player_name, team) DEFAULT LABEL OPTIONS(description="A squad player of the 2026 World Cup") PROPERTIES ALL COLUMNS,
  `gb-poc-373711.fifa_world_cup_2026_dataform.club_links` AS ClubLink KEY (src_name, src_team, dst_name, dst_team) DEFAULT LABEL OPTIONS(description="Two players from the same club") PROPERTIES ALL COLUMNS,
  `gb-poc-373711.fifa_world_cup_2026_dataform.pitch_links` AS PitchLink KEY (src_name, src_team, dst_name, dst_team) DEFAULT LABEL OPTIONS(description="Two players who played the same match") PROPERTIES ALL COLUMNS
)
EDGE TABLES (
  `gb-poc-373711.fifa_world_cup_2026_dataform.club_links` AS ClubLinkSrc KEY (src_name, src_team, dst_name, dst_team) SOURCE KEY (src_name, src_team, dst_name, dst_team) REFERENCES ClubLink (src_name, src_team, dst_name, dst_team) DESTINATION KEY (src_name, src_team) REFERENCES Player (player_name, team) NO PROPERTIES,
  `gb-poc-373711.fifa_world_cup_2026_dataform.club_links` AS ClubLinkDst KEY (src_name, src_team, dst_name, dst_team) SOURCE KEY (src_name, src_team, dst_name, dst_team) REFERENCES ClubLink (src_name, src_team, dst_name, dst_team) DESTINATION KEY (dst_name, dst_team) REFERENCES Player (player_name, team) NO PROPERTIES,
  `gb-poc-373711.fifa_world_cup_2026_dataform.pitch_links` AS PitchLinkSrc KEY (src_name, src_team, dst_name, dst_team) SOURCE KEY (src_name, src_team, dst_name, dst_team) REFERENCES PitchLink (src_name, src_team, dst_name, dst_team) DESTINATION KEY (src_name, src_team) REFERENCES Player (player_name, team) NO PROPERTIES,
  `gb-poc-373711.fifa_world_cup_2026_dataform.pitch_links` AS PitchLinkDst KEY (src_name, src_team, dst_name, dst_team) SOURCE KEY (src_name, src_team, dst_name, dst_team) REFERENCES PitchLink (src_name, src_team, dst_name, dst_team) DESTINATION KEY (dst_name, dst_team) REFERENCES Player (player_name, team) NO PROPERTIES
)
