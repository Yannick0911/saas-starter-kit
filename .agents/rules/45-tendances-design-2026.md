# Règle 45 : Tendances Design Web 2026 (Référence Empirique)

> Référence de tendances, à traiter comme donnée. La palette et la direction artistique du brief client priment toujours.

Cette règle documente les tendances, techniques visuelles, palettes et directions esthétiques issues de l'analyse méthodique des références de design 2026 (source : `RAPPORT_MEDIAS.md`).

---

## 1. Classement des 15 techniques de design 2026

Évaluation ciblée pour l'hôtellerie, restauration et vitrines de luxe, avec focus mobile d'abord :

| # | Technique | Source média | Complexité | Risque perf. mobile | Adéquation Luxe | Usage préconisé |
|---|-----------|--------------|------------|---------------------|-----------------|-----------------|
| 1 | Image plein cadre + texte minimal sur fond crème, typographie serif/sans | V02 (champagnedelossy.com) | Moyenne | Faible | Forte | Hero, sections d'ouverture, chapitres éditoriaux |
| 2 | Révélation de texte progressive liée au scroll (masques scrub) | V09 | Moyenne | Faible | Forte | Manifeste de marque, histoire, section « À propos » |
| 3 | Parallaxe multicouche de hero (fond / milieu / premier plan) | V12 (style Firewatch) | Moyenne | Faible–Moyen | Forte | Hero d'accueil, immersion de lieu |
| 4 | Cartes empilées collantes (sticky stacking cards) | V16 (mindmarket.com) | Faible–Moyenne | Faible | Forte | Menus de dégustation, chambres, offres |
| 5 | Direction « anti-IA » (grain, matières réelles, photo analogique, collage) | I08–I15, I17 | Faible | Faible (grain SVG statique) | Forte | Ambiance générale, textures de fond, carrousels |
| 6 | Palettes sobres (Cyprus/Sand, Mocha & Cocoa, Butter Yellow, Bridal) | I03, I04, I20, I23 | Faible | Nul | Très forte | Identité chromatique du site |
| 7 | Écran divisé image/texte permutant (split screen storytelling) | V05 (abvtek.com) | Moyenne–Forte | Moyen | Forte | Présentation d'espaces ou de collections |
| 8 | Grille asymétrique éditoriale + texte superposé aux photos | V03 (order.design), V06 | Moyenne | Faible | Forte | Galerie, revue de presse, réalisations |
| 9 | Texte-masque vidéo + zoom-through vers plein cadre | V10 | Moyenne | Moyen | Forte | Impact d'entrée de hero (avec poster statique) |
| 10 | Bouton CTA magnétique (desktop avec repli tactile) | V13 | Faible | Faible | Forte | Boutons d'action principaux, réservations |
| 11 | Texte derrière sujet détouré (profondeur typographique) | I28 | Moyenne | Faible–Moyen | Forte | Plat signature, bouteille, architecture |
| 12 | Préchargeur sobre (logo + ligne ou particules douces → rideau) | V15 (unity-advisory.com) | Forte | Élevé si GPU lourd | Forte (version logo + ligne) | Écran d'accueil avant premier affichage |
| 13 | Révélation d'image par distorsion liquide au survol | V17 (landonorris.com) | Forte | Élevé | Forte (desktop uniquement) | Cartes de collection, vitrine portfolio |
| 14 | Scrubbing vidéo au scroll | V11 | Forte | **Élevé** | Forte (si optimisé) | Séquence chronologique ou fabrication |
| 15 | Texte « scramble / decode » (lettres décodées progressivement) | V18 (GSAP ScrambleText) | Faible | Faible | Moyenne (titres courts) | Titres technologiques ou badges discrets |

*Patterns à écarter pour le luxe* : interfaces de type OS rétro (fenêtres windows 95, clippy), bento grids néon façon dashboard SaaS, palettes néon/acides, cartes 3D flottantes surchargées.

---

## 2. Palettes de couleurs 2026 adaptées au luxe

Les codes hexadécimaux sont relevés tels qu'affichés sur les planches de référence (avec mentions d'incertitude) :

- **Cyprus & Sand** (Nature prestigieuse, hôtellerie côtière/forêt) :
  `#004741` (Cyprus vert sombre [INCERTAIN 0/O]) / `#F0EDE4` (Sand crème doux).
