#!/usr/bin/env bash
# Scaffold un nouveau projet vitrine premium (Next.js 14 App Router +
# TypeScript + Tailwind + GSAP/Three.js) à partir du gabarit saas-starter-kit.
#
# Usage : ./new-premium-project.sh <nom-du-projet>
# Crée le projet dans le dossier courant (./<nom-du-projet>), pas dans le
# gabarit lui-même — lance ce script depuis ~/dev pour rester cohérent avec
# les autres projets du portfolio.
set -euo pipefail

# --- bootstrap de l'environnement (node/pnpm/pre-commit ne sont pas
#     toujours sur le PATH dans un shell non interactif) ---
export CI=true  # évite le prompt interactif "Would you like to use src/ directory?" de create-next-app
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1091
  \. "$NVM_DIR/nvm.sh"
fi
if ! command -v pre-commit >/dev/null 2>&1; then
  for candidate in "$HOME/anaconda3/bin" "$HOME/miniconda3/bin"; do
    if [ -x "$candidate/pre-commit" ]; then
      export PATH="$candidate:$PATH"
      break
    fi
  done
fi

# --- arguments ---
if [ $# -ne 1 ]; then
  echo "Usage: $0 <nom-du-projet>" >&2
  exit 1
fi
PROJECT_NAME="$1"

if ! [[ "$PROJECT_NAME" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
  echo "Erreur : nom de projet invalide (\"$PROJECT_NAME\") — lettres, chiffres, tirets/underscores uniquement, pas d'espace ni de slash." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT_DIR="$(pwd)/$PROJECT_NAME"

if [ -e "$PROJECT_DIR" ]; then
  echo "Erreur : $PROJECT_DIR existe déjà, choisis un autre nom ou supprime-le d'abord." >&2
  exit 1
fi

command -v node >/dev/null 2>&1 || { echo "Erreur : node introuvable (nvm non initialisé ?)." >&2; exit 1; }
command -v corepack >/dev/null 2>&1 && corepack enable pnpm >/dev/null 2>&1 || true
command -v pnpm >/dev/null 2>&1 || { echo "Erreur : pnpm introuvable même après 'corepack enable pnpm'." >&2; exit 1; }

echo "==> [1/9] Scaffold Next.js 14 (App Router, TypeScript, Tailwind, pnpm) dans $PROJECT_DIR"
npx --yes create-next-app@14 "$PROJECT_DIR" \
  --typescript --tailwind --eslint --app --use-pnpm \
  --import-alias "@/*"

cd "$PROJECT_DIR"

# pnpm >= 10 bloque par défaut les scripts de build des dépendances tierces
# (protection supply-chain) et fait échouer l'install interne de
# create-next-app tant qu'ils ne sont pas approuvés explicitement.
echo "==> [1bis/9] Approbation des scripts de build pnpm + install complet"
pnpm approve-builds --all || true
pnpm install

echo "==> [2/9] Installation GSAP / Three.js / utilitaires"
pnpm add gsap three clsx tailwind-merge
pnpm add -D @types/three
pnpm approve-builds --all || true

echo "==> [3/9] Copie de .agents/rules/ depuis le gabarit"
mkdir -p .agents
cp -r "$KIT_DIR/.agents/rules" .agents/rules

echo "==> [4/9] Initialisation Git"
git init -q -b main

echo "==> [5/9] .gitignore"
cat > .gitignore << 'EOF'
# Dépendances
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

# Éditeurs / OS
.DS_Store
*.pem
*.key
EOF

echo "==> [6/9] .pre-commit-config.yaml (gitleaks)"
cp "$KIT_DIR/.pre-commit-config.yaml" .pre-commit-config.yaml

echo "==> [7/9] .env.local (vide, aucune clé demandée)"
touch .env.local
cat > .env.example << 'EOF'
# Copie ce fichier en .env.local et renseigne les valeurs réelles au fur et
# à mesure des besoins du projet. Aucune clé n'est pré-remplie ici.
EOF

echo "==> [8/9] .claude/settings.json"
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

echo "==> [9/9] PROJECT_STATUS.md initial"
cat > PROJECT_STATUS.md << EOF
# PROJECT_STATUS.md

## Stack et décisions clés

- Next.js 14 (App Router, TypeScript), Tailwind CSS, GSAP/ScrollTrigger,
  Three.js — stack figée pour les projets vitrine premium (voir
  \`.agents/rules/30-web-design-workflow.md\` du gabarit).
- Type de projet : vitrine premium
- Scaffoldé depuis le gabarit \`saas-starter-kit\` le $(date +%Y-%m-%d) via
  \`tools/new-premium-project.sh\`.

## État actuel

- Projet scaffoldé, aucune fonctionnalité métier développée encore.

## En cours

- (rien pour l'instant)

## Bloquant / en attente d'une décision utilisateur

- (rien pour l'instant)

## Dernière session

- Scaffolding initial via \`new-premium-project.sh\`.
EOF

if command -v pre-commit >/dev/null 2>&1; then
  echo "==> Installation du hook pre-commit (gitleaks)"
  pre-commit install
else
  echo "AVERTISSEMENT : 'pre-commit' introuvable sur le PATH — le hook gitleaks n'a pas été installé automatiquement. Installe pre-commit puis lance 'pre-commit install' manuellement dans $PROJECT_DIR." >&2
fi

echo "==> npx impeccable install"
if npx --yes impeccable install; then
  :
else
  echo "AVERTISSEMENT : 'npx impeccable install' a échoué — à relancer manuellement dans $PROJECT_DIR une fois le problème identifié." >&2
fi

echo "==> Commit initial"
git add -A
git commit -q -m "chore: scaffold initial du projet vitrine premium ($PROJECT_NAME)"

echo
echo "Projet créé : $PROJECT_DIR"
echo "Prochaine étape : cd $PROJECT_DIR && pnpm dev"
