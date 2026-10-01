#!/usr/bin/env bash
# tools/porte1-static-guard.sh — Contrôle statique de sécurité et dépendances sans exécuter le code.
# Usage: porte1-static-guard.sh <chemin_projet>
set -euo pipefail

PROJECT_DIR="${1:-}"
if [[ -z "$PROJECT_DIR" ]] || [[ ! -d "$PROJECT_DIR" ]]; then
  echo "ERREUR: répertoire de projet manquant ou introuvable : '$PROJECT_DIR'" >&2
  echo "Usage: porte1-static-guard.sh <chemin_projet>" >&2
  exit 2
fi

PKG_JSON="$PROJECT_DIR/package.json"
if [[ ! -f "$PKG_JSON" ]]; then
  echo "ERREUR: package.json introuvable dans $PROJECT_DIR" >&2
  exit 1
fi

KIT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BASELINE="$KIT_DIR/tools/baseline-dependencies.txt"

FAIL_COUNT=0
WARN_COUNT=0

echo "==> [porte1-static-guard] Audit statique de sécurité pour : $PROJECT_DIR"

# 1. Vérification des scripts de package.json
# FAIL si scripts suspects ou hooks d'installation dangereux
SUSPICIOUS_SCRIPTS=$(node -e '
const fs = require("fs");
const pkg = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
const scripts = pkg.scripts || {};
const fails = [];

// Hooks suspects
const dangerousHooks = ["postinstall", "preinstall", "prepare"];
for (const h of dangerousHooks) {
  if (scripts[h]) {
    fails.push(`Hook d installation detecte dans package.json: "${h}": "${scripts[h]}"`);
  }
}

// Commandes suspectes
const suspiciousPatterns = [/curl\b/, /wget\b/, /\bnc\b/, /base64\s+-d/, /\beval\b/, /\bssh\b/, /~\/\.ssh/, /\/etc\//];
for (const [name, cmd] of Object.entries(scripts)) {
  for (const pat of suspiciousPatterns) {
    if (pat.test(cmd)) {
      fails.push(`Commande suspecte dans script "${name}": "${cmd}" (motif: ${pat})`);
    }
  }
}

if (fails.length > 0) {
  console.log(fails.join("\n"));
  process.exit(1);
}
' "$PKG_JSON" 2>&1) || {
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    echo "FAIL: $line"
    FAIL_COUNT=$((FAIL_COUNT + 1))
  done <<< "$SUSPICIOUS_SCRIPTS"
}

# 2. Vérification des dépendances par rapport à la baseline
if [[ -f "$BASELINE" ]]; then
  MISSING_DEPS=$(node -e '
const fs = require("fs");
const pkg = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
const baseline = fs.readFileSync(process.argv[2], "utf8")
  .split("\n")
  .map(s => s.trim())
  .filter(Boolean);

const baseSet = new Set(baseline);
const allDeps = Object.keys(pkg.dependencies || {}).concat(Object.keys(pkg.devDependencies || {}));
const warnings = [];

for (const dep of allDeps) {
  if (!baseSet.has(dep)) {
    warnings.push(`Dependance absente de la baseline: "${dep}"`);
  }
}

if (warnings.length > 0) {
  console.log(warnings.join("\n"));
}
' "$PKG_JSON" "$BASELINE")

  if [[ -n "$MISSING_DEPS" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      echo "WARN: $line"
      WARN_COUNT=$((WARN_COUNT + 1))
    done <<< "$MISSING_DEPS"
  fi
fi

# 3. Vérification du code source (child_process, eval, new Function)
DANGEROUS_CODE=$(node -e '
const fs = require("fs");
const path = require("path");

const root = process.argv[1];
const targetDirs = ["src", "app", "pages", "components", "lib"];
const warnings = [];

function scanDir(dir) {
  if (!fs.existsSync(dir)) return;
  const entries = fs.readdirSync(dir, { withFileTypes: true });
  for (const ent of entries) {
    const full = path.join(dir, ent.name);
    if (ent.isDirectory()) {
      if (ent.name !== "node_modules" && ent.name !== ".next" && ent.name !== ".git") {
        scanDir(full);
      }
    } else if (/\.(js|jsx|ts|tsx|mjs)$/.test(ent.name)) {
      const content = fs.readFileSync(full, "utf8");
      if (/child_process/.test(content)) {
        warnings.push(`Utilisation de child_process dans: ${path.relative(root, full)}`);
      }
      if (/\beval\s*\(/.test(content)) {
        warnings.push(`Utilisation de eval() dans: ${path.relative(root, full)}`);
      }
      if (/new\s+Function\s*\(/.test(content)) {
        warnings.push(`Utilisation de new Function() dans: ${path.relative(root, full)}`);
      }
    }
  }
}

for (const d of targetDirs) {
  scanDir(path.join(root, d));
}

if (warnings.length > 0) {
  console.log(warnings.join("\n"));
}
' "$PROJECT_DIR")

if [[ -n "$DANGEROUS_CODE" ]]; then
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    echo "WARN: $line"
    WARN_COUNT=$((WARN_COUNT + 1))
  done <<< "$DANGEROUS_CODE"
fi

echo "==> [porte1-static-guard] Bilan : FAIL=$FAIL_COUNT, WARN=$WARN_COUNT"

if (( FAIL_COUNT > 0 )); then
  exit 1
fi
exit 0
