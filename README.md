# bigquery-graph-world-cup

The same question solved four ways on the 2026 FIFA World Cup in BigQuery: a recursive CTE, a SQL script (BFS), GQL on a property graph and a Dataform graph, with benchmarks and a Conversational Analytics eval.

## Description

How many handshakes separate Kylian Mbappé from every other player of the tournament? Two players are linked when they played in the same match or play for the same club. The depth is unknown in advance, which is where SQL struggles and a graph helps.

- `sql/`: the property graphs (correct keys, the naive `KEY (player_name)` trap, measures) and the double-counting demos;
- `sql/paths/`: the edge views and the four versions of the "Mbappé number";
- `dataform/`: the graph as code, with assertions on the keys;
- `bench.sh`, `bench/`: the depth benchmark (time, bytes, slot ms) and its chart;
- `eval/`: Conversational Analytics on the tables vs on the graph, with and without descriptions, and the raw results.

`NOTES.md` logs every run the article relies on. Article: [Six Degrees of Mbappé: BigQuery Graph vs SQL vs Dataform, Measured](https://github.com/tosun-si/tech-articles/tree/main/bigquery-graph-world-cup) (draft).

## Getting started

### Prerequisites

- `gcloud` and `bq`, authenticated (`gcloud auth application-default login`)
- [uv](https://docs.astral.sh/uv/), and Node.js for Dataform
- The `fifa_world_cup_2026` dataset in `europe-west1`, built by [adk-a2ui-copilotkit](https://github.com/tosun-si/adk-a2ui-copilotkit) (`data/`)
- BigQuery Graph: on-demand pricing works as of 2026-12; graph processing requires an Enterprise edition from 2027-04-26

### Configuration

The scripts target the project of the original runs. Replace it with yours:

| Where | Setting |
|-------|---------|
| `dataform/workflow_settings.yaml` | `defaultProject` |
| `eval/run_eval.py` | `PROJECT` |
| `sql/paths/06_dataform_generated_graph.sql`, `dataform/definitions/sources/*.sqlx` | the project in table names |

### Usage

```bash
bq query --use_legacy_sql=false < sql/01_create_graph.sql
bq query --use_legacy_sql=false < sql/paths/01_edges_views.sql
bq query --use_legacy_sql=false < sql/paths/02_create_graph_players.sql
```

```bash
./bench.sh sql/paths/04_mbappe_number_gql.sql 3 gql >> bench/mbappe_number.csv
uv run --with matplotlib python bench/chart.py bench/mbappe_number.csv bench/mbappe_number_bench.png
```

```bash
cd dataform && npx @dataform/cli@3.2.1 run
```

```bash
uv sync
uv run python eval/run_eval.py --arms tables,graph --run 1
uv run python eval/grade.py
```
