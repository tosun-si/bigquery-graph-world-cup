-- Question: "Goals scored by France players, and the number of matches they played in the knockout stage"
-- (a) naive join of tournament totals (players) with per-match rows (player_matches)
SELECT 'naive join' AS approach,
       SUM(p.goals) AS goals,
       COUNT(*) AS knockout_appearances
FROM fifa_world_cup_2026.players p
JOIN fifa_world_cup_2026.player_matches pm USING (player_name, team)
WHERE p.team = 'France' AND pm.stage_order > 1
UNION ALL
-- (b) ground truth
SELECT 'ground truth',
       (SELECT SUM(goals) FROM fifa_world_cup_2026.players WHERE team = 'France'),
       (SELECT COUNT(*) FROM fifa_world_cup_2026.player_matches WHERE team = 'France' AND stage_order > 1);
