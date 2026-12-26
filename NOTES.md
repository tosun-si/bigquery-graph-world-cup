# Lab notes — verified facts only (date of run in each entry)

Everything the article states must come from this file, with the real output.

## 2026-12-17 — setup

- Dataset `gb-poc-373711.fifa_world_cup_2026` (europe-west1), built by `adk-a2ui-copilotkit/data/`.
- `CREATE OR REPLACE PROPERTY GRAPH` works on **on-demand** pricing (no reservation) as of 2026-12-17.
  Release notes: core graph processing restricted to Enterprise / Enterprise Plus from 2027-04-26.

## 2026-12-17 — key uniqueness (players)

| check | rows | distinct |
|---|---|---|
| players(player_name) | 1248 | **1247** |
| players(player_name, team) | 1248 | 1248 |
| player_matches(player_name, team, match_id) | 3288 | 3288 |
| team_matches(team, match_id) | 208 | 208 |
| orphan player_matches → players | 0 | |

Duplicate: **Emiliano Martínez** — Argentina GK (Aston Villa, 8 matches) and Uruguay MF (Palmeiras, 0 matches).

## 2026-12-17 — the naive key

`sql/02_create_graph_naive_key.sql` (KEY (player_name)) is accepted by BigQuery without any warning.
`sql/03_query_martinez.sql`:

correct graph (KEY (player_name, team)):

| team | position | matches | goals_in_his_matches |
|---|---|---|---|
| Argentina | GK | 8 | 27 |

naive graph (KEY (player_name)):

| team | position | matches | goals_in_his_matches |
|---|---|---|---|
| Uruguay | MF | 8 | 27 |
| Argentina | GK | 8 | 27 |

→ the Uruguay midfielder who never played gets the Argentina keeper's 8 matches. No error.

## 2026-12-17 — double counting (sql/05, sql/06)

Question: goals of France players + their knockout appearances.

| approach | goals | knockout_appearances |
|---|---|---|
| naive join players ⨝ player_matches (sql/05) | **100** | 76 |
| ground truth | 20 | 76 |
| GRAPH_EXPAND + AGG(Player_total_goals) (sql/06) | **20** | 76 |

Same 76 rows, the measure is evaluated once per Player key.

## 2026-12-17 — pitfalls hit while building sql/04 (graph with measures)

1. `LABEL Player OPTIONS (description = ...)` → `Syntax error: Expected ")" or "," but got keyword OPTIONS`.
   OPTIONS on a property (measure) works. Label descriptions dropped.
2. Measure over a column that is not declared in PROPERTIES → `Columns are not supported in graph measure
   property expressions`. Declare the column as a property first.
3. `MEASURE(COUNT(team)) AS team_count` on node label `Team`: CREATE succeeds, then every GRAPH_EXPAND
   fails with `Invalid table-valued function GRAPH_EXPAND / Unrecognized name: team`.
   `MEASURE(COUNT(fifa_code))` works. Bisected: removing only that measure fixes it.
   Hypothesis (not confirmed by Google docs): name clash label `Team` / column `team`.
4. `SELECT * FROM GRAPH_EXPAND(...)` → `Returning expressions of type MEASURE is not allowed. Use AGG to aggregate MEASURE types.`
5. `CALL BQ.SHOW_GRAPH_EXPAND_SCHEMA(graph)` → expects 2-4 args; with a literal 3rd arg →
   `Procedure OUT/INOUT argument must be a variable`; with a DECLAREd variable → internal Java stack trace. Gave up.
6. player_matches is a many-to-many between Player and Match: modelled as a junction **node** (Appearance)
   with two NO PROPERTIES edges, as the docs advise for GRAPH_EXPAND.

## 2026-12-18 — CA eval #1: tables vs graph, dataset WITH descriptions

Setup: `eval/run_eval.py`, 16 questions (`eval/questions.json`, 8 fan-out traps), 3 runs per arm,
stateless CA chat with inline context, **no authored context** (no system instruction, glossary, examples).
Only difference: datasource = 5 tables vs `world_cup_graph_measures`. Ground truth: `eval/ground_truth.sql`.
Raw outputs: `eval/results/with_descriptions/`. Grade: `python3 eval/grade.py results/with_descriptions`.

