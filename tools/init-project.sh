#!/usr/bin/env bash
# Point d'entree unique d'initialisation de projet — opere DANS le repertoire
# courant (l'utilisateur est deja dans le dossier cible, contrairement a
# new-premium-project.sh qui cree un nouveau dossier depuis ~/dev).
#
# Usage :
#   mkdir mon-projet && cd mon-projet
#   ~/dev/saas-starter-kit/tools/init-project.sh                          # SaaS
#   ~/dev/saas-starter-kit/tools/init-project.sh https://inspiration.com  # vitrine premium
set -euo pipefail

# --- bootstrap de l'environnement (node/pnpm/pre-commit ne sont pas
#     toujours sur le PATH dans un shell non interactif) ---
export CI=true  # evite le prompt interactif "Would you like to use src/ directory?" de create-next-app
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

INSPIRATION_URL="${1:-}"
PROJECT_NAME="$(basename "$(pwd)")"

if ! [[ "$PROJECT_NAME" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
  echo "Erreur : nom de dossier invalide (\"$PROJECT_NAME\") — lettres, chiffres, tirets/underscores uniquement, pas d'espace ni de slash." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT_DIR="$(pwd)"

command -v node >/dev/null 2>&1 || { echo "Erreur : node introuvable (nvm non initialise ?)." >&2; exit 1; }
command -v corepack >/dev/null 2>&1 && corepack enable pnpm >/dev/null 2>&1 || true
command -v pnpm >/dev/null 2>&1 || { echo "Erreur : pnpm introuvable meme apres 'corepack enable pnpm'." >&2; exit 1; }

if [ -n "$INSPIRATION_URL" ]; then
  PROJECT_TYPE="vitrine premium"
  SITE_CLEAN_NAME="$(echo "$INSPIRATION_URL" | sed -E 's#https?://(www\.)?##' | sed -E 's/[^a-zA-Z0-9]/_/g' | tr '[:upper:]' '[:lower:]')"
else
  PROJECT_TYPE="SaaS"
  SITE_CLEAN_NAME=""
fi

echo "==> Scaffold Next.js 14 (App Router, TypeScript, Tailwind, pnpm) dans $PROJECT_DIR"
npx --yes create-next-app@14 . \
  --typescript --tailwind --eslint --app --use-pnpm \
  --import-alias "@/*"

echo "==> Approbation des scripts de build pnpm + install complet"
pnpm approve-builds --all || true
pnpm install

echo "==> Installation GSAP / Three.js / utilitaires"
pnpm add gsap three clsx tailwind-merge
pnpm add -D @types/three
pnpm approve-builds --all || true

echo "==> Copie de .agents/rules/ depuis le gabarit"
mkdir -p .agents
cp -r "$KIT_DIR/.agents/rules" .agents/rules

echo "==> Initialisation Git"
git init -q -b main

echo "==> .gitignore"
cat > .gitignore << 'EOF'
# Dependances
node_modules/
.pnpm-store/

# Next.js
.next/
out/
build/
dist/

# Cache d'outils de build (voir 25-project-conventions.md du gabarit)
.vite/
.turbo/
.parcel-cache/

# Variables d'environnement
.env
.env.local
.env.*.local

# Tests / couverture
coverage/

# Logs
*.log
npm-debug.log*
pnpm-debug.log*

# Editeurs / OS
.DS_Store
*.pem
*.key
EOF

if [ -n "$SITE_CLEAN_NAME" ]; then
  {
    echo ""
    echo "# Dossier brut d'extraction (images de reference, blueprint.md deja copie a la racine)"
    echo "$SITE_CLEAN_NAME/"
  } >> .gitignore
fi

echo "==> .pre-commit-config.yaml (gitleaks)"
cp "$KIT_DIR/.pre-commit-config.yaml" .pre-commit-config.yaml

echo "==> .env.local (vide, aucune cle demandee)"
touch .env.local
cat > .env.example << 'EOF'
# Copie ce fichier en .env.local et renseigne les valeurs reelles au fur et
# a mesure des besoins du projet. Aucune cle n'est pre-remplie ici.
EOF

echo "==> .claude/settings.json"
mkdir -p .claude
cat > .claude/settings.json << 'EOF'
{
  "permissions": {
    "deny": [
      "Read(**/node_modules/**)",
      "Read(**/.venv/**)",
      "Read(**/.next/**)",
      "Read(**/dist/**)",
      "Read(**/*.mp4)",
      "Read(**/*.png)",
      "Read(**/*.jpg)",
      "Read(**/coverage/**)",
      "Read(**/*.log)",
      "Read(.env)",
      "Read(.env.*)",
      "Read(**/*.pem)",
      "Read(**/*.key)"
    ]
  }
}
EOF

INSTAGRAM_STATUS_NOTE=""

if [ -n "$INSPIRATION_URL" ]; then
  echo
  echo "==> Extraction du design system depuis $INSPIRATION_URL"
  if node "$KIT_DIR/tools/extract-design-system/extractor.js" "$INSPIRATION_URL"; then
    if [ -f "$SITE_CLEAN_NAME/blueprint.md" ]; then
      cp "$SITE_CLEAN_NAME/blueprint.md" "${PROJECT_NAME}_BLUEPRINT.md"
      echo "==> Blueprint copie : ${PROJECT_NAME}_BLUEPRINT.md"
    else
      echo "AVERTISSEMENT : blueprint.md introuvable apres extraction (dossier attendu : $SITE_CLEAN_NAME/)." >&2
    fi
  else
    echo "AVERTISSEMENT : l'extraction du design system a echoue — a relancer manuellement si besoin." >&2
  fi

  echo
  read -r -p "As-tu un compte Instagram du client a extraire pour des assets ? (o/n) " INSTA_ANSWER
  if [[ "$INSTA_ANSWER" =~ ^[oOyY] ]]; then
    read -r -p "URL du profil Instagram : " INSTA_URL
    set +e
    node "$KIT_DIR/tools/instagram_downloader.js" "$INSTA_URL"
    INSTA_EXIT=$?
    set -e
    if [ "$INSTA_EXIT" -eq 2 ]; then
      echo "AVERTISSEMENT : extraction Instagram non aboutie (miroir tiers indisponible)." >&2
      INSTAGRAM_STATUS_NOTE="Extraction Instagram non aboutie, miroir tiers indisponible — demander les assets directement au client si besoin."
    elif [ "$INSTA_EXIT" -ne 0 ]; then
      echo "AVERTISSEMENT : l'extraction Instagram a echoue (code $INSTA_EXIT) — pipeline poursuivi." >&2
      INSTAGRAM_STATUS_NOTE="Extraction Instagram en echec (code $INSTA_EXIT) — demander les assets directement au client si besoin."
    else
      INSTAGRAM_STATUS_NOTE="Assets Instagram extraits avec succes (voir dossier image-insta-*)."
    fi
  fi
fi

echo "==> PROJECT_STATUS.md"
cat > PROJECT_STATUS.md << EOF
# PROJECT_STATUS.md

## Stack et decisions cles

- Next.js 14 (App Router, TypeScript), Tailwind CSS, GSAP/ScrollTrigger,
  Three.js — stack figee (voir \`.agents/rules/30-web-design-workflow.md\`
  du gabarit).
- Type de projet : $PROJECT_TYPE
- Scaffolde en place le $(date +%Y-%m-%d) via \`tools/init-project.sh\`.
$( [ -n "$INSPIRATION_URL" ] && echo "- Site d'inspiration : $INSPIRATION_URL — voir \`${PROJECT_NAME}_BLUEPRINT.md\`." )
$( [ -n "$INSTAGRAM_STATUS_NOTE" ] && echo "- Instagram : $INSTAGRAM_STATUS_NOTE" )

## Etat actuel

- Projet scaffolde, aucune fonctionnalite metier developpee encore.

## En cours

- (rien pour l'instant)

## Bloquant / en attente d'une decision utilisateur

- (rien pour l'instant)

## Derniere session

- Scaffolding initial via \`init-project.sh\`.
EOF

echo "==> ${PROJECT_NAME}_INIT.md"
INIT_URL_LABEL="${INSPIRATION_URL:-aucun}"
sed_escape() { printf '%s' "$1" | sed -e 's/[&\\#]/\\&/g'; }
sed \
  -e "s#{{PROJECT_NAME}}#$(sed_escape "$PROJECT_NAME")#g" \
  -e "s#{{TYPE}}#$(sed_escape "$PROJECT_TYPE")#g" \
  -e "s#{{URL_INSPIRATION}}#$(sed_escape "$INIT_URL_LABEL")#g" \
  "$SCRIPT_DIR/INIT_TEMPLATE.md" > "${PROJECT_NAME}_INIT.md"

if command -v pre-commit >/dev/null 2>&1; then
  echo "==> Installation du hook pre-commit (gitleaks)"
  pre-commit install
else
  echo "AVERTISSEMENT : 'pre-commit' introuvable sur le PATH — le hook gitleaks n'a pas ete installe automatiquement. Installe pre-commit puis lance 'pre-commit install' manuellement dans $PROJECT_DIR." >&2
fi

echo "==> npx impeccable install"
if npx --yes impeccable install; then
  :
else
  echo "AVERTISSEMENT : 'npx impeccable install' a echoue — a relancer manuellement dans $PROJECT_DIR une fois le probleme identifie." >&2
fi

if [ -n "$INSPIRATION_URL" ]; then
  echo "==> Copie des Marketing Skills (vitrine premium)"
  mkdir -p .claude/skills
  for skill in product-marketing seo-audit ai-seo schema copywriting cro site-architecture; do
    if [ -d "$KIT_DIR/.claude/skills/$skill" ]; then
      cp -r "$KIT_DIR/.claude/skills/$skill" .claude/skills/
      echo "  ✓ $skill"
    fi
  done
  echo "  → Les skills sont charges automatiquement. Demande au projet : 'fais un audit SEO' ou 'propose un schema Restaurant'"
fi

echo "==> Commit initial"
git add -A
git commit -q -m "chore: scaffold initial du projet $PROJECT_TYPE ($PROJECT_NAME)"

echo
echo "Projet initialise : $PROJECT_DIR"
echo "Prochaine etape : pnpm dev"
