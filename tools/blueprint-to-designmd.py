#!/usr/bin/env python3
import sys
import re
import os

if len(sys.argv) < 3:
    print("Usage: blueprint-to-designmd.py <blueprint.md> <effets.md> [<output_design.md>]")
    sys.exit(1)

blueprint_path = sys.argv[1]
effets_path = sys.argv[2]
output_path = sys.argv[3] if len(sys.argv) > 3 else "DESIGN.md"

try:
    with open(blueprint_path, "r", encoding="utf-8") as f:
        blueprint_content = f.read()
except FileNotFoundError:
    print(f"Erreur : {blueprint_path} introuvable.")
    sys.exit(1)

try:
    with open(effets_path, "r", encoding="utf-8") as f:
        effets_content = f.read()
except FileNotFoundError:
    print(f"Info : {effets_path} introuvable, génération sans les effets mesurés.")
    effets_content = ""

# Extraction des variables CSS globales du :root
root_vars = re.findall(r'(--[a-zA-Z0-9_-]+):\s*([^;]+);', blueprint_content)

colors = []
typography = []
spacers = []
radii = []
shadows = []
motion = []

for var, val in root_vars:
    # Basic heuristic to dispatch variables
    if 'color' in var or 'bg' in var or val.startswith('#') or 'hsl' in val or 'rgb' in val:
        colors.append(f"- `{var}` : **{val}**")
    elif 'font' in var or 'text' in var or 'line-height' in var:
        typography.append(f"- `{var}` : **{val}**")
    elif 'space' in var or 'padding' in var or 'margin' in var or 'gap' in var or 'width' in var or 'height' in var:
        spacers.append(f"- `{var}` : **{val}**")
    elif 'radius' in var:
        radii.append(f"- `{var}` : **{val}**")
    elif 'shadow' in var:
        shadows.append(f"- `{var}` : **{val}**")
    elif 'timing' in var or 'duration' in var or 'delay' in var or 'ease' in var or 'transition' in var:
        motion.append(f"- `{var}` : **{val}**")

# Analyse des effets (récupération des bullet points clés)
effets_lines = effets_content.split('\n')
effets_summary = [line for line in effets_lines if line.startswith('- ') or line.startswith('* ')]

# Génération du Markdown
design_md = f"""# DIRECTIVES DE DESIGN (Généré depuis Blueprint & Effets)

## 1. Couleurs et Rôles
{chr(10).join(colors) if colors else "- Non spécifié"}

## 2. Typographie
{chr(10).join(typography) if typography else "- Non spécifié"}

## 3. Espacements & Dimensions
{chr(10).join(spacers) if spacers else "- Non spécifié"}

## 4. Rayons (Border Radius)
{chr(10).join(radii) if radii else "- Non spécifié"}

## 5. Ombres (Shadows)
{chr(10).join(shadows) if shadows else "- Non spécifié"}

## 6. Mouvement (Courbes, durées, effets mesurés)

### Variables CSS (Transitions & Timings)
{chr(10).join(motion) if motion else "- Non spécifié"}

### Effets mesurés (Synthèse)
{chr(10).join(effets_summary) if effets_summary else "- Aucun effet particulier relevé."}

## 7. À faire et à éviter
- **À FAIRE** : Utiliser rigoureusement ces variables CSS globales pour garantir la cohérence visuelle.
- **À FAIRE** : Lier les animations complexes à GSAP ou ScrollTrigger s'ils sont mentionnés dans les effets mesurés, sinon privilégier CSS.
- **À FAIRE** : S'assurer que le mouvement respecte toujours la requête média `prefers-reduced-motion`.
- **À ÉVITER** : Injecter de nouvelles couleurs hexadécimales en dur.
- **À ÉVITER** : Empiler de multiples bibliothèques d'animation. Respecter celles détectées.
- **À ÉVITER** : Créer des espacements arbitraires en dehors du système établi.
"""

with open(output_path, "w", encoding="utf-8") as f:
    f.write(design_md)

print(f"DESIGN.md généré avec succès dans : {output_path}")
