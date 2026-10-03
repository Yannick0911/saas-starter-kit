#!/usr/bin/env bash
# Initialise ~/dev/<slug> a partir du starter kit (regles agent + depot git).
# Relancable sans risque : ne supprime rien, n'ecrase rien, ne commite que ce qu'il ajoute.
set -euo pipefail

slug="${1:-}"
if [[ ! "$slug" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || (( ${#slug} > 60 )); then
  echo "ERREUR: slug invalide" >&2
  exit 2
fi

dev="$HOME/dev"
kit="$dev/saas-starter-kit"
dir="$dev/$slug"
# Source du skill impeccable : le kit lui-meme, comme .agents/rules/ et
# .pre-commit-config.yaml (plus SoutraFood, cf. historique de ce fichier).
impeccable_src="$kit/.claude/skills/impeccable"
impeccable_agents_src="$kit/.claude/agents"
# Binaire (~16 Mo) partage une seule fois sur la machine : c'est le meme chemin que
# scripts/impeccable (le wrapper du skill) essaie deja en repli quand aucun binaire
# n'est present a cote de lui (cf. ~/.impeccable/bin/impeccable dans son code).
impeccable_home_bin="$HOME/.impeccable/bin/impeccable"

if [[ ! -d "$kit/.agents/rules" ]]; then
  echo "ERREUR: starter kit introuvable: $kit" >&2
  exit 3
fi
if [[ ! -f "$impeccable_src/SKILL.md" ]]; then
  echo "ERREUR: skill impeccable introuvable dans le kit: $impeccable_src (SKILL.md manquant)" >&2
  exit 4
fi

mkdir -p "$dir/.agents/rules"
copied=()
for f in "$kit"/.agents/rules/*.md; do
  rel=".agents/rules/$(basename "$f")"
  if [[ ! -e "$dir/$rel" ]]; then
    cp "$f" "$dir/$rel"
    copied+=("$rel")
  fi
done

# --- Skills du kit : copies de facon idempotente par projet, le binaire scripts/bin/ (gros) exclu ---
if [[ -d "$kit/.claude/skills" ]]; then
  for skill_dir in "$kit/.claude/skills"/*; do
    [[ -d "$skill_dir" ]] || continue
    skill_name=$(basename "$skill_dir")
    while IFS= read -r -d '' f; do
      rel=".claude/skills/$skill_name/${f#"$skill_dir"/}"
      mkdir -p "$dir/$(dirname "$rel")"
      if [[ ! -e "$dir/$rel" ]]; then
        cp "$f" "$dir/$rel"
        copied+=("$rel")
      fi
    done < <(find "$skill_dir" -path "$skill_dir/scripts/bin" -prune -o -type f -print0)
  done
fi

mkdir -p "$dir/.claude/agents"
if [[ -d "$kit/.claude/agents" ]]; then
  for f in "$kit/.claude/agents"/*.md; do
    [[ -e "$f" ]] || continue
    rel=".claude/agents/$(basename "$f")"
    if [[ ! -e "$dir/$rel" ]]; then
      cp "$f" "$dir/$rel"
      copied+=("$rel")
    fi
  done
fi

# --- Copies reelles depuis references-maison ---
da_refs_dir=".claude/skills/direction-artistique-premium/references"
mkdir -p "$dir/$da_refs_dir"
if [[ -f "$HOME/dev/references-maison/gout/JUGE_YANNICK.md" && ! -e "$dir/$da_refs_dir/JUGE_YANNICK.md" ]]; then
  cp "$HOME/dev/references-maison/gout/JUGE_YANNICK.md" "$dir/$da_refs_dir/JUGE_YANNICK.md"
  copied+=("$da_refs_dir/JUGE_YANNICK.md")
fi
if [[ -f "$HOME/dev/references-maison/gout/GOUT.md" && ! -e "$dir/$da_refs_dir/GOUT.md" ]]; then
  cp "$HOME/dev/references-maison/gout/GOUT.md" "$dir/$da_refs_dir/GOUT.md"
  copied+=("$da_refs_dir/GOUT.md")
fi

if [[ ! -x "$impeccable_home_bin" ]]; then
  # Le kit ne fournit pas scripts/bin/ (meme regle que par projet), donc rien a
  # copier ici : scripts/impeccable telecharge lui-meme ce binaire au premier
  # lancement (reseau requis) via sa propre chaine de repli.
  echo "INFO: binaire impeccable absent de $impeccable_home_bin ; scripts/impeccable le telechargera au premier lancement, ou definir IMPECCABLE_BIN." >&2
fi

# --- Hook pre-commit (gitleaks), meme modele idempotent que .agents/rules ---
if [[ -f "$kit/.pre-commit-config.yaml" ]] && [[ ! -e "$dir/.pre-commit-config.yaml" ]]; then
  cp "$kit/.pre-commit-config.yaml" "$dir/.pre-commit-config.yaml"
  copied+=(".pre-commit-config.yaml")
fi

# --- Script de verification visuelle : copie tools/visual-check.sh vers scripts/visual-check.sh ---
mkdir -p "$dir/scripts"
if [[ -f "$kit/tools/visual-check.sh" ]] && [[ ! -e "$dir/scripts/visual-check.sh" ]]; then
  cp "$kit/tools/visual-check.sh" "$dir/scripts/visual-check.sh"
  chmod +x "$dir/scripts/visual-check.sh"
  copied+=("scripts/visual-check.sh")
fi

# --- Script de controle objectif Porte 1 : copie tools/porte1-check.sh vers scripts/porte1-check.sh ---
if [[ -f "$kit/tools/porte1-check.sh" ]] && [[ ! -e "$dir/scripts/porte1-check.sh" ]]; then
  cp "$kit/tools/porte1-check.sh" "$dir/scripts/porte1-check.sh"
  chmod +x "$dir/scripts/porte1-check.sh"
  copied+=("scripts/porte1-check.sh")
fi

cd "$dir"
[[ -d .git ]] || git init -q -b main

if (( ${#copied[@]} > 0 )); then
  git add -- "${copied[@]}"
  git commit -q -m "chore: init $slug depuis Notion" -- "${copied[@]}"
  echo "Commit cree (${#copied[@]} fichier(s))"
else
  echo "Rien a commiter (deja initialise)"
fi

# pre-commit install : meme repli PATH que tools/extract-site.sh (pre-commit est
# installe mais absent du PATH d'un shell non interactif).
if [[ -f .pre-commit-config.yaml ]]; then
  if ! command -v pre-commit >/dev/null 2>&1; then
    for candidate in "$HOME/.local/bin" "$HOME/anaconda3/bin" "$HOME/miniconda3/bin"; do
      if [[ -x "$candidate/pre-commit" ]]; then
        export PATH="$candidate:$PATH"
        break
      fi
    done
  fi
  if command -v pre-commit >/dev/null 2>&1; then
    pre-commit install
    echo "Hook pre-commit installe"
  else
    echo "AVERTISSEMENT: pre-commit introuvable, hook non installe" >&2
  fi
fi

git --no-pager log --oneline -n 3
echo "INIT_OK $dir"
