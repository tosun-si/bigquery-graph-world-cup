-- "Mbappé number" with a recursive CTE. @DEPTH@ is replaced by the bench script.
-- No visited set across iterations in a recursive CTE: cycles are cut by carrying the path.
WITH RECURSIVE
  edges AS (
    SELECT CONCAT(src_name, '|', src_team) AS a, CONCAT(dst_name, '|', dst_team) AS b FROM fifa_world_cup_2026.pp_club_teammates
    UNION ALL
    SELECT CONCAT(src_name, '|', src_team), CONCAT(dst_name, '|', dst_team) FROM fifa_world_cup_2026.pp_shared_pitch
  ),
  undirected AS (
    SELECT a AS src, b AS dst FROM edges UNION DISTINCT SELECT b, a FROM edges
  ),
  walk AS (
    SELECT dst AS node, 1 AS depth, ['Kylian Mbappé|France', dst] AS path
    FROM undirected WHERE src = 'Kylian Mbappé|France'
    UNION ALL
    SELECT u.dst, w.depth + 1, ARRAY_CONCAT(w.path, [u.dst])
    FROM walk w JOIN undirected u ON u.src = w.node
    WHERE w.depth < @DEPTH@ AND u.dst NOT IN UNNEST(w.path)
  )
SELECT mbappe_number, COUNT(*) AS players
FROM (SELECT node, MIN(depth) AS mbappe_number FROM walk WHERE node != 'Kylian Mbappé|France' GROUP BY node)
GROUP BY mbappe_number ORDER BY mbappe_number;
