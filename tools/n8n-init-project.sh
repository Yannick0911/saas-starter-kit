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
# Source du skill impeccable : projet client, lecture seule, jamais modifie par ce script.
impeccable_src="$dev/SoutraFood/.claude/skills/impeccable"
impeccable_agents_src="$dev/SoutraFood/.claude/agents"
# Binaire (~16 Mo) partage une seule fois sur la machine : c'est le meme chemin que
# scripts/impeccable (le wrapper du skill) essaie deja en repli quand aucun binaire
# n'est present a cote de lui (cf. ~/.impeccable/bin/impeccable dans son code).
impeccable_home_bin="$HOME/.impeccable/bin/impeccable"

if [[ ! -d "$kit/.agents/rules" ]]; then
  echo "ERREUR: starter kit introuvable: $kit" >&2
  exit 3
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

# --- Skill impeccable : fichiers texte/donnees copies par projet (petits), le
# binaire scripts/bin/ (gros) ne l'est jamais, cf. impeccable_home_bin plus haut. ---
if [[ -d "$impeccable_src" ]]; then
  while IFS= read -r -d '' f; do
    rel=".claude/skills/impeccable/${f#"$impeccable_src"/}"
    mkdir -p "$dir/$(dirname "$rel")"
    if [[ ! -e "$dir/$rel" ]]; then
      cp "$f" "$dir/$rel"
      copied+=("$rel")
    fi
  done < <(find "$impeccable_src" -path "$impeccable_src/scripts/bin" -prune -o -type f -print0)

  mkdir -p "$dir/.claude/agents"
  for f in "$impeccable_agents_src"/impeccable-*.md; do
    [[ -e "$f" ]] || continue
    rel=".claude/agents/$(basename "$f")"
    if [[ ! -e "$dir/$rel" ]]; then
      cp "$f" "$dir/$rel"
      copied+=("$rel")
    fi
  done

  if [[ ! -x "$impeccable_home_bin" ]]; then
    src_bin="$impeccable_src/scripts/bin/linux-x64/impeccable"
    if [[ -f "$src_bin" ]]; then
      mkdir -p "$(dirname "$impeccable_home_bin")"
      cp "$src_bin" "$impeccable_home_bin"
      chmod +x "$impeccable_home_bin"
      echo "Binaire impeccable installe (partage): $impeccable_home_bin"
    fi
  fi
else
  echo "AVERTISSEMENT: skill impeccable introuvable ($impeccable_src), etape ignoree" >&2
fi

# --- Hook pre-commit (gitleaks), meme modele idempotent que .agents/rules ---
if [[ -f "$kit/.pre-commit-config.yaml" ]] && [[ ! -e "$dir/.pre-commit-config.yaml" ]]; then
  cp "$kit/.pre-commit-config.yaml" "$dir/.pre-commit-config.yaml"
  copied+=(".pre-commit-config.yaml")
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
