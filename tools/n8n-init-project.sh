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

cd "$dir"
[[ -d .git ]] || git init -q -b main

if (( ${#copied[@]} > 0 )); then
  git add -- "${copied[@]}"
  git commit -q -m "chore: init $slug depuis Notion" -- "${copied[@]}"
  echo "Commit cree (${#copied[@]} fichier(s) de regles)"
else
  echo "Rien a commiter (deja initialise)"
fi
git --no-pager log --oneline -n 3
echo "INIT_OK $dir"
