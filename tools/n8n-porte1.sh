#!/usr/bin/env bash
# n8n-porte1.sh - Porte 1 objective (contrôle technique) via Claude Code sandboxé, appelée par n8n.
#
# Interface conservée :
#   start  <slug> <session_id>   lance le worker en tâche de fond, rend la main
#   status <slug>                 affiche l'état en JSON (state, attempts, porte1, details)
#   wait   <slug> [secondes]      attend que porte1.json ne soit plus EN_COURS (défaut 600,
#                                 max 10800), puis affiche le même JSON que "status"
#
# Logique interne objective :
#   a. Garde statique (porte1-static-guard.sh) : détecte scripts malveillants, hooks, dépendances
#   b. Appel claude -p neuf (pas de --resume), sandbox identique au build,
#      --allowedTools "Bash,Read", --max-turns 15, --max-budget-usd 1,
#      prompt : « Exécute exactement bash scripts/porte1-check.sh depuis la racine du projet, sans rien corriger ni modifier d'autre, puis réponds par OK. »
#   c. Le verdict provient de .porte1/verdict.txt lu par l'hôte, jamais de Claude
#   d. VALIDEE => arrêt immédiat. ECHEC => au plus 2 tours de correction via claude -p --resume
#      (max-turns 40, max-budget-usd 4) avec la liste des FAIL et rien d'autre, puis nouvelle vérification.
#   Détection limite d'usage : porte1 = NON_EXECUTEE (pas de nouvel essai).
#   À la fin (états TERMINE), enregistre le bilan dans ~/.local/state/n8n-pipeline/ledger.jsonl.
set -euo pipefail

# --- bootstrap node, identique à n8n-build.sh ---
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  nvm use default >/dev/null 2>&1 || true
fi
export PATH="$HOME/.local/bin:$PATH"
export PONYTAIL_DEFAULT_MODE="off"

dev="$HOME/dev"
kit_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SETTINGS="$kit_dir/tools/n8n-sandbox-settings.json"
STATE_ROOT="$HOME/.local/state/n8n-pipeline"
POLL_STEP="${PORTE1_POLL_STEP:-5}"
SLUG_RE='^[a-z0-9]+(-[a-z0-9]+)*$'
MAX_CORRECTIONS=2

CHECK_PROMPT="Exécute exactement bash scripts/porte1-check.sh depuis la racine du projet, sans rien corriger ni modifier d'autre, puis réponds par OK."

