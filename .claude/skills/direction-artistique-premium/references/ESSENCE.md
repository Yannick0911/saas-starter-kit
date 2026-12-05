# 🏛️ ESSENCE DU MANIFESTE DE DIRECTION ARTISTIQUE

> **Document complet** : `references/manifeste.md`. Ce résumé exécutif est lu à chaque build.

---

## ⚠️ RÈGLE 0 & RÈGLE 0 BIS (ANTI-CLONE)

> **Règle 0. L'identité du client prime. Ces règles sont une boîte à outils, pas un moule. Si une règle contredit l'identité, le brief ou le contexte (un spa calme, un restaurant nocturne, une marque austère), l'identité gagne : tu l'écris dans PROJECT_STATUS.md avec ta raison.**

> **Règle 0 bis, anti-clone. Chaque site se distingue des derniers livrés. Lis `~/dev/references-maison/LIVRES.md` et change au moins 3 de ces 4 éléments : famille de polices des titres, couleur dominante, moment signature, structure du hero.**

---

## 🧭 PROLOGUE : ESPRIT DE LECTURE

Ne lis pas ces règles au premier degré (voir l'incident du « fil conducteur », où l'IA a dessiné une ligne sur l'écran au lieu d'assurer une fluidité narrative). Cherche l'intention et le souffle derrière chaque principe.

---

## 📐 LES 7 PRINCIPES CARDINAUX

1. **Continuité cinématographique ininterrompue [PRINCIPE]** : Le site est un plan-séquence où les sections s'emboîtent organiquement sans couture ; interdiction absolue de matérialiser la continuité par un gadget visuel (fil ou ligne séparatrice).
2. **Transitions de rupture percutantes (« Le Coup de Guillotine ») [PRINCIPE]** : Aux pivots narratifs, intercaler une transition brutale et brève (claquement d'obturateur ou volet géométrique) pour réveiller le spectateur et magnifier la douceur qui suit.
3. **Typographie d'auteur 2.5D flottante & lisible [PRINCIPE]** : Lettrages d'ambiance monumentaux (18-25vw) dérivant en arrière-plan à opacité douce, étagés avec rigueur pour ne jamais se chevaucher ni devenir illisibles.
4. **Asymétrie vivante & « Effet cassé » [PRINCIPE]** : Décorréler l'axe Y et la vitesse de l'image de ceux de sa légende ; cartes en quinconce avec déambulation libre et subtil *velocity skewing*.
5. **Dramaturgie du tempo de scroll [PRINCIPE]** : Défilement raccourci et nerveux dans les passages d'exploration ; décélération marquée et respiration suspendue sur les matières nobles et l'épilogue.
6. **Lumière & noblesse des matériaux [PRINCIPE]** : Trouver la vérité chromatique du sujet au lieu d'appliquer un dark mode par défaut ; bannir les masques noirs paresseux sur les photos ; texture microscopique `.bg-noise`.
7. **Orfèvrerie graphique sur-mesure [PRINCIPE]** : Proscrire les packs d'icônes génériques sans retouche ; intégrer des symboles vectoriels singuliers (monogrammes gravés, sceaux rotatifs en 24s).

---

## 🧩 LES 6 COMBINAISONS MODULAIRES D'AGENCEMENT

1. **Alpha - La Traversée** (Hôtels de prestige, domaines) : Caméra 3D plongeant vers le sol/l'eau avec traversée et mise à l'échelle monumentale (scale 1 vers 5) du mot d'ouverture.
2. **Bêta - Le Diptyque Contra-Scroll** (Mode, joaillerie, gastronomie) : Écran scindé où les photographies montent à gauche tandis que les poèmes et détails descendent à droite.
3. **Gamma - La Déambulation Vivante** (Résidences privées, galeries d'art) : Cartes asymétriques en quinconce avec décalage de scrub image/texte sur fond de typographie 2.5D flottante.
4. **Delta - La Matière Pure** (Artisanat d'art, céramique, ébénisterie) : Révélation par masque circulaire s'élargissant vers le cœur microscopique d'une texture noble.
5. **Epsilon - Le Choc Électrique** (Clubs privés, événements sélects) : Lames géométriques massives claquant à très haute vitesse pour une rupture visuelle radicale.
6. **Zêta - L'Épilogue Majestueux** (Clôture d'expérience) : Décélération solennelle du scroll, typographie d'adieu monumentale, brise continue et bouton d'action magnétique.

---

## 🛠️ BUDGETS MESURABLES & RÈGLE TECHNIQUE

- **LCP ≤ 2,5 s** (mesuré en local, indicatif).
- **CLS ≤ 0,1**.
- **Au plus 5 tâches longues (> 50 ms)** sur un défilement scripté complet.
- **Aucun chunk Three.js chargé sur mobile**, sous `prefers-reduced-motion` ou sans WebGL.
- **Aucun débordement horizontal à 390 px**.
- **Règle 3D/Canvas** : Three.js et les canvas sont chargés à la demande depuis un composant client (`'use client'`), par un import dynamique dont l'export est vérifié (export par défaut, ou `.then(m => m.Nom)`), avec un poster. Dans les versions récentes de Next, `ssr: false` n'est pas permis dans un composant serveur : vérifie dans la documentation installée. La preuve se fait par les requêtes réseau, pas par la lecture du code.
- **Zéro recalcul de layout** : animations uniquement sur `transform` et `opacity`.
- **Nettoyage mémoire** : `gsap.context()` obligatoire dans chaque composant React.

---

## 📋 CHECKLIST BORNÉE (2 PASSES MAX)

Procédure : **2 passes de correction au plus** ; si un point reste en échec, documente-le dans `PROJECT_STATUS.md` et continue.

- [ ] **Règles 0 et 0 bis** : L'identité du client a-t-elle primé ? 3 éléments sur 4 diffèrent-ils des derniers sites livrés dans `LIVRES.md` ?
- [ ] **Anti-générique** : Mise en page décentrée, asymétrie, aucune ressemblance avec un template.
- [ ] **Continuité sans couture** : Enchaînement en plan-séquence, zéro ligne/fil séparateur artificiel.
- [ ] **Effet cassé** : Décorrélation de vitesse et d'axe entre images et descriptions.
- [ ] **Typographie de caractère** : Polices d'auteur nobles, aucun lettrage banalisé (*Inter*, *Roboto*, *Arial*).
- [ ] **Moment signature** : Au moins un instant mémorable tenu avec rigueur.
- [ ] **Transitions & Tempo** : Ruptures percutantes et vélocité de défilement maîtrisée.
- [ ] **Budgets tenus** : LCP ≤ 2,5s, CLS ≤ 0,1, ≤ 5 tâches longues, zéro débordement à 390 px.