- **tables 48/48, graph 48/48.** (q09: the answers quote the top 3 only, so the auto-grader missed
  them; the data rows match the truth for all 6 runs → override in `eval/overrides.json`.)
- Latency: tables median 8.75 s (mean 9.3, max 22.6); graph median 10.25 s (mean 12.0, max 38.6).
- Graph arm: GRAPH_EXPAND in 48/48 runs, AGG() in 42/48.
- Tables arm on q02: CA writes two scalar subqueries (one per grain) and never joins players to player_matches.
- Why: the BigQuery table description of `players` says
  "One row per squad player (48 x 26 = 1248): profile + tournament totals (goals, minutes, cards)."
  → hypothesis: good descriptions already give CA the grain. Test: eval #2 on a copy without descriptions.

Objects created for eval #2: dataset `fifa_world_cup_2026_nodesc` (5 tables copied with CTAS → 0 descriptions),
graph `fifa_world_cup_2026_nodesc.world_cup_graph_measures` (`sql/07`, no OPTIONS text).

## 2026-12-18 — CA eval #2: same, dataset WITHOUT any description

Raw outputs: `eval/results/no_descriptions/`. Grade: `python3 eval/grade.py results/no_descriptions`.

- First pass: 47/47 → the two misses were `429 Quota exceeded ... 'Chat requests per minute per project'`
  (6 parallel workers), not wrong answers. Re-ran those 2 → **tables 48/48, graph 48/48.**
- Latency: tables median 8.1 s (mean 8.5, max 12.7); graph median 8.8 s (mean 10.4, max 31.5).
- Graph arm uses AGG() in 41/48 runs.
- Tables arm, q02, no description at all: CA still computes each grain in its own CTE and CROSS JOINs
  the two scalars → 20 goals / 76 appearances. No fan-out in any of the 48 runs.

**Conclusion: on these 16 questions, the graph + measures did not improve CA accuracy, with or
without descriptions. CA (Dec 2026) already avoids the fan-out trap on its own. Graph = a bit slower.**
Hypothesis rejected. Where measures DID matter: hand-written SQL (sql/05: 100 vs 20).

## 2026-12-18 — CA eval #3: 6 multi-hop questions (dataset WITH descriptions)

`eval/questions_multihop.json`, truth `eval/ground_truth_multihop.sql`, raw `eval/results/multihop/`,
grade `python3 eval/grade.py results/multihop`. 3 runs per arm, 3 workers (no 429).

| id | question (short) | truth | tables | graph |
|---|---|---|---|---|
| m01 | club teammates who faced each other | 137 pairs | 3/3 | 3/3 |
| m02 | clubs with players on both sides of the final | Atlético, Chelsea, Tottenham | 3/3 | 3/3 |
| m03 | players who shared the pitch with Messi | 153 | 3/3 | 3/3 |
| m04 | Mbappé's club teammates who played against France with him on the pitch | Brahim Díaz, Bellingham | 3/3 | 3/3 |
| m05 | teams officiated by the referee of the final | Slavko Vincic, 8 | 3/3 | **0/3** |
| m06 | teams knocked out by a team later knocked out by the champion | 10 teams | 3/3 | 3/3 |

**tables 18/18, graph 15/18.**

- m05 graph, all 3 runs: "I cannot answer this question because the `referee` property is missing from the
  `world_cup_graph_measures` graph schema (specifically on the `Match` node)." → I had not listed `referee`
  in the Match PROPERTIES. **CA only sees what the graph exposes**: the graph is an allow-list.
  Fix: added `referee` to sql/04, re-ran m05 graph ×3 → **3/3** (8.0–11.2 s), `eval/results/multihop_referee_fix/`.
- What the graph arm generated: real GQL (`GRAPH ... MATCH`) for m01 (2/3), m03, m04; GRAPH_EXPAND for m02, m06.
- Latency: tables median 9.0 s (mean 9.7); graph median 12.4 s (mean 11.9). m06: 13.1 vs 17.6 s.
- m04, same correct answer, both arms. Tables: 2 CTEs + 2 joins on (player_name, team) + club filter.
  Graph: one MATCH pattern
  `(mbappe:Player)<-[:OF_PLAYER]-(:Appearance)-[:IN_MATCH]->(m:Match), (other:Player)<-[:OF_PLAYER]-(:Appearance)-[:IN_MATCH]->(m)`.

