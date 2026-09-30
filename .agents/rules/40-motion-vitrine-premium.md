# Règle 40 : Mouvement et Effets pour Vitrine Premium

Cette règle s'applique impérativement lorsque `PROJECT_STATUS.md` déclare :
`Type de projet : vitrine premium` (ou section « Stack et décisions clés »).

---

## 1. Principe directeur

Pour un projet vitrine premium, **le mouvement fait partie intégrante du livrable**.
L'ambition visuelle et la dynamique spatiale définissent la valeur perçue du site.

- **Primauté sur la règle 30** : Les consignes de retenue de la règle 30 (« pas d'obligation », « CSS natif d'abord », réserve sur GSAP) s'effacent ici. Le recours à GSAP, ScrollTrigger, Lenis et Three.js est pleinement attendu et encouragé.
- **Performance par l'ingénierie, pas par l'abstention** : La performance et les Core Web Vitals se préservent par des techniques rigoureuses (chargement différé, code splitting, imports dynamiques `ssr: false`, dimensionnement des textures, replis poster), jamais par la suppression préventive des effets visuels.
- **Sobriété sélective** : Le principe de sobriété (ponytail, YAGNI) s'applique à l'architecture logicielle et aux dépendances superflues, mais **ne doit en aucun cas brider les effets visuels** exigés par cette règle.

---

## 2. Minimum de 8 recettes distinctes obligatoires

Le site doit implémenter un **minimum de 8 recettes distinctes**, dont les **5 recettes obligatoires** suivantes :

### Les 5 recettes obligatoires :
1. **Hero animé** : Jamais une image statique seule. Parallaxe multicouche (fond, sujet, typographie), texte-masque avec zoom, ou entrée scénarisée avec timeline coordonnée. L'image de fond ou poster doit être préchargée (`priority` sur `next/image`).
2. **Révélation de texte liée au scroll sur un passage éditorial** : Texte découpé par mot ou ligne (SplitText ou masques de lignes), révélé progressivement lors du défilement via ScrollTrigger scrub ou scrub progressif. Le texte brut doit rester présent et indexable dans le DOM.
3. **Parallaxe à 2 couches ou plus, ou section épinglée (pinning)** : Déplacement différentiel d'éléments au scroll (fond vs premier plan) ou section dont le défilement est temporairement bloqué pendant qu'une animation interne se déroule (ScrollTrigger `pin: true`).
4. **Transition de page** : Next.js 16 ne supportant pas d'option native `experimental.viewTransition` dans sa configuration, la transition entre pages doit être gérée soit via `document.startViewTransition()` (si supporté par le navigateur client, avec fallback transparent) soit via un calque/rideau de transition GSAP animé lors des changements d'itinéraire.
5. **Moment WebGL / Three.js sobre** : Scène 3D sobre (canvas interactif, distorsion shader, globe/sphère ou objet signature) chargée dynamiquement (`next/dynamic` avec `ssr: false`). Repli obligatoire par poster statique sur mobile (`pointer: coarse`), sans WebGL ou sous `prefers-reduced-motion`.

### Au moins 3 recettes additionnelles parmi :
6. **Cartes empilées collantes (sticky stacking cards)** : Cartes avec `position: sticky`, empilement échelonné, léger redimensionnement (`scale`) et estompage au fil du scroll.
7. **Bouton ou curseur magnétique** : Éléments attirés par le pointeur avec interpolation fluide (GSAP `quickTo` ou lerp). Restreint impérativement à `pointer: fine` avec repli tactile.
8. **Distorsion d'image au survol (liquid distortion)** : Shader de déformation ou transition au hover de pointeur, repli tactile statique.
9. **Typographie géante ou marquee** : Titres démesurés rognés par le cadre, défilement continu ou scrub horizontal au scroll.
10. **Révélation d'images par `clip-path`** : Dévoilement géométrique ou masque d'image s'ouvrant au scroll.
11. **Chiffres animés / compteurs de prestige** : Compteurs numériques s'animant lors de l'entrée dans le viewport.
12. **Section à défilement horizontal** : Conteneur large défilant horizontalement pendant l'épinglage de la section au scroll vertical.
13. **Préchargeur sobre** : Écran d'accueil scénarisé avec logo vectoriel, jauge fine et transition en rideau vers la page.
14. **Fond vidéo avec poster** : Vidéo d'ambiance en boucle muette avec attributs `playsInline`, `muted`, `loop`, et image de poster obligatoire.
15. **Micro-interactions de cartes** : Élévation subtile, halo lumineux ou reflets légers au survol.

