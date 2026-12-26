-- One row per unordered pair (src < dst): traversed undirected in GQL.
CREATE OR REPLACE VIEW fifa_world_cup_2026.pp_club_teammates AS
SELECT a.player_name AS src_name, a.team AS src_team, b.player_name AS dst_name, b.team AS dst_team, a.club
FROM fifa_world_cup_2026.players a
JOIN fifa_world_cup_2026.players b
  ON a.club = b.club AND CONCAT(a.player_name, '|', a.team) < CONCAT(b.player_name, '|', b.team);

CREATE OR REPLACE VIEW fifa_world_cup_2026.pp_shared_pitch AS
SELECT a.player_name AS src_name, a.team AS src_team, b.player_name AS dst_name, b.team AS dst_team,
       COUNT(*) AS matches_together
FROM fifa_world_cup_2026.player_matches a
JOIN fifa_world_cup_2026.player_matches b
  ON a.match_id = b.match_id AND CONCAT(a.player_name, '|', a.team) < CONCAT(b.player_name, '|', b.team)
GROUP BY 1, 2, 3, 4;