**Conclusion over the 3 evals (22 questions × 3 runs per arm):
graph never beat tables on accuracy; it was slower; it failed when a column was not exposed;
its value is readability of the generated query (GQL patterns) and control of what the agent sees.**

## 2026-12-18 — Feasibility: paths of unknown depth ("Mbappé number")

Player-player network (`sql/paths/01_edges_views.sql`, `02_create_graph_players.sql`): views
`pp_club_teammates` (2862 unordered pairs, same club) and `pp_shared_pitch` (35791 unordered pairs, same match);
graph `fifa_world_cup_2026.player_network`, one node table (Player), edges traversed **undirected**.
209 of 1248 players never played.

GQL support, all verified on BigQuery (on-demand):
- quantified path `-[e]-{1,2}` undirected → 872 reachable from Mbappé in ≤ 2 hops (incl. himself, see pitfall).
- `MATCH p = ANY SHORTEST (...)-[e]-{1,6}(...)` works; `NODES(p)`, `LABELS(edge)`, `NEXT` (chained statements) work.
- Real path (T3): **Kylian Mbappé (France) → Pape Gueye (Senegal) → Logan Costa (Cape Verde)**,
  via `["SHARED_PITCH","CLUB_TEAMMATE"]` (played the same match, then Villarreal teammates).

Pitfall: `ANY SHORTEST` from a to every `b` also returns **a itself** at 2 hops (a → x → a):
GQL said 719 players at distance 2, the recursive CTE 718. Checked: the extra row is Kylian Mbappé, hops = 2.
Fix: `FILTER NOT (b.player_name = a.player_name AND b.team = a.team)`.

"Mbappé number" distribution (same in GQL and recursive SQL): 1 → 154, 2 → 718, 3 → 274, 4 → 29.
1175 players reachable; 72 never reachable (never played + no club teammate at the tournament).

Bench (`bench.sh`, no cache, europe-west1, on-demand), `bench/mbappe_number.csv`:

| depth | GQL elapsed (3 runs) | GQL slot ms | recursive SQL elapsed | SQL slot ms |
|---|---|---|---|---|
| 1 | 1.25 / 1.40 / 1.35 s | 2.4–3.1 k | 0.57 s | 6.1 k |
| 2 | 2.31 / 1.93 / 2.33 s | 10.0–10.9 k | 0.67 s | 8.0 k |
| 3 | 3.22 / 3.11 / 3.28 s | 16.0–17.4 k | 1.51 s | 15.1 k |
| 4 | 4.44 / 4.79 / 4.61 s | 30.1–30.5 k | 3.29 s | **405 k** |
| 5 | 6.41 / 6.09 / 5.97 s | 38.3–43.4 k | **failed after 172 s** | 270.6 M |

Bytes billed: GQL 197,295 / SQL 162,924 at every depth (tiny tables; on-demand bills the scan, not the shuffle).

Depth 5, recursive SQL (1 run), verbatim error:
`Query exceeded resource limits. This query used 207977 CPU seconds but would charge only 20M Analysis bytes.
This exceeds the ratio supported by the on-demand p[ricing]...` — 172.1 s, totalSlotMs 270,643,730.
Same question in GQL: ~6 s, ~40 k slot ms, same answer as depth 4 (nobody is 5 hops away).

Reading: up to depth 3 the recursive CTE is FASTER (elapsed and slots). Depth 4: still faster in elapsed
(parallelism hides it) but 13x more slot ms. Depth 5: the path enumeration explodes (no visited set
across iterations in a recursive CTE) and BigQuery kills it. GQL ANY SHORTEST grows ~linearly (~1.3 s / hop).
SQL runs are single runs (depths 1-5); GQL 3 runs each.

## 2026-12-18 — Optimized SQL: breadth-first search in BigQuery scripting

`sql/paths/05_mbappe_number_bfs_script.sql`: temp tables `edges`, `visited`, `frontier`, WHILE loop,
each player expanded once (`NOT IN visited`). Same answer at every depth (checked manually at depth 5:
1 → 154, 2 → 718, 3 → 274, 4 → 29). One run per depth.

