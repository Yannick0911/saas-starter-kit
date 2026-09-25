#!/usr/bin/env bash
# extract-site <URL> — lance l'extracteur de base et range tout, nomme par le
# site, dans ~/dev/extractions/<slug>_<AAAA-MM-JJ>/ (jamais d'ecrasement : -2, -3...).
set -euo pipefail

# --- bootstrap de l'environnement (repris tel quel de init-project.sh :
#     node/pnpm/pre-commit ne sont pas toujours sur le PATH dans un shell
#     non interactif) ---
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
  # Playwright (utilise par l'extraction de design) exige Node >= 20 ; le
  # node par defaut du PATH peut etre plus ancien selon le shell.
  nvm use default >/dev/null 2>&1 || true
fi
if ! command -v pre-commit >/dev/null 2>&1; then
  # Meme cause que le probleme nvm/Node ci-dessus : un shell non-interactif
  # ne source pas les rc files qui completent le PATH (ex. l'ajout usuel de
  # ~/.local/bin pour les installs pip --user). pre-commit existe reellement
  # sur la machine, juste hors PATH ici — on complete plutot que d'abandonner.
  for candidate in "$HOME/.local/bin" "$HOME/anaconda3/bin" "$HOME/miniconda3/bin"; do
    if [ -x "$candidate/pre-commit" ]; then
      export PATH="$candidate:$PATH"
      break
    fi
  done
fi

URL="${1:-}"
if [[ ! "$URL" =~ ^https?:// ]]; then
  echo "Usage : extract-site <URL complete, ex. https://site.com>" >&2
  exit 1
fi

# readlink -f : le script est appele via le lien ~/.local/bin/extract-site.
EXTRACT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)/extract-design-system"
NAMING="$EXTRACT_DIR/lib/naming.js"
BASE_DIR="$HOME/dev/extractions"

SLUG="$(node -e 'console.log(require(process.argv[1]).slugFromUrl(process.argv[2]))' "$NAMING" "$URL")"
if [ -z "$SLUG" ]; then
  echo "Usage : extract-site <URL complete, ex. https://site.com>" >&2
  exit 1
fi
mkdir -p "$BASE_DIR"
OUT_DIR="$(node -e 'const n = require(process.argv[1]); console.log(n.resolveOutputDir(process.argv[2], process.argv[3], process.argv[4]))' \
  "$NAMING" "$BASE_DIR" "$SLUG" "$(date +%Y-%m-%d)")"
mkdir "$OUT_DIR"  # sans -p : echoue plutot que d'ecrire dans un dossier existant

node "$EXTRACT_DIR/extractor.js" "$URL" --out "$OUT_DIR" --prefix "$SLUG"

PAGES="$(grep -c '^### Route analysee' "$OUT_DIR/${SLUG}_BLUEPRINT.md" || true)"
IMAGES="$(find "$OUT_DIR/${SLUG}_assets" -type f | wc -l)"
echo
echo "Dossier : $OUT_DIR"
echo "Pages crawlees : $PAGES"
echo "Images telechargees : $IMAGES"
