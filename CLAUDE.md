# CLAUDE.md — bigquery-graph-world-cup

Basis of a blog article on BigQuery Graph (GA 2026-09-01), on the FIFA World Cup 2026
dataset (`gb-poc-373711.fifa_world_cup_2026`, europe-west1, 5 tables, built by
`../adk-a2ui-copilotkit/data/`). Sibling: `../adk-conversational-analytics` (CA data agent
`football_world_cup_2026`).

## Rules for the article

The article lives in tosun-si/tech-articles, folder `bigquery-graph-world-cup/`
(`~/my-projects/blogarticles/tech-articles/bigquery-graph-world-cup/article.md`).


- **Real life, not AI**: every number, error message and result in the article comes from a
  real run logged in `NOTES.md`. Never write a result that was not executed.
- English, same structure as the other articles of tosun-si/tech-articles (title + subtitle, `---`
  separators, short sections, tables, "Pitfalls I hit", "Key takeaways", footer via the
  `blog-article-footer` skill).

## Graph objects (created in the dataset)

- `fifa_world_cup_2026.world_cup_graph`: correct keys (`sql/01_create_graph.sql`).
- `fifa_world_cup_2026.world_cup_graph_naive`: `KEY (player_name)`, demo of the trap
  (`sql/02_create_graph_naive_key.sql`).
- `fifa_world_cup_2026.world_cup_graph_measures` (`sql/04`), measures + Appearance junction node.
- `fifa_world_cup_2026.player_network` + views `pp_club_teammates`, `pp_shared_pitch` (`sql/paths/`).
- Dataset `fifa_world_cup_2026_nodesc` (copy without descriptions + its graph, eval #2).
- Datasets `fifa_world_cup_2026_dataform` (+ `_assertions`), created by `dataform/` (`npx @dataform/cli@3.2.1 run`).
Drop all of them when the article is published.

## Data facts

- `players.player_name` is NOT unique: two Emiliano Martínez (ARG GK, URU MF). Key = (player_name, team).
- `players` holds tournament totals, `player_matches` per-match rows → fan-out / double counting
  when joined.
