#!/usr/bin/env bash
# tools/n8n-ledger.sh — Consultation et gestion du journal des coûts du pipeline n8n.
# Usage:
#   n8n-ledger.sh show [fichier_ledger]   Affiche les 10 dernières entrées sous forme de tableau
#   n8n-ledger.sh add <slug> [duree_p1] [appels_p1]  Ajoute manuellement une entrée à partir des fichiers d'état
set -euo pipefail

STATE_ROOT="${N8N_STATE_ROOT:-$HOME/.local/state/n8n-pipeline}"
DEFAULT_LEDGER="$STATE_ROOT/ledger.jsonl"

cmd_show() {
  local ledger_file="${1:-$DEFAULT_LEDGER}"
  if [[ ! -f "$ledger_file" ]] || [[ ! -s "$ledger_file" ]]; then
    echo "Aucune entrée dans le journal des coûts ($ledger_file)."
    return 0
  fi

  python3 - "$ledger_file" << 'PYEOF'
import json, sys

ledger_path = sys.argv[1]
entries = []
with open(ledger_path, "r", encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            entries.append(json.loads(line))
        except Exception:
            continue

recent = entries[-10:] if len(entries) > 10 else entries

header = f"{'DATE (UTC)':<20} | {'SLUG':<24} | {'BUILD $':<10} | {'TOURS':<6} | {'SUBTYPE':<14} | {'P1 VERDICT':<11} | {'P1 APP':<7} | {'P1 DURÉE':<9}"
sep = "-" * len(header)

print(sep)
print(header)
print(sep)

for e in recent:
    date_str = str(e.get("date", ""))[:19].replace("T", " ")
    slug = str(e.get("slug", ""))[:24]
    
    b = e.get("build") or {}
    cost = b.get("cout")
    cost_str = f"${cost:.4f}" if isinstance(cost, (int, float)) else "-"
    turns = str(b.get("tours") if b.get("tours") is not None else "-")
    subtype = str(b.get("subtype") or "-")[:14]
    
    p = e.get("porte1") or {}
    p1_v = str(p.get("verdict") or "-")[:11]
    p1_app = str(p.get("nombre_d_appels") if p.get("nombre_d_appels") is not None else "-")
    p1_dur = f"{p.get('duree')}s" if p.get("duree") is not None else "-"
    
    print(f"{date_str:<20} | {slug:<24} | {cost_str:<10} | {turns:<6} | {subtype:<14} | {p1_v:<11} | {p1_app:<7} | {p1_dur:<9}")

print(sep)
print(f"Total affiché : {len(recent)} / {len(entries)} entrée(s)")
PYEOF
}

cmd_add() {
  local slug="$1"
  local p1_duration="${2:-0}"
  local p1_calls="${3:-1}"
  local ledger_file="${4:-$DEFAULT_LEDGER}"

  python3 - "$slug" "$STATE_ROOT" "$p1_duration" "$p1_calls" "$ledger_file" << 'PYEOF'
import json, os, sys
from datetime import datetime, timezone

slug, state_root, p1_duration, p1_calls, ledger_file = sys.argv[1:6]
slug_dir = os.path.join(state_root, slug)
build_file = os.path.join(slug_dir, "build.json")
p1_file = os.path.join(slug_dir, "porte1.json")

build_data = {}
if os.path.isfile(build_file):
    try:
        with open(build_file, "r", encoding="utf-8") as f:
            build_data = json.load(f)
    except Exception:
        pass

p1_data = {}
if os.path.isfile(p1_file):
    try:
        with open(p1_file, "r", encoding="utf-8") as f:
            p1_data = json.load(f)
    except Exception:
        pass

entry = {
    "slug": slug,
    "date": datetime.now(timezone.utc).isoformat(),
    "build": {
        "cout": build_data.get("total_cost_usd"),
        "tours": build_data.get("num_turns"),
        "duree": build_data.get("duration_seconds"),
        "subtype": build_data.get("subtype"),
        "session": build_data.get("session_id")
    },
    "porte1": {
        "verdict": p1_data.get("porte1"),
        "nombre_d_appels": int(p1_calls) if str(p1_calls).isdigit() else p1_data.get("attempts"),
        "duree": int(p1_duration) if str(p1_duration).isdigit() else None
    },
    "gemini": None
}

os.makedirs(os.path.dirname(os.path.abspath(ledger_file)), exist_ok=True)
with open(ledger_file, "a", encoding="utf-8") as f:
    f.write(json.dumps(entry, ensure_ascii=False) + "\n")
print(f"Entrée ajoutée au journal : {slug} -> {ledger_file}")
PYEOF
}

main() {
  case "${1:-show}" in
    show) shift; cmd_show "$@" ;;
    add) shift; cmd_add "$@" ;;
    *) echo "Usage: $0 show [fichier_ledger] | add <slug> [duree_p1] [appels_p1]" >&2; exit 2 ;;
  esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
