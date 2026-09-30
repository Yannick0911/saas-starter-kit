#!/usr/bin/env bash
# n8n-porte1.sh - Porte 1 (verifications qualite) via Claude Code, appelee par n8n.
#
#   start  <slug> <session_id>   lance en tache de fond (jusqu'a 3 tentatives), rend la main
#   status <slug>                 affiche l'etat en JSON
#   wait   <slug> [secondes]      attend que porte1.json ne soit plus EN_COURS (defaut 600,
#                                 max 10800), puis affiche le meme JSON que "status"
#
# Plafond par tentative : --max-turns 40, --max-budget-usd 4.
# Chaque tentative invoque, depuis ~/dev/<slug> (les sessions sont rangees par
# repertoire de travail, --resume n'y retrouve la session du build que la),
# `claude -p ... --resume <session_id>` avec le meme sandbox que le build, et lit
# .structured_output.porte1 dans le JSON renvoye sur stdout.
# VALIDEE => arret immediat. ECHEC ou sortie inexploitable => nouvelle tentative,
# jusqu'a 3 tentatives au total, puis arret sur ECHEC.
# Etat : ~/.local/state/n8n-pipeline/<slug>/porte1.json (+ porte1.pid, porte1.log :
# noms distincts de ceux du build, qui partage ce repertoire)
set -euo pipefail

# --- bootstrap node, identique a n8n-build.sh (claude pas sur le PATH d'un
#     shell non interactif lance par n8n) ---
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
POLL_STEP=15
SLUG_RE='^[a-z0-9]+(-[a-z0-9]+)*$'
MAX_ATTEMPTS=3
JSON_SCHEMA='{"type":"object","properties":{"porte1":{"type":"string","enum":["VALIDEE","ECHEC"]},"details":{"type":"string"}},"required":["porte1","details"]}'
LOOP_PROMPT="$(cat <<'PROMPT_EOF'
Verifie dans cet ordre : tests unitaires, tsc --noEmit, lint, build de
production, absence d'erreur console et d'avertissement d'hydratation
via Playwright, contraste et cibles tactiles >=44px, absence de
debordement horizontal. Corrige tout ce qui echoue. Renvoie le champ
porte1 a VALIDEE si tout est vert, ECHEC sinon, avec le detail dans
details.
PROMPT_EOF
)"

die() { local code="$1"; shift; echo "ERREUR: $*" >&2; exit "$code"; }
valid_slug() { [[ "$1" =~ $SLUG_RE ]] && (( ${#1} <= 60 )); }

# write_state <state> <attempts> <porte1|""> <details>
write_state() {
  local state="$1" attempts="$2" porte1="$3" details="$4" tmp
  tmp="$(mktemp "$S/porte1.json.XXXXXX")"
  python3 -c '
import json, sys
state, attempts, porte1, details = sys.argv[1:5]
data = {
    "state": state,
    "attempts": int(attempts),
    "porte1": porte1 if porte1 else None,
    "details": details if porte1 else "",
}
json.dump(data, sys.stdout)
' "$state" "$attempts" "$porte1" "$details" >"$tmp"
  mv -f "$tmp" "$S/porte1.json"
}

worker_alive() {
  local pid
  pid="$(cat "$S/porte1.pid" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  [[ -r "/proc/$pid/cmdline" ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -q "_worker $SLUG "
}

# run_attempt <session_id> <attempt_num> -> sets ATT_PORTE1, ATT_DETAILS
run_attempt() {
  local session_id="$1" attempt="$2" out rc porte1 details errfile
  errfile="$S/attempt_${attempt}.err"
  if out="$(cd "$dev/$SLUG" && claude -p "$LOOP_PROMPT" --resume "$session_id" \
      --settings "$SETTINGS" \
      --permission-mode dontAsk \
      --allowedTools "Bash,Read,Edit,Write" \
      --max-turns 40 \
      --max-budget-usd 4 \
      --output-format json \
      --json-schema "$JSON_SCHEMA" 2>"$errfile" </dev/null)"; then
    rc=0
  else
    rc=$?
  fi
  if (( rc != 0 )); then
    local reason is_limit err_content
    err_content=""
    [[ -f "$errfile" ]] && err_content="$(cat "$errfile" 2>/dev/null || true)"
    reason="$(python3 -c '
import json, re, sys
raw = sys.stdin.read()
reset_line = ""
for line in raw.splitlines():
    if re.search(r"(session|usage|rate) limit|resets [0-9]", line, re.I):
        reset_line = line.strip()
        break
if reset_line:
    print(reset_line[:300])
else:
    try:
        d = json.loads(raw)
        msg = d.get("result") or "; ".join(d.get("errors") or []) or d.get("subtype") or ""
    except Exception:
        msg = raw.strip()
    print(str(msg)[:300])
' <<<"$out $err_content" 2>/dev/null || true)"
    is_limit="$(python3 -c '
import re, sys
raw = sys.stdin.read()
if re.search(r"(session|usage|rate) limit|resets [0-9]", raw, re.I):
    print("1")
else:
    print("0")
' <<<"$out $err_content $reason" 2>/dev/null || echo "0")"
    if [[ "$is_limit" == "1" ]]; then
      ATT_PORTE1="NON_EXECUTEE"
      ATT_DETAILS="${reason:-limite d usage du compte atteinte}"
      echo "tentative $attempt: limite d usage detectee, pas de retry : $ATT_DETAILS" >&2
      return 0
    fi
    ATT_PORTE1="ECHEC"
    ATT_DETAILS="echec technique : claude a quitte avec le code $rc (tentative $attempt)${reason:+ : $reason}"
    echo "tentative $attempt: $ATT_DETAILS" >&2
    return 0
  fi
  if ! porte1="$(python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
    val = data["structured_output"]["porte1"]
except Exception:
    sys.exit(1)
if not isinstance(val, str) or not val:
    sys.exit(1)
print(val)
' <<<"$out" 2>>"$errfile")"; then
    ATT_PORTE1="ECHEC"
    ATT_DETAILS="sortie JSON invalide ou champ porte1 absent (tentative $attempt)"
    echo "tentative $attempt: $ATT_DETAILS" >&2
    return 0
  fi
  if [[ "$porte1" != "VALIDEE" && "$porte1" != "ECHEC" ]]; then
    ATT_PORTE1="ECHEC"
    ATT_DETAILS="valeur porte1 inattendue : $porte1 (tentative $attempt)"
    echo "tentative $attempt: $ATT_DETAILS" >&2
    return 0
  fi
  details="$(python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
    val = data.get("structured_output", {}).get("details", "")
except Exception:
    val = ""
print(val if isinstance(val, str) else "")
' <<<"$out" 2>/dev/null || true)"
  ATT_PORTE1="$porte1"
  ATT_DETAILS="$details"
}

cmd_worker() {
  SLUG="$1"; local session_id="$2"
  S="$STATE_ROOT/$SLUG"
  local attempt=0
  while (( attempt < MAX_ATTEMPTS )); do
    attempt=$((attempt + 1))
    run_attempt "$session_id" "$attempt"
    if [[ "$ATT_PORTE1" == "VALIDEE" ]] || [[ "$ATT_PORTE1" == "NON_EXECUTEE" ]] || (( attempt >= MAX_ATTEMPTS )); then
      write_state TERMINE "$attempt" "$ATT_PORTE1" "$ATT_DETAILS"
      return 0
    fi
    write_state EN_COURS "$attempt" "$ATT_PORTE1" "$ATT_DETAILS"
  done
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
  rm -f "$S"/attempt_*.err "$S/porte1.pid" "$S/porte1.log"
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
