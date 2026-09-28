#!/usr/bin/env bash
# n8n-extract-inputs.sh - extraction des sources d'un projet, appelee par n8n.
#
#   start  <slug> <site_client|-> [origine_inspiration ...]   lance en tache de fond, rend la main
#   status <slug>                                              affiche l'etat en JSON
#   wait   <slug> [secondes]                                   attend la fin (defaut 600, max 1800),
#                                                              puis affiche l'etat en JSON (code 0)
#
# Regles : origines uniquement (https://domaine.tld), validees ici en plus du noeud Code n8n.
# Pre-vol par origine : joignabilite, adresse finale apres redirection (revalidee, IP publique
# exigee), puis extraction avec l'adresse finale. Une source en echec est ignoree et signalee ;
# elle ne bloque pas les autres. Ne supprime aucun dossier d'extraction.
# Etat : ~/.local/state/n8n-pipeline/<slug>/   Extractions : ~/dev/extractions/
set -euo pipefail

TOOLS="$HOME/dev/saas-starter-kit/tools"
STATE_ROOT="$HOME/.local/state/n8n-pipeline"
BASE_DIR="$HOME/dev/extractions"
SLUG_RE='^[a-z0-9]+(-[a-z0-9]+)*$'
ORIGIN_RE='^https?://([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,24}$'
MAX_INSPIRATIONS=5
SITE_TIMEOUT=600
POLL_STEP=15