die() { local code="$1"; shift; echo "ERREUR: $*" >&2; exit "$code"; }
valid_slug() { [[ "$1" =~ $SLUG_RE ]] && (( ${#1} <= 60 )); }

# write_state <state> <attempts> <porte1|""> <details>
write_state() {
  local state="$1" attempts="$2" porte1="$3" details="$4" tmp
  tmp="$(mktemp "$S/porte1.json.XXXXXX")"
  python3 - "$state" "$attempts" "$porte1" "$details" << 'PYEOF' > "$tmp"
import json, sys
state, attempts, porte1, details = sys.argv[1:5]
data = {
    "state": state,
    "attempts": int(attempts),
    "porte1": porte1 if porte1 else None,
    "details": details if porte1 else "",
}
json.dump(data, sys.stdout)
PYEOF
  mv -f "$tmp" "$S/porte1.json"
}

# append_ledger <slug> <duration_sec> <total_calls>
append_ledger() {
  local slug="$1" p1_duration="$2" p1_calls="$3"
  python3 - "$slug" "$STATE_ROOT" "$p1_duration" "$p1_calls" << 'PYEOF' || true
import json, os, sys
from datetime import datetime, timezone

slug, state_root, p1_duration, p1_calls = sys.argv[1:5]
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

ledger_file = os.path.join(state_root, "ledger.jsonl")
try:
    with open(ledger_file, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")
except Exception as e:
    sys.stderr.write(f"Avertissement ledger: {e}\n")
PYEOF
}

worker_alive() {
  local pid
  pid="$(cat "$S/porte1.pid" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  [[ -r "/proc/$pid/cmdline" ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -q "_worker $SLUG "
}

check_usage_limit() {
  local raw="$1"
  python3 - "$raw" << 'PYEOF' 2>/dev/null
import re, sys
raw = sys.argv[1] if len(sys.argv) > 1 else ""
if re.search(r"(session|usage|rate) limit|resets [0-9]", raw, re.I):
    sys.exit(0)
sys.exit(1)
PYEOF
}

extract_limit_reason() {
  local raw="$1"
  python3 - "$raw" << 'PYEOF' 2>/dev/null
import re, sys
raw = sys.argv[1] if len(sys.argv) > 1 else ""
for line in raw.splitlines():
    if re.search(r"(session|usage|rate) limit|resets [0-9]", line, re.I):
        print(line.strip()[:300])
        sys.exit(0)
print("limite d usage du compte atteinte")
PYEOF
}

# run_check_call <call_index> -> sets VERDICT, DETAILS, FAILS_LIST, IS_LIMIT
run_check_call() {
  local call_idx="$1"
  local project_path="$dev/$SLUG"
  local errfile="$S/check_${call_idx}.err"
  local outfile="$S/check_${call_idx}.out"
  local guard_log="$S/guard_${call_idx}.log"

  VERDICT=""
  DETAILS=""
  FAILS_LIST=""
  IS_LIMIT="0"

  # a. Garde statique
  local guard_fails=()
  if ! "$kit_dir/tools/porte1-static-guard.sh" "$project_path" > "$guard_log" 2>&1; then
    while IFS= read -r line; do
      [[ "$line" =~ ^FAIL: ]] && guard_fails+=("$line")
    done < "$guard_log"
  fi

  # b. Appel claude -p neuf (pas de --resume)
  local rc=0 out=""
  if out="$(cd "$project_path" && claude -p "$CHECK_PROMPT" \
      --settings "$SETTINGS" \
      --permission-mode dontAsk \
      --allowedTools "Bash,Read" \
      --max-turns 15 \
      --max-budget-usd 1 \
      --output-format json 2>"$errfile" </dev/null)"; then
    rc=0
  else
    rc=$?
  fi
  echo "$out" > "$outfile"

  local err_content=""
  [[ -f "$errfile" ]] && err_content="$(cat "$errfile" 2>/dev/null || true)"

  # Détection limite d'usage
  if check_usage_limit "$out $err_content"; then
    IS_LIMIT="1"
    VERDICT="NON_EXECUTEE"
    DETAILS="$(extract_limit_reason "$out $err_content")"
    return 0
  fi

  # c. Le verdict provient de .porte1/verdict.txt lu par l'hôte
  local verdict_file="$project_path/.porte1/verdict.txt"
  local report_file="$project_path/.porte1/report.json"
  local v_txt=""
  [[ -f "$verdict_file" ]] && v_txt="$(tr -d ' \r\n' < "$verdict_file")"

  # Analyse des échecs depuis report.json
  local report_fails=""
  if [[ -f "$report_file" ]]; then
    report_fails=$(python3 - "$report_file" << 'PYEOF'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        data = json.load(f)
    checks = data.get("checks", [])
    fails = [f"FAIL: [{c.get('id')}] {c.get('name')}: {c.get('details')}" for c in checks if c.get("status") == "FAIL"]
    print("\n".join(fails))
except Exception as e:
    print(f"FAIL: [report] Erreur lecture report.json: {e}")
PYEOF
)
  fi

  # Agrégation des FAILs
  local all_fails=""
  if (( ${#guard_fails[@]} > 0 )); then
    all_fails="$(printf "%s\n" "${guard_fails[@]}")"
  fi
  if [[ -n "$report_fails" ]]; then
    if [[ -n "$all_fails" ]]; then
      all_fails="$all_fails"$'\n'"$report_fails"
    else
      all_fails="$report_fails"
    fi
  fi

  if (( rc != 0 )) && [[ -z "$all_fails" ]]; then
    all_fails="FAIL: [claude_execution] Claude a quitté avec le code $rc lors de l exécution du script de contrôle (voir $errfile)"
  fi

  if [[ "$v_txt" == "VALIDEE" ]] && (( ${#guard_fails[@]} == 0 )); then
    VERDICT="VALIDEE"
    DETAILS="Toutes les vérifications objectives ont réussi"
    if [[ -f "$report_file" ]]; then
      DETAILS=$(python3 - "$report_file" << 'PYEOF'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        data = json.load(f)
    st = data.get("stats", {})
    print(f"Vérifications réussies (PASS={st.get('passes', 0)}, WARN={st.get('warns', 0)})")
except Exception:
    print("Vérifications réussies")
PYEOF
)
    fi
    FAILS_LIST=""
  else
    VERDICT="ECHEC"
    FAILS_LIST="$all_fails"
    DETAILS="$(echo "$all_fails" | head -n 3 | tr '\n' ';' | sed 's/;$/ /')"
    if [[ -z "${DETAILS// /}" ]]; then
      DETAILS="Échec des contrôles techniques Porte 1"
    fi
  fi
}

# run_correction_call <session_id> <round> <fails_prompt> -> sets IS_LIMIT, CORRECTION_DETAILS
run_correction_call() {
  local session_id="$1" round="$2" fails_prompt="$3"
  local project_path="$dev/$SLUG"
  local errfile="$S/correction_${round}.err"
  local outfile="$S/correction_${round}.out"

  IS_LIMIT="0"
  CORRECTION_DETAILS=""

  local rc=0 out=""
  if out="$(cd "$project_path" && claude -p "$fails_prompt" --resume "$session_id" \
      --settings "$SETTINGS" \
      --permission-mode dontAsk \
      --allowedTools "Bash,Read,Edit,Write" \
      --max-turns 40 \
      --max-budget-usd 4 \
      --output-format json 2>"$errfile" </dev/null)"; then
    rc=0
  else
    rc=$?
  fi
  echo "$out" > "$outfile"

  local err_content=""
  [[ -f "$errfile" ]] && err_content="$(cat "$errfile" 2>/dev/null || true)"

  if check_usage_limit "$out $err_content"; then
    IS_LIMIT="1"
    CORRECTION_DETAILS="$(extract_limit_reason "$out $err_content")"
    return 0
  fi

  CORRECTION_DETAILS="Tour de correction $round terminé (code $rc)"
}

cmd_worker() {
  SLUG="$1"; local session_id="$2"
  S="$STATE_ROOT/$SLUG"
  mkdir -p "$S"
  local t0_porte1
  t0_porte1=$(date +%s)
  local total_calls=0
  local correction_rounds=0

  # 1. Première vérification objective (neuve)
  total_calls=$((total_calls + 1))
  run_check_call "$total_calls"

  if [[ "$IS_LIMIT" == "1" ]]; then
    write_state TERMINE "$total_calls" "NON_EXECUTEE" "$DETAILS"
    local t1_porte1
    t1_porte1=$(date +%s)
    append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
    return 0
  fi

  if [[ "$VERDICT" == "VALIDEE" ]]; then
    write_state TERMINE "$total_calls" "VALIDEE" "$DETAILS"
    local t1_porte1
    t1_porte1=$(date +%s)
    append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
    return 0
  fi

  # ECHEC : au plus 2 tours de correction, chacun un claude -p --resume
  while (( correction_rounds < MAX_CORRECTIONS )); do
    correction_rounds=$((correction_rounds + 1))
    write_state EN_COURS "$total_calls" "ECHEC" "Correction tour $correction_rounds en cours : $DETAILS"

    # Appel de correction avec la liste des FAIL et rien d'autre
    total_calls=$((total_calls + 1))
    run_correction_call "$session_id" "$correction_rounds" "$FAILS_LIST"

    if [[ "$IS_LIMIT" == "1" ]]; then
      write_state TERMINE "$total_calls" "NON_EXECUTEE" "$CORRECTION_DETAILS"
      local t1_porte1
      t1_porte1=$(date +%s)
      append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
      return 0
    fi

    # Nouvelle vérification objective
    total_calls=$((total_calls + 1))
    run_check_call "$total_calls"

    if [[ "$IS_LIMIT" == "1" ]]; then
      write_state TERMINE "$total_calls" "NON_EXECUTEE" "$DETAILS"
      local t1_porte1
      t1_porte1=$(date +%s)
      append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
      return 0
    fi

    if [[ "$VERDICT" == "VALIDEE" ]]; then
      write_state TERMINE "$total_calls" "VALIDEE" "$DETAILS"
      local t1_porte1
      t1_porte1=$(date +%s)
      append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
      return 0
    fi
  done

  # Après 2 tours de correction, si toujours en échec
  write_state TERMINE "$total_calls" "ECHEC" "$DETAILS"
  local t1_porte1
  t1_porte1=$(date +%s)
  append_ledger "$SLUG" "$((t1_porte1 - t0_porte1))" "$total_calls"
  return 0
}

cmd_start() {
  (( $# == 2 )) || die 2 "usage: start <slug> <session_id>"
  SLUG="$1"; local session_id="$2"
  valid_slug "$SLUG" || die 2 "slug invalide"
  [[ -n "$session_id" ]] || die 2 "session_id vide"
  command -v claude >/dev/null 2>&1 || die 3 "claude introuvable dans le PATH"
  command -v python3 >/dev/null 2>&1 || die 3 "python3 introuvable dans le PATH"
  [[ -d "$dev/$SLUG" ]] || die 3 "projet introuvable : $dev/$SLUG"

  S="$STATE_ROOT/$SLUG"; mkdir -p "$S"
  if worker_alive; then die 4 "porte1 deja en cours pour $SLUG"; fi
  rm -f "$S"/check_*.err "$S"/check_*.out "$S"/correction_*.err "$S"/correction_*.out "$S/porte1.pid" "$S/porte1.log"
  write_state EN_COURS 0 "" ""

  local self
  self="$(readlink -f "${BASH_SOURCE[0]}")"
  nohup "$self" _worker "$SLUG" "$session_id" >"$S/porte1.log" 2>&1 </dev/null &
  echo $! >"$S/porte1.pid"
  echo "STARTED $SLUG"
}

cmd_status() {
  SLUG="${1:-}"
  valid_slug "$SLUG" || die 2 "slug invalide"
  S="$STATE_ROOT/$SLUG"
  [[ -f "$S/porte1.json" ]] || die 3 "aucun etat pour $SLUG (lancez 'start' d'abord)"
  cat "$S/porte1.json"
}

cmd_wait() {
  SLUG="${1:-}"; local max="${2:-600}" waited=0 out
  valid_slug "$SLUG" || die 2 "slug invalide"
  [[ "$max" =~ ^[0-9]+$ ]] && (( max >= 1 && max <= 10800 )) || die 2 "delai invalide (1 a 10800 s)"
  while true; do
    out="$(cmd_status "$SLUG")"
    case "$out" in
      *'"state": "EN_COURS"'*) ;;
      *) echo "$out"; return 0 ;;
    esac
    if (( waited >= max )); then echo "$out"; return 0; fi
    echo -n . >&2
    sleep "$POLL_STEP"; waited=$((waited + POLL_STEP))
  done
}

main() {
  case "${1:-}" in
    start) shift; cmd_start "$@" ;;
    status) shift; cmd_status "$@" ;;
    wait) shift; cmd_wait "$@" ;;
    _worker) shift; cmd_worker "$@" ;;
    *) die 2 "usage: $0 start <slug> <session_id> | status <slug> | wait <slug> [secondes]" ;;
  esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
