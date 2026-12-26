"""Ask the same questions to Conversational Analytics with two datasources.

Arm "tables": the 5 BigQuery tables. Arm "graph": the property graph with measures.
No authored context in either arm (no system instruction, no glossary, no example queries),
so the only difference is the datasource. Stateless chat with inline context.

Usage: uv run python eval/run_eval.py [--arms tables,graph] [--only q01,q02] [--run 1]
Writes one JSON per (arm, question, run) in eval/out/.
"""

import argparse
import json
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from google.cloud import geminidataanalytics_v1 as ca

PROJECT = "gb-poc-373711"
DATASET = "fifa_world_cup_2026"
GRAPH = "world_cup_graph_measures"
TABLES = ["players", "player_matches", "matches", "teams", "team_matches"]
PARENT = f"projects/{PROJECT}/locations/global"
OUT = Path(__file__).parent / "out"


DATASET_ARG = {"value": DATASET}


def datasource(arm: str) -> ca.DatasourceReferences:
    if arm == "tables":
        refs = [ca.BigQueryTableReference(project_id=PROJECT, dataset_id=DATASET_ARG["value"], table_id=t) for t in TABLES]
        return ca.DatasourceReferences(bq=ca.BigQueryTableReferences(table_references=refs))
    graph = ca.BigQueryPropertyGraphReference(project_id=PROJECT, dataset_id=DATASET_ARG["value"], property_graph_id=GRAPH)
    return ca.DatasourceReferences(bq=ca.BigQueryTableReferences(property_graph_references=[graph]))


def ask(client: ca.DataChatServiceClient, arm: str, item: dict, run: int) -> dict:
    request = ca.ChatRequest(
        parent=PARENT,
        messages=[ca.Message(user_message=ca.UserMessage(text=item["q"]))],
        inline_context=ca.Context(datasource_references=datasource(arm)),
    )
    record = {"arm": arm, "id": item["id"], "run": run, "question": item["q"], "truth": item["truth"],
              "sql": [], "data": [], "answer": [], "errors": []}
    start = time.monotonic()
    try:
        for msg in client.chat(request=request, timeout=300):
            sm = ca.Message.to_dict(msg, use_integers_for_enums=False).get("system_message") or {}
            if text := sm.get("text"):
                if text.get("text_type") == "FINAL_RESPONSE":
                    record["answer"].append("\n".join(text.get("parts", [])))
            elif data := sm.get("data"):
                if sql := data.get("generated_sql"):
                    record["sql"].append(sql)
                if result := data.get("result"):
                    record["data"].append(result.get("data", [])[:20])
            elif error := sm.get("error"):
                record["errors"].append(error.get("text", str(error)))
    except Exception as exc:  # keep going, log it
        record["errors"].append(f"{type(exc).__name__}: {exc}")
    record["seconds"] = round(time.monotonic() - start, 1)
    OUT.mkdir(exist_ok=True)
    (OUT / f"{arm}_{item['id']}_run{run}.json").write_text(json.dumps(record, indent=2, ensure_ascii=False))
    print(f"{arm:6} {item['id']} run{run} {record['seconds']:>6}s errors={len(record['errors'])}", flush=True)
    return record


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--arms", default="tables,graph")
    parser.add_argument("--only", default="")
    parser.add_argument("--run", type=int, default=1)
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--dataset", default=DATASET)
    parser.add_argument("--questions", default="questions.json")
    args = parser.parse_args()
    DATASET_ARG["value"] = args.dataset

    items = json.loads((Path(__file__).parent / args.questions).read_text())
    if args.only:
        items = [i for i in items if i["id"] in args.only.split(",")]
    client = ca.DataChatServiceClient()
    jobs = [(arm, item) for item in items for arm in args.arms.split(",")]
    with ThreadPoolExecutor(args.workers) as pool:
        list(pool.map(lambda j: ask(client, j[0], j[1], args.run), jobs))


if __name__ == "__main__":
    main()
