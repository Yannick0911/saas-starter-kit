#!/usr/bin/env bash
# test-n8n-build.sh - tests du build en deux phases (etape 9.1) de n8n-build.sh.
# HOME jetable + faux "claude" : aucun vrai claude -p, aucun n8n, aucun Notion, aucun agy.
# Usage : tools/test-n8n-build.sh   (code 0 si tout passe)
set -uo pipefail
KIT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SCRIPT="$KIT/tools/n8n-build.sh"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T"
mkdir -p "$T/.local/bin"  # n8n-build.sh le place en tete du PATH : le faux claude gagne

# Faux claude. Phase detectee par "PHASE A" / "PHASE B" dans le prompt ; comportement par
# FAKE_A / FAKE_B = ok | max_turns | quota ; FAKE_BRIEF remplace le brief ecrit par A.
cat > "$T/.local/bin/claude" <<'FAKE'
#!/usr/bin/env bash
prompt="$2"; mt=""; mb=""
while [ $# -gt 0 ]; do
  case "$1" in --max-turns) mt="$2" ;; --max-budget-usd) mb="$2" ;; esac
  shift
done
case "$prompt" in *"PHASE A"*) ph=A ;; *"PHASE B"*) ph=B ;; *) ph=X ;; esac
echo "$ph $mt $mb kit=$([ -d src/components/motion-kit ] && echo oui || echo non)" >> "$FAKE_LOG"
emit() { printf '{"type":"result","subtype":"%s","is_error":%s,"session_id":"%s","num_turns":%s,"total_cost_usd":%s,"result":"%s"}\n' "$@"; }
var="FAKE_$ph"; mode="${!var:-ok}"
default='{"images":[{"id":"hero_01","filename":"hero_01.jpg"}]}'
if [ "$ph" = A ]; then
  case "$mode" in
    ok) mkdir -p docs; echo "# direction" > DESIGN_DIRECTION.md
        printf '%s' "${FAKE_BRIEF:-$default}" > docs/brief-visuel.json
        emit success false sess-A 10 1.5 "A done" ;;
    max_turns) emit error_max_turns true sess-A 60 4.0 "Reached max turns" ;;
    quota) emit success true sess-A 3 0.2 "You've hit your session limit - resets 9:50pm" ;;
  esac
else
  emit success false "sess-$ph" 100 3.0 "$ph done"
fi
FAKE
chmod +x "$T/.local/bin/claude"

PASS=0; FAIL=0
ok() { echo "PASS $1"; PASS=$((PASS + 1)); }
ko() { echo "FAIL $1 :: $2"; FAIL=$((FAIL + 1)); }
eq() { if [ "$2" = "$3" ]; then ok "$1"; else ko "$1" "attendu [$3] obtenu [$2]"; fi; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) ko "$1" "[$3] absent de [${2:0:150}]" ;; esac; }
hasnt() { case "$2" in *"$3"*) ko "$1" "[$3] present dans [${2:0:150}]" ;; *) ok "$1" ;; esac; }

S=test-slug; P="$T/dev/$S"; ST="$T/.local/state/n8n-pipeline/$S"; export FAKE_LOG="$T/calls.log"
fresh() {
  rm -rf "$T/dev" "$T/.local/state" "$T/.config" "$T/canary" "$T/mk"
  mkdir -p "$P/src/components" "$T/mk" "$ST"
  echo "export const A = 1" > "$T/mk/a.tsx"
  printf '# Brief initial\n\n## Entreprise\n\nAcme\n' > "$P/BRIEF_INITIAL.md"
  echo rapport > "$T/rapport.md"; echo blueprint > "$T/bp.md"; : > "$FAKE_LOG"
  unset FAKE_A FAKE_B FAKE_BRIEF BUILD_FROM
  export MIN_FREE_GB=0 MOTION_KIT_SRC="$T/mk"
}
conf() { mkdir -p "$T/.config/n8n-pipeline"; printf '%s\n' "$1" > "$T/.config/n8n-pipeline/pipeline.conf"; }
work() { "$SCRIPT" _worker "$S" "$T/rapport.md" "$T/bp.md" > "$ST/worker.log" 2>&1; }
bj() { jq -r "$1" "$ST/build.json" 2>/dev/null; }
calls() { tr '\n' '|' < "$FAKE_LOG"; }
wlog() { cat "$ST/worker.log"; }

echo "# config pipeline.conf"
fresh; work
hasnt "conf absente : pas de WARN" "$(wlog)" WARN
fresh; conf "GEMINI_IMAGES=off"; work
hasnt "conf off : pas de WARN" "$(wlog)" WARN
fresh; conf "GEMINI_CRITIC=yes"; work
hasnt "valeur hors on|off = off : pas de WARN" "$(wlog)" WARN
fresh; conf "GEMINI_IMAGES=on"; work
has "conf on : ignore avec WARN" "$(wlog)" "WARN"
has "conf on : le build tourne quand meme (B lance)" "$(calls)" "B 300 16"
fresh; mkdir "$T/canary"; conf "GEMINI_IMAGES=on; rm -rf $T/canary"; work
eq "injection : rien n'est execute" "$([ -d "$T/canary" ] && echo present || echo supprime)" present
hasnt "injection : valeur invalide = off" "$(wlog)" WARN

