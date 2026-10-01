#!/usr/bin/env bash
# n8n-register-delivery.sh - Enregistre une fiche de livraison dans LIVRES.md (registre anti-clone).
# Usage: n8n-register-delivery.sh <slug>
set -euo pipefail

slug="${1:-}"
if [[ -z "$slug" ]] || [[ ! "$slug" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "ERREUR: slug manquant ou invalide" >&2
  echo "Usage : n8n-register-delivery.sh <slug>" >&2
  exit 2
fi

dev="${DEV_ROOT:-$HOME/dev}"
project_dir="$dev/$slug"
fiche="$project_dir/docs/livre-fiche.json"
livres_md="$dev/references-maison/LIVRES.md"

if [[ ! -f "$fiche" ]]; then
  echo "ERREUR: fiche de livraison introuvable: $fiche" >&2
  exit 1
fi

if [[ ! -f "$livres_md" ]]; then
  echo "ERREUR: registre LIVRES.md introuvable: $livres_md" >&2
  exit 1
fi

# Validation et extraction via Node.js
row="$(node -e '
const fs = require("fs");
const fichePath = process.argv[1];

let data;
try {
  data = JSON.parse(fs.readFileSync(fichePath, "utf8"));
} catch (e) {
  console.error("ERREUR: JSON invalide dans " + fichePath + " : " + e.message);
  process.exit(1);
}

const required = [
  "slug", "date", "polices", "palette",
  "couleur_dominante", "moments_signature",
  "structure_hero", "nom_direction"
];

for (const req of required) {
  if (data[req] === undefined || data[req] === null || data[req] === "") {
    console.error("ERREUR: champ obligatoire manquant: " + req);
    process.exit(1);
  }
}

if (!/^\d{4}-\d{2}-\d{2}$/.test(String(data.date).trim())) {
  console.error("ERREUR: format de date invalide (attendu: YYYY-MM-DD): " + data.date);
  process.exit(1);
}

const sanitize = (val) => {
  if (Array.isArray(val)) return val.join(", ").replace(/\|/g, "\\|");
  if (typeof val === "object") return JSON.stringify(val).replace(/\|/g, "\\|");
  return String(val).replace(/\|/g, "\\|").replace(/\n/g, " ");
};

const date = sanitize(data.date).trim();
const slug = sanitize(data.slug).trim();
const polices = sanitize(data.polices).trim();
const couleur = sanitize(data.couleur_dominante).trim();
const palette = sanitize(data.palette).trim();
const moments = sanitize(data.moments_signature).trim();
const hero = sanitize(data.structure_hero).trim();

// Format attendu pour la ligne Markdown : | date | `slug` | polices | couleur | palette | moments | hero |
process.stdout.write(`${date}\t${slug}\t| ${date} | \`${slug}\` | ${polices} | ${couleur} | ${palette} | ${moments} | ${hero} |`);
' "$fiche")" || exit 1

entry_date="$(echo "$row" | cut -f1)"
entry_slug="$(echo "$row" | cut -f2)"
md_line="$(echo "$row" | cut -f3-)"

# Verification doublon : couple date et slug
if grep -q -E "^\|\s*${entry_date}\s*\|\s*\`${entry_slug}\`\s*\|" "$livres_md"; then
  echo "INFO: livraison deja enregistree pour ${entry_slug} au ${entry_date} (doublon ignore)."
  exit 0
fi

# Ajout au tableau
echo "$md_line" >> "$livres_md"
echo "SUCCES: livraison enregistree dans $livres_md pour ${entry_slug} (${entry_date})."
