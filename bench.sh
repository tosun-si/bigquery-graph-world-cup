#!/usr/bin/env bash
# Usage: ./bench.sh <sql file with @DEPTH@> <depth> <label>  → one CSV line: label,depth,status,elapsed_s,bytes,slot_ms,result
set -u
file=$1 depth=$2 label=$3
job="bench_${label}_d${depth}_$(date +%s)_$RANDOM"
sql=$(sed "s/@DEPTH@/${depth}/g" "$file")
out=$(echo "$sql" | bq query --use_legacy_sql=false --nouse_cache --job_id="$job" --format=csv 2>&1 | grep -v Waiting)
stats=$(bq --location=europe-west1 --format=json show -j "$job" 2>/dev/null)
python3 - "$label" "$depth" "$out" "$stats" <<'PY'
import json, sys
label, depth, out, raw = sys.argv[1:]
try:
    j = json.loads(raw); s = j["statistics"]; q = s.get("query", {})
    el = (int(s["endTime"]) - int(s["startTime"])) / 1000
    err = j["status"].get("errorResult", {}).get("message", "")
    status = "ERROR: " + err[:160] if err else "OK"
    print(f'{label},{depth},{status},{el},{q.get("totalBytesProcessed") or s.get("totalBytesProcessed")},{q.get("totalSlotMs") or s.get("totalSlotMs")},"{out.strip().replace(chr(10), " ")[:200] if not err else ""}"')
except Exception as e:
    print(f"{label},{depth},NOSTATS,,,,\"{out[:200]}\"")
PY
