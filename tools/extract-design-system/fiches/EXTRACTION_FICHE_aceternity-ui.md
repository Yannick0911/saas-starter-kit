# Fiche d'extraction — ui.aceternity.com

- URL analysée : https://ui.aceternity.com
- Date : 2026-09-12
- Données machine : `design-system-aceternity-ui.json`
- Captures d'écran (rendu uniquement, pas d'asset source) : `aceternity-ui-screenshots/step-00-0pct.png` à `step-10-100pct.png`

## Design system

- **Rôles de couleur** (variables `:root`) : `--background #fff`, `--foreground #09090b`,
  `--primary #18181b`, `--secondary`/`--accent`/`--muted #f4f4f5`, `--border #e4e4e7`,
  `--ring #09090b`, `--radius .6rem`. Palette neutre zinc/noir-blanc, pas de couleur de marque
  saturée en usage dominant — les accents colorés (violet/bleu) n'apparaissent que dans les
  visuels de démonstration des composants, pas dans le chrome de l'interface.
- **Typographies** (par nom, pas par fichier) : `Inter` en police principale (`--font-sans`
  retombe sur `ui-sans-serif, system-ui`), une police mono système pour le code
  (`--font-mono` : ui-monospace/SFMono/Menlo/Consolas).
- **379 variables CSS** exposées sur `:root`, cohérent avec un thème Tailwind v4 généré
  (préfixes `--color-*`, `--tw-*`, `--container-*`, `--aspect-*`).

## Bibliothèques détectées

| Bibliothèque | Détecté | Méthode |
|---|---|---|
| Framer Motion (`motion`) | ✅ Oui | signature `AnimatePresence` trouvée dans un chunk JS bundlé (pas de `window.Motion` global — la lib est tree-shakée) |
| GSAP / ScrollTrigger | ❌ Non | ni global `window.gsap`, ni signature dans les scripts |
| Three.js | ❌ Non | idem |
| Lenis (smooth scroll) | ❌ Non | idem |

Stack déduite : Next.js (chunks `/_next/static/chunks/`), Tailwind CSS v4, Framer Motion —
cohérent avec le positionnement du site (librairie de composants React/Tailwind/Motion).

## Effets identifiés au scroll — recoupement avec le catalogue `30-web-design-workflow.md`

- **Grille Bento avec expansion** (palier 10-20%) : la section "hosting/globe/quotes/team"
  est une grille de cartes de tailles hétérogènes qui se réorganise à l'écran (`div.absolute`
  avec `transform: matrix(...)` calculé dynamiquement) — correspond à l'entrée existante
  du catalogue, implémentation probable via `motion.div` + `layoutId`.
- **Micro-interactions au survol avec transition d'image** (palier 10%) : élément
  `img.absolute.inset-0` avec `transition: filter 0.3s cubic-bezier(0.4, 0, 0.2, 1)` —
  courbe d'easing standard Material (`cubic-bezier(0.4, 0, 0.2, 1)`), pas un pattern encore
  nommé isolément dans le catalogue mais rattachable au "Dock magnétique"/survol en tant que
  variante "image reveal on hover".
- Les paliers 20%, 40%, 70% ne montrent aucun changement de `transform`/`transition`/`animation`
  sur les éléments visibles à cet instant — cohérent avec une page composée de sections
  statiques entre les zones de démonstration animées (pas de scroll-hijacking, conforme à la
  recommandation "pas de patterns datés" de `30-web-design-workflow.md`).
- Aucun effet 3D/WebGL, morphing SVG ou typographie cinétique détecté sur cette page d'accueil.

## Assets réseau — métadonnées seules (jamais de contenu binaire persisté)

- **3 polices** interceptées, toutes `font/woff2`, 23-48 Ko déclarés, servies depuis
  `/_next/static/media/` (probablement Inter auto-hébergée via `next/font`).
- **0 vidéo**, **0 modèle 3D** détecté sur cette page.

## Conformité contrainte légale

Aucun fichier de police, vidéo ou modèle 3D n'a été écrit sur disque par l'outil — seules
les métadonnées (URL, type MIME, taille déclarée) figurent dans le JSON. Les captures
d'écran présentes dans ce dossier sont des observations du rendu (screenshot Playwright),
pas des fichiers sources copiés depuis le site.