die() { local code="$1"; shift; echo "ERREUR: $*" >&2; exit "$code"; }
valid_slug() { [[ "$1" =~ $SLUG_RE ]] && (( ${#1} <= 60 )); }
valid_origin() { [[ "$1" =~ $ORIGIN_RE ]] && (( ${#1} <= 120 )); }

is_public_ip() {
  local ip="${1,,}" a b
  [[ -n "$ip" ]] || return 1
  if [[ "$ip" == *:* ]]; then
    case "$ip" in
      ::1|::|fc*|fd*|fe8*|fe9*|fea*|feb*|::ffff:*) return 1 ;;
    esac
    return 0
  fi
  [[ "$ip" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || return 1
  a=$((10#${BASH_REMATCH[1]})); b=$((10#${BASH_REMATCH[2]}))
  if (( a == 0 || a == 10 || a == 127 || a >= 224 )); then return 1; fi
  if (( a == 169 && b == 254 )); then return 1; fi
  if (( a == 172 && b >= 16 && b <= 31 )); then return 1; fi
  if (( a == 192 && b == 168 )); then return 1; fi
  if (( a == 100 && b >= 64 && b <= 127 )); then return 1; fi
  return 0
}

# preflight <origine> -> PF_STATUS (OK|INJOIGNABLE|HTTP_ERREUR|REDIRECTION_INVALIDE), PF_FINAL
preflight() {
  local out code final ip scheme rest host fo
  out="$(curl -sS -L -m 10 --max-redirs 5 --proto '=http,https' --proto-redir '=https' \
    -o /dev/null -w '%{http_code} %{url_effective} %{remote_ip}' "$1" 2>/dev/null || true)"
  code=""; final=""; ip=""
  read -r code final ip <<<"$out" || true
  code="${code:-000}"
  PF_FINAL="-"
  case "$code" in
    000) PF_STATUS="INJOIGNABLE"; return 0 ;;
    404|410|5??) PF_STATUS="HTTP_ERREUR"; return 0 ;;
  esac
  scheme="${final%%://*}"; rest="${final#*://}"; host="${rest%%[/?#]*}"
  fo="${scheme,,}://${host,,}"
  if valid_origin "$fo" && is_public_ip "$ip"; then
    PF_STATUS="OK"; PF_FINAL="$fo"
  else
    PF_STATUS="REDIRECTION_INVALIDE"
  fi
}

# record <type> <entree> <finale> <statut> <pages> <images> <dossier>
record() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$@" >> "$S/results.tsv"; }

num_or_zero() { if [[ "${1:-}" =~ ^[0-9]+$ ]]; then echo "$1"; else echo 0; fi; }

ensure_node() {
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
  if [ -s "$NVM_DIR/nvm.sh" ]; then
    # shellcheck disable=SC1091
    \. "$NVM_DIR/nvm.sh"
    nvm use default >/dev/null 2>&1 || true
  fi
  command -v node >/dev/null 2>&1 || return 1
  local major
  major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
  (( major >= 20 ))
}

run_inspiration() {
  local origin="$1" log dir pages images st
  preflight "$origin"
  if [[ "$PF_STATUS" != "OK" ]]; then record inspiration "$origin" - "$PF_STATUS" 0 0 -; return 0; fi
  n_insp=$((n_insp + 1))
  log="$S/insp_${n_insp}.log"
  if ! timeout "$SITE_TIMEOUT" "$TOOLS/extract-site.sh" "$PF_FINAL" >"$log" 2>&1 </dev/null; then
    record inspiration "$origin" "$PF_FINAL" ECHEC 0 0 -; return 0
  fi
  dir="$(sed -n 's/^Dossier : //p' "$log" | tail -n 1)"
  pages="$(num_or_zero "$(sed -n 's/^Pages crawlees : //p' "$log" | tail -n 1)")"
  images="$(num_or_zero "$(sed -n 's/^Images telechargees : //p' "$log" | tail -n 1)")"
  st=VIDE; if (( pages >= 1 && images >= 1 )); then st=OK; fi
  record inspiration "$origin" "$PF_FINAL" "$st" "$pages" "$images" "${dir:--}"
}

run_client() {
  local origin="$1" cdir log dir pages images st
  preflight "$origin"
  if [[ "$PF_STATUS" != "OK" ]]; then record client "$origin" - "$PF_STATUS" 0 0 -; return 0; fi
  if ! ensure_node; then record client "$origin" "$PF_FINAL" NODE_INDISPONIBLE 0 0 -; return 0; fi
  mkdir -p "$BASE_DIR"
  cdir="$BASE_DIR/client_${SLUG}_$(date +%Y%m%d-%H%M%S)"
  mkdir "$cdir"
  log="$S/client.log"
  if ! ( cd "$cdir" && timeout "$SITE_TIMEOUT" node "$TOOLS/extract-design-system/extract-client-content.js" "$PF_FINAL" ) >"$log" 2>&1 </dev/null; then
    record client "$origin" "$PF_FINAL" ECHEC 0 0 -; return 0
  fi
  dir="$(sed -n 's/^Dossier de sortie : //p' "$log" | tail -n 1)"
  pages="$(grep -c '^Scan (' "$log" || true)"
  images="$(num_or_zero "$(sed -n 's/^Images de reference recuperees : //p' "$log" | tail -n 1)")"
  st=VIDE
  if [[ -n "$dir" ]] && compgen -G "$dir/CONTENU_*.md" >/dev/null; then st=OK; fi
  record client "$origin" "$PF_FINAL" "$st" "$(num_or_zero "$pages")" "$images" "${dir:--}"
}

worker_alive() {
  local pid
  pid="$(cat "$S/worker.pid" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  [[ -r "/proc/$pid/cmdline" ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -q "_worker $SLUG "
}

cmd_worker() {
  SLUG="$1"; local client="$2"; shift 2
  S="$STATE_ROOT/$SLUG"; n_insp=0
  if [[ "$client" != "-" ]]; then run_client "$client"; fi
  local o
  for o in "$@"; do run_inspiration "$o"; done
  echo ok >"$S/DONE"
}

cmd_start() {
  (( $# >= 2 )) || die 2 "usage: start <slug> <site_client|-> [origine ...]"
  SLUG="$1"; local client="$2"; shift 2
  valid_slug "$SLUG" || die 2 "slug invalide"
  if [[ "$client" != "-" ]]; then valid_origin "$client" || die 2 "site client invalide"; fi
  (( $# <= MAX_INSPIRATIONS )) || die 2 "trop d'inspirations (max $MAX_INSPIRATIONS)"
  local o
  for o in "$@"; do valid_origin "$o" || die 2 "origine d'inspiration invalide"; done
  [[ -x "$TOOLS/extract-site.sh" ]] || die 3 "extract-site.sh introuvable"

  S="$STATE_ROOT/$SLUG"; mkdir -p "$S"
  if [[ ! -f "$S/DONE" ]] && worker_alive; then die 4 "extraction deja en cours pour $SLUG"; fi
  rm -f "$S/results.tsv" "$S/DONE" "$S/worker.pid" "$S/worker.log" "$S/client.log" "$S"/insp_*.log

  local self
  self="$(readlink -f "${BASH_SOURCE[0]}")"
  nohup "$self" _worker "$SLUG" "$client" "$@" >"$S/worker.log" 2>&1 </dev/null &
  echo $! >"$S/worker.pid"
  echo "STARTED $SLUG"
}

cmd_status() {
  SLUG="${1:-}"
  valid_slug "$SLUG" || die 2 "slug invalide"
  S="$STATE_ROOT/$SLUG"
  if [[ ! -f "$S/worker.pid" ]]; then echo '{"state":"ABSENT","items":[]}'; return 0; fi
  local state
  if [[ -f "$S/DONE" ]]; then state=TERMINE; elif worker_alive; then state=EN_COURS; else state=INTERROMPU; fi
  printf '{"state":"%s","items":[' "$state"
  if [[ -f "$S/results.tsv" ]]; then
    awk -F'\t' '{
      for (i = 1; i <= NF; i++) gsub("[^A-Za-z0-9._/:-]", "", $i)
      printf "%s{\"type\":\"%s\",\"input\":\"%s\",\"final\":\"%s\",\"status\":\"%s\",\"pages\":%d,\"images\":%d,\"dir\":\"%s\"}", (NR > 1 ? "," : ""), $1, $2, $3, $4, $5 + 0, $6 + 0, $7
    }' "$S/results.tsv"
  fi
  printf ']}\n'
}

cmd_wait() {
  SLUG="${1:-}"; local max="${2:-600}" waited=0 out
  valid_slug "$SLUG" || die 2 "slug invalide"
  [[ "$max" =~ ^[0-9]+$ ]] && (( max >= 1 && max <= 1800 )) || die 2 "delai invalide (1 a 1800 s)"
  while true; do
    out="$(cmd_status "$SLUG")"
    case "$out" in
      *'"state":"EN_COURS"'*) ;;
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
    *) die 2 "usage: $0 start <slug> <site_client|-> [origine ...] | status <slug> | wait <slug> [secondes]" ;;
  esac
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