echo "# succes A+B"
fresh; work
eq "succes : exactement les 7 champs" "$(jq -c 'keys' "$ST/build.json")" '["is_error","num_turns","result","session_id","state","subtype","total_cost_usd"]'
eq "succes : state" "$(bj .state)" TERMINE
eq "succes : session de B" "$(bj .session_id)" sess-B
eq "succes : cout A+B" "$(bj .total_cost_usd)" 4.5
eq "succes : tours A+B" "$(bj .num_turns)" 110
eq "succes : is_error de B" "$(bj .is_error)" false
eq "succes : subtype de B" "$(bj .subtype)" success
eq "succes : result de B" "$(bj .result)" "B done"
eq "succes : plafonds A puis B, kit copie avant B" "$(calls)" "A 60 4 kit=non|B 300 16 kit=oui|"
eq "succes : motion-kit copie par le script" "$(cat "$P/src/components/motion-kit/a.tsx")" "export const A = 1"
eq "succes : phase.json A ok" "$(jq -r .A.status "$ST/phase.json")" ok

echo "# A incomplete : B jamais lance, subtype phase_a_incomplete"
for brief in '{"images":[{"id":"x","filename":"../x.jpg"}]}' '{"images":[]}' \
  '{"images":[{"id":"a","filename":"a.jpg"},{"id":"a","filename":"b.jpg"}]}'; do
  fresh; FAKE_BRIEF="$brief" work
  eq "brief $brief : B non lance" "$(calls)" "A 60 4 kit=non|"
  eq "brief $brief : subtype" "$(bj .subtype)" phase_a_incomplete
  eq "brief $brief : is_error" "$(bj .is_error)" true
done
fresh; FAKE_BRIEF='{"images":[{"id":"x","filename":"../x.jpg"}]}' work
has "filename refuse : raison dans result" "$(bj .result)" "filename"
fresh; FAKE_A=max_turns work
eq "A max-turns : B non lance" "$(calls)" "A 60 4 kit=non|"
eq "A max-turns : subtype phase_a_incomplete (pas error_max_turns)" "$(bj .subtype)" phase_a_incomplete
eq "A max-turns : is_error" "$(bj .is_error)" true
has "A max-turns : dernier message de claude" "$(bj .result)" "Reached max turns"
eq "A max-turns : session de A" "$(bj .session_id)" sess-A
fresh; rm -rf "$P/src/components"; work
eq "src/components absent : B non lance" "$(calls)" "A 60 4 kit=non|"
has "src/components absent : raison" "$(bj .result)" "src/components"

echo "# A bloque par quota"
fresh; FAKE_A=quota work
eq "A quota : B non lance" "$(calls)" "A 60 4 kit=non|"
eq "A quota : subtype brut conserve" "$(bj .subtype)" success
eq "A quota : is_error" "$(bj .is_error)" true
has "A quota : message brut conserve" "$(bj .result)" "session limit"

echo "# BUILD_FROM=B"
fresh; work; : > "$FAKE_LOG"; BUILD_FROM=B work
eq "BUILD_FROM=B : seul B tourne" "$(calls)" "B 300 16 kit=oui|"
eq "BUILD_FROM=B : cout A+B conserve" "$(bj .total_cost_usd)" 4.5
fresh; BUILD_FROM=B work
eq "BUILD_FROM=B sans phase.json : A tourne" "$(calls)" "A 60 4 kit=non|B 300 16 kit=oui|"

echo "# preflight"
fresh; MIN_FREE_GB=999999 work
eq "disque insuffisant : claude non lance" "$(calls)" ""
eq "disque insuffisant : is_error" "$(bj .is_error)" true
eq "disque insuffisant : subtype" "$(bj .subtype)" preflight_failed
has "disque insuffisant : raison" "$(bj .result)" "espace"
fresh; MOTION_KIT_SRC="$T/absent" work
eq "motion-kit absent : claude non lance" "$(calls)" ""
eq "motion-kit absent : subtype" "$(bj .subtype)" preflight_failed
has "motion-kit absent : raison" "$(bj .result)" "motion-kit"

echo "# prompts"
fresh; out="$("$SCRIPT" prompt "$S" "$T/rapport.md" "$T/bp.md" 2>&1)"
has "prompt : phase A" "$out" "PHASE A"
has "prompt : phase B" "$out" "PHASE B"
has "prompt : brief-visuel.json" "$out" "docs/brief-visuel.json"
has "prompt : composants motion-kit" "$out" "src/components/motion-kit/"

echo "PASS=$PASS FAIL=$FAIL"
exit $((FAIL > 0))
