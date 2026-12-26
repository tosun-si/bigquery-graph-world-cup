WITH p AS (SELECT * FROM fifa_world_cup_2026.players),
pm AS (SELECT * FROM fifa_world_cup_2026.player_matches),
m AS (SELECT * FROM fifa_world_cup_2026.matches),
a AS (SELECT pm.match_id, pm.player_name, pm.team, p.club FROM pm JOIN p USING (player_name, team)),
messi AS (SELECT match_id FROM pm WHERE player_search_name = 'lionel messi'),
mbappe AS (SELECT pm.match_id, p.club FROM pm JOIN p USING (player_name, team) WHERE pm.player_search_name = 'kylian mbappe'),
champ AS (SELECT winner FROM m WHERE stage = 'Final'),
beaten_by_champ AS (SELECT IF(home_team = winner, away_team, home_team) t FROM m WHERE stage_order > 1 AND winner = (SELECT winner FROM champ)),
beaten_by_those AS (SELECT DISTINCT IF(home_team = winner, away_team, home_team) t FROM m WHERE stage_order > 1 AND winner IN (SELECT t FROM beaten_by_champ))
SELECT 'm01' q, CAST((SELECT COUNT(DISTINCT CONCAT(LEAST(x.player_name, y.player_name), '|', GREATEST(x.player_name, y.player_name)))
  FROM a x JOIN a y ON x.match_id = y.match_id AND x.team < y.team AND x.club = y.club) AS STRING) v UNION ALL
SELECT 'm02', (SELECT STRING_AGG(club ORDER BY club) FROM (SELECT club FROM a JOIN m USING (match_id) WHERE m.stage = 'Final' GROUP BY club HAVING COUNT(DISTINCT a.team) = 2)) UNION ALL
SELECT 'm03', CAST((SELECT COUNT(DISTINCT CONCAT(player_name, '|', team)) FROM pm WHERE match_id IN (SELECT match_id FROM messi) AND player_search_name != 'lionel messi') AS STRING) UNION ALL
SELECT 'm04', (SELECT STRING_AGG(DISTINCT a.player_name ORDER BY a.player_name) FROM a JOIN mbappe mb ON a.match_id = mb.match_id AND a.club = mb.club WHERE a.team != 'France') UNION ALL
SELECT 'm05', (SELECT FORMAT('%s: %d teams', referee, (SELECT COUNT(DISTINCT t) FROM m m2, UNNEST([m2.home_team, m2.away_team]) t WHERE m2.referee = f.referee)) FROM m f WHERE stage = 'Final') UNION ALL
SELECT 'm06', (SELECT STRING_AGG(t ORDER BY t) FROM beaten_by_those)
ORDER BY q