| depth | recursive CTE | BFS script | GQL ANY SHORTEST (median of 3) |
|---|---|---|---|
| 1 | 0.57 s / 6.1 k slot ms | 9.8 s / 4.7 k | 1.35 s / 2.7 k |
| 2 | 0.67 s / 8.0 k | 12.2 s / 6.4 k | 2.31 s / 10.8 k |
| 3 | 1.51 s / 15.1 k | 15.0 s / 7.7 k | 3.22 s / 17.0 k |
| 4 | 3.29 s / 405 k | 16.6 s / 9.5 k | 4.61 s / 30.3 k |
| 5 | failed after 172 s / 270.6 M | 20.3 s / 11.9 k | 6.09 s / 39.1 k |

Bytes processed (script parent job): BFS 3.9 MB (d1) → 19.2 MB (d5), the temp tables are re-read at each
iteration; GQL 197 KB; recursive CTE 163 KB.
Non-comment lines: recursive CTE 20, BFS script 22, GQL 6.

Reading (honest):
- The BFS script uses the FEWEST slots at every depth (11.9 k at depth 5 vs 39.1 k for GQL): GQL is not the
  cheapest in compute.
- But it is the slowest in elapsed time (9.8 → 20.3 s): each statement of the loop is a child job.
- GQL: one statement, 6 lines, ~1.3 s per hop, ~3x the slots of the BFS.
- The recursive CTE is the fastest up to depth 3, then explodes.

## 2026-12-18 — Dataform (`dataform/`, @dataform/cli + core 3.2.1, published 2026-12-17)

`graph.yaml` (version `0.2.0.dev0/google`, guide: dataform-co/dataform docs/property_graphs.md, "Preview").
Project: declarations (players, player_matches) → tables `player_nodes`, `club_links`, `pitch_links`
(each with `assertions: { uniqueKey: [...] }`) → `definitions/graph.yaml` → view `mbappe_number` (GRAPH_TABLE).
Compiled DDL saved in `sql/paths/06_dataform_generated_graph.sql`. Dataset `fifa_world_cup_2026_dataform`.

Findings:
- **Relationships are N:1 foreign keys from an entity table** ("backed by the `from` entity's table and primary_key").
  A player-to-player edge table cannot be declared as such: it becomes a link entity (ClubLink, PitchLink) + 2
  relationships. 1 hop Player-Player = 2 edges → `{2,10}` and `DIV(ARRAY_LENGTH(e), 2)`.
- Cost of that model, view `mbappe_number` (max 5 hops), 3 runs, no cache: 14.1 / 15.6 / 20.8 s,
  192–207 k slot ms, 2.4 MB; same answer (154 / 718 / 274 / 29).
  Direct-edge graph, same depth (GQL, sql/paths/04): ~6.1 s, ~40 k slot ms → **~5x the slots, ~2.5x the time**.
- One graph.yaml per project, one semantic model. Labels get `DEFAULT LABEL OPTIONS(description=...)`
  (the syntax I got wrong by hand: `LABEL x OPTIONS` is rejected).
- Compile-time validation: `to_columns` must match the target entity's primary_key
  (`relationship 'ClubLinkSrc': 'to_columns' ([player_name, team]) must match target entity 'Player' primary_key ([player_name])`).
  Side effect: a graph.yaml error also yields a misleading `Missing dependency detected` on downstream SQLX.
- `dataform run` (tables + 3 assertions + graph + view): ~11 s wall clock. Tables billed 10 MiB minimum each.
- `depend_on_dependency_assertions: true` → the graph depends on the 3 uniqueKey assertions.

**The Martínez trap, caught**: player_nodes uniqueKey + graph primary_key set to `["player_name"]` →
`Assertion failed ... query returned 1 row(s)` → `Skipping property graph creation: fifa_world_cup_2026_dataform.player_network`
and `Skipping dataset creation: ...mbappe_number [view]`. Failing row: `Emiliano Martínez | index_row_count 2`.
Restored the correct key afterwards (graph recreated, assertions passed).
Not tested: the same run without `depend_on_dependency_assertions`.
