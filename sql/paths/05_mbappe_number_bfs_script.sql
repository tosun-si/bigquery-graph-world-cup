-- "Mbappé number" as a breadth-first search in BigQuery scripting.
-- A visited table makes each player expanded once: no path enumeration.
DECLARE depth INT64 DEFAULT 0;
DECLARE max_depth INT64 DEFAULT @DEPTH@;

CREATE TEMP TABLE edges AS
WITH e AS (
  SELECT CONCAT(src_name, '|', src_team) AS a, CONCAT(dst_name, '|', dst_team) AS b FROM fifa_world_cup_2026.pp_club_teammates
  UNION ALL
  SELECT CONCAT(src_name, '|', src_team), CONCAT(dst_name, '|', dst_team) FROM fifa_world_cup_2026.pp_shared_pitch
)
SELECT a AS src, b AS dst FROM e UNION DISTINCT SELECT b, a FROM e;

CREATE TEMP TABLE visited AS SELECT 'Kylian Mbappé|France' AS node, 0 AS mbappe_number;
CREATE TEMP TABLE frontier AS SELECT 'Kylian Mbappé|France' AS node;

WHILE depth < max_depth AND (SELECT COUNT(*) FROM frontier) > 0 DO
  SET depth = depth + 1;
  CREATE OR REPLACE TEMP TABLE frontier AS
  SELECT DISTINCT e.dst AS node
  FROM frontier f JOIN edges e ON e.src = f.node
  WHERE e.dst NOT IN (SELECT node FROM visited);
  INSERT INTO visited SELECT node, depth FROM frontier;
END WHILE;

SELECT mbappe_number, COUNT(*) AS players
FROM visited WHERE mbappe_number > 0
GROUP BY mbappe_number ORDER BY mbappe_number;
