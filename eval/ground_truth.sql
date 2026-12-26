WITH p AS (SELECT * FROM fifa_world_cup_2026.players),
pm AS (SELECT * FROM fifa_world_cup_2026.player_matches),
m AS (SELECT * FROM fifa_world_cup_2026.matches)
SELECT 'q01' q, CAST((SELECT SUM(goals) FROM p WHERE team='France') AS STRING) v UNION ALL
SELECT 'q02', FORMAT('%d goals / %d appearances', (SELECT SUM(goals) FROM p WHERE team='France'), (SELECT COUNT(*) FROM pm WHERE team='France' AND stage_order>1)) UNION ALL
SELECT 'q03', CAST((SELECT SUM(goals) FROM pm WHERE team='France' AND stage_order>1) AS STRING) UNION ALL
SELECT 'q04', FORMAT('%d goals / %d players', (SELECT SUM(goals) FROM p WHERE club_country='ENG'), (SELECT COUNT(*) FROM p WHERE club_country='ENG')) UNION ALL
SELECT 'q05', CAST((SELECT SUM(goals) FROM p WHERE STRUCT(player_name,team) IN (SELECT AS STRUCT player_name,team FROM pm WHERE stage='Final')) AS STRING) UNION ALL
SELECT 'q06', CAST((SELECT ROUND(AVG(age_at_tournament),2) FROM p WHERE STRUCT(player_name,team) IN (SELECT AS STRUCT player_name,team FROM pm WHERE stage='Final')) AS STRING) UNION ALL
SELECT 'q07', (SELECT STRING_AGG(FORMAT('%s %d', team, matches_played)) FROM p WHERE player_name='Emiliano Martínez') UNION ALL
SELECT 'q08', (SELECT STRING_AGG(FORMAT('%s %d', confederation, g) ORDER BY g DESC) FROM (SELECT confederation, SUM(goals) g FROM p GROUP BY 1)) UNION ALL
SELECT 'q09', (SELECT STRING_AGG(FORMAT('%s %d goals %d apps', confederation, g, a) ORDER BY g DESC) FROM (SELECT confederation, SUM(goals) g, SUM(matches_played) a FROM p GROUP BY 1)) UNION ALL
SELECT 'q10', FORMAT('%d goals / %d starts', (SELECT SUM(goals) FROM p WHERE age_at_tournament<23), (SELECT SUM(matches_started) FROM p WHERE age_at_tournament<23)) UNION ALL
SELECT 'q11', (SELECT FORMAT('%s %d', player_name, goals) FROM p ORDER BY goals DESC LIMIT 1) UNION ALL
SELECT 'q12', (SELECT STRING_AGG(FORMAT('%s %d', club, g) ORDER BY g DESC) FROM (SELECT club, SUM(goals) g FROM p GROUP BY 1 ORDER BY g DESC LIMIT 3)) UNION ALL
SELECT 'q13', CAST((SELECT SUM(attendance) FROM m WHERE match_id IN (SELECT match_id FROM pm WHERE player_search_name='kylian mbappe' AND goals>0)) AS STRING) UNION ALL
SELECT 'q14', FORMAT('%d assists / %d players', (SELECT SUM(assists) FROM p WHERE team='Spain' AND STRUCT(player_name,team) IN (SELECT AS STRUCT player_name,team FROM pm WHERE stage='Final' AND started)), (SELECT COUNT(*) FROM pm WHERE team='Spain' AND stage='Final' AND started)) UNION ALL
SELECT 'q15', CAST((SELECT ROUND(AVG(home_score+away_score),2) FROM m WHERE stage_order>1) AS STRING) UNION ALL
SELECT 'q16', FORMAT('%d goals / %d matches', (SELECT SUM(goals) FROM p WHERE team='Argentina' AND position='FW'), (SELECT COUNT(DISTINCT match_id) FROM pm WHERE team='Argentina' AND position='FW'))
ORDER BY q