> *Règle d'exclusion* : Un simple fondu générique (fade-in) répété sur chaque élément ne constitue en aucun cas une recette valide.

---

## 3. Ancrage dans les inspirations réelles

Au moins **3 des 8 recettes** doivent être directement tracées à des effets mesurés dans les fichiers `<prefix>_EFFETS.md` des sites d'inspiration du projet, avec la source explicitement citée (ex. « Parallaxe d'images : mesuré sur thedrake.ca, palier 20-50% » ou « Pinned card overlay : mesuré sur scorpios.com via ScrollTrigger »).

---

## 4. Gardes techniques et robustesse

- **Accessibilité (`prefers-reduced-motion`)** : Respect obligatoire. Toute animation continue ou translation de scroll doit être désactivée ou réduite à un fondu simple lorsque `@media (prefers-reduced-motion: reduce)` est actif. Lenis doit être initialisé avec `respectReducedMotion: true` ou désactivé dans ce mode.
- **Repli tactile** : Tout effet reposant sur le déplacement de la souris (curseur magnétique, distorsion au hover) doit être conditionné par `@media (pointer: fine)` et désactivé sur écran tactile (`pointer: coarse`).
- **Propriétés compositées uniquement** : N'animer que `transform`, `opacity`, `clip-path` et `filter`. Ne jamais animer les propriétés géométriques (`width`, `height`, `top`, `left`, `margin`, `padding`) qui provoquent des recalculs de layout (reflow).
- **Import dynamique du WebGL** : Tout composant Three.js ou canvas 3D doit être importé via `dynamic(() => import('./Component'), { ssr: false })` avec un composant de chargement affichant l'image de poster.
- **Nettoyage rigoureux des contextes d'animation** :
  - Tout code GSAP doit être encapsulé dans un `gsap.context()` ou nettoyé au démontage du composant :
    ```javascript
    useEffect(() => {
      const ctx = gsap.context(() => {
        // animations et ScrollTriggers ici
      }, containerRef);
      return () => ctx.revert();
    }, []);
    ```
- **Synchronisation officielle Lenis + ScrollTrigger** :
  L'intégration de Lenis avec ScrollTrigger doit suivre scrupuleusement la documentation installée de Lenis :
  ```javascript
  import Lenis from 'lenis';
  import 'lenis/dist/lenis.css';
  import gsap from 'gsap';
  import { ScrollTrigger } from 'gsap/ScrollTrigger';

  gsap.registerPlugin(ScrollTrigger);

  const lenis = new Lenis({
    autoRaf: false,
  });

  lenis.on('scroll', ScrollTrigger.update);

  gsap.ticker.add((time) => {
    lenis.raf(time * 1000);
  });

  gsap.ticker.lagSmoothing(0);
  ```
  Au démontage du composant racine, `lenis.destroy()` doit être appelé.

---

## 5. Traçabilité obligatoire

1. **Fichier `docs/motion-plan.md`** : Doit être rédigé avant toute implémentation de code d'animation, structuré selon le format :
   `| Effet observé | Source (Inspiration / Règle) | Recette | Emplacement dans le site | Repli mobile & reduced-motion |`
2. **Fichier `PROJECT_STATUS.md`** : Doit contenir deux sections dédiées :
   - « **Effets livrés** » : Liste exhaustive des recettes livrées et testées avec leur composant associé.
   - « **Effets non livrés et pourquoi** » : Justification technique écrite pour chaque effet envisagé mais écarté. Aucune recette du cahier des charges ne peut être abandonnée sans justification explicite.

---

## 6. Dosage esthétique Luxe

- **Pacing et courbes** : Privilégier les transitions amples et progressives (`power2.out`, `power3.out`, durées de 0.8s à 1.4s), jamais de rebonds élastiques violents ni de mouvements saccadés.
- **Densité visuelle** : Peu d'effets simultanés dans le même viewport (1 à 2 animations actives à la fois).
- **Sobriété** : Rien de ludique, « cartoon » ou enfantin. Le mouvement sert la prestance, l'espace et l'élégance de la marque.
