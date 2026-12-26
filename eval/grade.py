"""Grade eval/out/*.json: a run is correct when every expected number appears in the final answer.

Numbers are matched as whole tokens (commas/spaces as thousands separators removed).
Misses are listed for manual review; manual overrides go in eval/overrides.json.
"""

import json
import sys
import re
import unicodedata
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).parent
EXPECTED = {
    "q01": ["20"], "q02": ["20", "76"], "q03": ["10"], "q04": ["81", "199"], "q05": ["27"],
    "q06": ["27.8"], "q07": ["8"], "q08": ["144", "53", "41", "29", "23", "4"],
    "q09": ["144", "1269", "53", "664", "41", "472", "29", "375", "23", "460", "4", "48"],
    "q10": ["38", "231"], "q11": ["10"], "q12": ["22", "16", "13"], "q13": ["426145"],
    "q14": ["7"], "q15": ["2.9"], "q16": ["12", "8"],
    "m01": ["137"], "m02": ["atletico", "chelsea", "tottenham"], "m03": ["153"],
    "m04": ["brahim", "bellingham"], "m05": ["8"],
    "m06": ["cape verde", "croatia", "egypt", "england", "morocco", "paraguay", "senegal", "sweden",
            "switzerland", "united states"],
}


def fold(text: str) -> str:
    return unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()


def found(token: str, answer: str) -> bool:
    return token in numbers(answer) if token[0].isdigit() else token in fold(answer)


def numbers(text: str) -> set[str]:
    text = re.sub(r"(?<=\d)[,\u202f ](?=\d{3}\b)", "", text)
    found = set(re.findall(r"\d+(?:\.\d+)?", text))
    return found | {n[: n.index(".") + 2] for n in found if "." in n}  # 27.85 also matches 27.8


def main() -> None:
    overrides = json.loads((HERE / "overrides.json").read_text()) if (HERE / "overrides.json").exists() else {}
    score = defaultdict(lambda: defaultdict(list))
    misses = []
    for f in sorted((HERE / (sys.argv[1] if len(sys.argv) > 1 else "out")).glob("*.json")):
        r = json.loads(f.read_text())
        answer = " ".join(r["answer"])
        ok = all(found(n, answer) for n in EXPECTED[r["id"]]) and not r["errors"]
        ok = overrides.get(f.stem, ok)
        score[r["id"]][r["arm"]].append(ok)
        if not ok:
            misses.append((f.stem, r["truth"], answer[:300], r["errors"]))
    questions = {q["id"]: q for f in ("questions.json", "questions_multihop.json") for q in json.loads((HERE / f).read_text())}
    print("| id | trap | tables | graph |\n|---|---|---|---|")
    totals = defaultdict(int)
    for qid in sorted(score):
        cells = []
        for arm in ("tables", "graph"):
            runs = score[qid][arm]
            totals[arm] += sum(runs)
            cells.append(f"{sum(runs)}/{len(runs)}")
        print(f"| {qid} | {'yes' if questions[qid]['trap'] else ''} | {cells[0]} | {cells[1]} |")
    n = sum(len(score[q]["tables"]) for q in score)
    print(f"\nTOTAL tables {totals['tables']}/{n}  graph {totals['graph']}/{n}\n")
    for stem, truth, answer, errors in misses:
        print(f"--- MISS {stem} | truth: {truth}\n{answer}\n{errors or ''}")


if __name__ == "__main__":
    main()
