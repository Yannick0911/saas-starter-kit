# Typographie, Couleur, Composition, Image & Iconographie

> **Document lié** : Consulter `references/MANIFESTE_DIRECTION_ARTISTIQUE_VISION_CREATEUR.md` pour approfondir la philosophie et l'intention esthétique du créateur.

---

## ✒️ 1. Typographie d'Auteur & Noblesse des Caractères

### Principes Généraux
- **Deux familles au plus**, plus une mono optionnelle pour les légendes ou métadonnées. L'italique s'utilise comme un accent poétique, jamais sur des paragraphes entiers.
- **Échelle fluide avec `clamp()`** : de `clamp(2.5rem, 7vw, 11rem)` pour les titres monumentaux à `clamp(0.9rem, 1.1vw, 1.25rem)` pour le corps de texte.
- **Interlignage serré (`leading-[0.95]` à `leading-[1.1]`)** et approche négative (`tracking-tight` ou `tracking-[-0.02em]`) pour les grands titres serifs d'exception.
- **Polices commerciales citées dans un brief** : Ne jamais livrer sans licence payée. Sélectionner un équivalent Google Fonts OFL et expliciter la substitution dans `DESIGN_DIRECTION.md`.

### Candidates OFL de Caractère (Validées par la Direction Artistique)
- **Serifs d'Auteur & Haute Couture** :
  - `Italiana` : Élégance gracile, ascendantes élancées, esprit haute couture méditerranéen et palace ensoleillé.
  - `Fraunces` : Chaleur tactile, humanisme vibrant, empattements organiques, contraste extrême et variations optiques remarquables.
  - `Cinzel` : Noblesse lapidaire, orfèvrerie gravée, solennité des temples et des sceaux royaux.
  - `Instrument Serif` : Finesse contemporaine, tension éditoriale affûtée.
  - `Bodoni Moda` & `Gloock` : Contraste de graisse dramatique, esprit magazine de luxe international.
  - `Cormorant Garamond` : Majesté classique, accents italiques sublimes pour citations et exergues.
- **Sans & Grotesques d'Énergie** :
  - `Syne` : Audace géométrique radicale, graisses lourdes (700-800) d'une puissance sculpturale unique.
  - `Manrope` : Géométrie adoucie, équilibre parfait entre lisibilité moderne et neutralité raffinée.
  - `Familjen Grotesk` & `Bricolage Grotesque` : Richesse de personnalité, accidents formels chaleureux.
  - `Outfit` & `Plus Jakarta Sans` : Modernité aérée, dessin net direct et franc.
- **Mono d'Orfèvrerie & Légendes** :
  - `JetBrains Mono`, `IBM Plex Mono`, `DM Mono` : Pour dates, coordonnées géographiques, horloges locales et planches de collection.

### 🚫 Polices Proscrites en Titre
- Inter, Roboto, Arial, Open Sans, Lato, et Montserrat ou Poppins non retravaillées : **strictement interdites en titre** (trahissent immédiatement un projet d'étudiant ou un template générique).

---

## ☀️ 2. Couleur & Philosophie Solaire

### La Révolution Solaire vs le Dark Mode Facile
- Le réflexe pavlovien de l'IA consiste à basculer un site en fond noir dès qu'on lui demande du « luxe ». C'est une facilité paresseuse.
- Le véritable luxe contemporain est **solaire, organique et minéral** : il capte la lumière naturelle, la terre cuite, le sable chaud, le bois précieux et la chlorophylle vivante.

### Palette de Référence Solaire Radieuse (Maison d'Akoula)
- **Fond Dominant (60%)** : Sable doré minéral (`#F8F4EE` / `#EFE8DC`) et Ivoire solaire (`#FAF7F2`).
- **Matière Secondaire (30%)** : Terracotta vibrant (`#C4623C` / `#9E4524`), Laiton brossé & Or minéral (`#D4A348` / `#C29B48`), Vert palme profond (`#1E3F38`).
- **Ancrage & Contraste (10%)** : Espresso chaud (`#1C1714` / `#2E211B`) pour les textes et les lames de transition. Zéro noir pur numérique (`#000000`), qui tue la vibration des couleurs.

### Traitement des Images & Rejet des Filtres Sombres
- **Bannir les filtres d'obscurcissement paresseux** (les overlays `rgba(0,0,0,0.5)` posés sur les photos).
- Harmoniser les photographies par un étalonnage chromatique cohérent (température chaude, ombres légèrement relevées, saturation naturelle).
- Superposer le grain tactile discret (`.bg-noise` avec filtre SVG `feTurbulence` à opacité < 0.04) pour apporter une texture de papier d'art ou de lin naturel.

---

## 📐 3. Composition, Asymétrie & Continuité

### Le Principe du Plan-Séquence Ininterrompu
- Le site est un long-métrage : chaque section s'emboîte organiquement dans la suivante sans rupture visible.
- **Interdiction formelle** de créer un « fil conducteur » au premier degré (ligne SVG ou point sur le côté). La continuité se manifeste par la cohérence spatiale, le rythme des animations et la métamorphose des arrière-plans.

### La Déambulation Asymétrique (« L'Effet Cassé »)
- Briser la symétrie de la grille 12 colonnes.
- **Découplage de la photo et de la description** : ne pas enfermer l'image et son texte dans une même boîte rigide. L'image dérive à une vitesse de parallaxe propre, le texte glisse en décalage temporel ou spatial.
- Répartir les cartes en quinconce, avec des largeurs inégales et des hauteurs décalées.

### Typographie 2.5D Flottante & Règle Anti-Collision
- Les lettrages monumentaux d'arrière-plan (18vw à 25vw) flottent en retrait avec une opacité mesurée (10% à 18%).
- **Calibrage strict** : étager les hauteurs et les vitesses pour que les lettres ne se superposent jamais de façon brouillonne ou illisible lors du défilement.

---

## 🌿 4. Iconographie Botanique & Sceaux Sur-Mesure

- **Refus des packs d'icônes standardisés** (Lucide, Heroicons, FontAwesome) pour les symboles cardinaux du lieu.
- **Création de vecteurs d'orfèvrerie intégrés au code** :
  - Palmiers stylisés aux nervures fines, anneaux de stipe distincts et palmes incurvées en apesanteur.
  - Sceaux d'authenticité rotatifs circulaires (texte incurvé sur un arc SVG qui tourne lentement en 24s).
  - Monogrammes géométriques gravés inspirés du patrimoine local ou de l'architecture du site.

---

## ✍️ 5. Le Verbe & l'Écriture

- **Titres courts, tranchants et poétiques**.
- **Suppression impitoyable des superlatifs creux** (« unique », « exceptionnel », « inoubliable », « l'art de vivre réinventé »). Le prestige s'exprime par la précision du détail (le grain d'une essence de bois, l'heure exacte de la marée, le geste d'un artisan) plutôt que par l'auto-congratulation marketing.