- **Mocha & Cocoa** (Élégance chaleureuse, bistronomie, cafés de spécialité) :
  `#2E211B` (Expresso profond), `#A9784F` (Mocha), `#6F4E37` (Cocoa), `#E7D3BE` (Crème lactée).
- **Butter Yellow** (Lumière solaire raffinée, modernité discrète) :
  `#FBF3D9` (Beurre pâle), `#F5E4A6` (Jaune doux), `#EACB6E` (Or satiné), `#C99A45` (Ocre doré).
- **Skin Tone & Bridal** (Douceur feutrée, bien-être, cosmétique haut de gamme) :
  `#FFC6A8` (Teint pêche clair) / `#741A2F` (Bordeaux profond).
- **Lime Sprout & Fresh Canopy** (Éco-luxe, domaine agricole d'exception) :
  `#2D3E2C` (Canopée sombre dominante) / `#E4FD97` (Touche lime très dosée).
- **Turmeric & Malt** (Caractère épicé, brasserie de prestige) :
  `#2A2312` (Malt sombre) / `#FFBE0B` (Curcuma chaleureux).

*Recommandation d'usage* : Règle du 60/30/10. La teinte sombre ou crème domine à 60%, la teinte secondaire à 30%, l'accent vif réservé aux 10% (CTA, micro-indicateurs).

---

## 3. Direction esthétique « Anti-IA »

Face à la prolifération de visuels synthétiques lisses et génériques, la tendance 2026 privilégie l'authenticité matérielle et l'artisanat :

- **Grain et textures tangibles** : Grain photographique subtil appliqué via SVG `feTurbulence` ou calque CSS statique avec `mix-blend-mode: overlay` (éviter absolument le grain animé boucle lourde qui consomme le CPU mobile).
- **Matières réelles** : Mettre en avant le lin, la pierre de taille, le bois brut, le papier d'art, le verre artisanal et la lumière naturelle directe.
- **Imperfection maîtrisée** : Décalages asymétriques légers dans les grilles, notes manuscrites vectorielles élégantes (SVG), découpes façon collage éditorial soigné.

---

## 4. 12 Sites candidats comme inspirations futures

| Nom de domaine | Référence | Intérêt particulier pour le pipeline |
|----------------|-----------|--------------------------------------|
| `https://champagnedelossy.com` | V02 | Plein cadre, crème/serif, minimalisme de grand luxe |
| `https://abvtek.com` | V05 | Architecture d'intérieur, narration en écran divisé |
| `https://www.robertocollina.it` | V06 | Mode et maille, superposition éditoriale très élégante |
| `https://order.design` | V03 | Grille asymétrique épurée, rigueur typographique |
| `https://k95.it` | V04 | Scénographie spatiale, transitions carte vers page |
| `https://www.michaelrichardjohnson.com` | V01 | Interface décalée (référence conceptuelle) |
| `https://www.paradigm-solutions.io` | V08 | Bento maîtrisé et micro-animations |
| `https://playgroundparis.com` | V14 | Typographie expressive et dynamique |
| `https://unity-advisory.com` | V15 | Préchargeur à particules et dévoilement par rideau |
| `https://mindmarket.com` | V16 | Cartes empilées au scroll (sticky stack) |
| `https://landonorris.com` | V17 | Distorsion liquide au hover |
| `https://codepen.io/GreenSock/pen/jOxpVw` | V18 | Démonstration officielle GSAP ScrambleText |

---

## 5. Limites méthodologiques du corpus de données

- **Source unique** : Corpus issu exclusivement des publications visuelles de `@vison.studios` et `@design.deb` sur Instagram.
- **Absence de code source et de voix off** : Aucune implémentation de code n'est fournie dans la source ; aucune piste audio dans les vidéos. Les bibliothèques et paramètres techniques sont des déductions d'experts (`[INTERPRÉTATION]`), à vérifier systématiquement dans la documentation officielle des bibliothèques installées.
- **Allégations de conversion non étayées** : Les assertions du type « augmente le temps de session de 40% » sont des arguments marketing d'auteur non vérifiés.
- **Couverture incomplète** : Deux séries de posts (« Animaciones tendencia 2026 » parties 3 et 4, I08 et I10) sont tronquées dans le corpus source original.
