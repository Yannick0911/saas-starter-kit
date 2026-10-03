# Cookbook de mouvement (recettes à adapter, jamais à empiler)

> **Document lié** : Consulter impérativement `references/MANIFESTE_DIRECTION_ARTISTIQUE_VISION_CREATEUR.md` pour comprendre la philosophie et l'esprit qui animent ces recettes.

Choisis selon l'identité du client. Pour l'API exacte, appuie-toi sur les skills gsap ; pour toute version de bibliothèque, lis la documentation installée. Chaque recette porte son repli.

---

## 🏛️ Recettes Fondamentales (1 à 20)

1. **Chorégraphie d'arrivée.** Une seule timeline : rideau ou `clip-path` qui s'ouvre, titre découpé par lignes masquées (SplitText), média qui se dézoome de 1,12 à 1, puis navigation et CTA.
   - Durée totale : 2,2 s au plus.
   - Repli : état final direct.
   - Piège : le texte et l'image du hero doivent être dans le HTML dès le départ (sinon le LCP est retardé).
2. **Hero cinématique vivant.** Boucle vidéo muette avec poster, ou shader (eau, lumière, grain) ; le média descend plus lentement que le texte au défilement.
   - Repli : poster statique.
3. **Révélation éditoriale.** Texte révélé par lignes ou par mots au défilement (SplitText et ScrollTrigger, scrub doux), ou remplissage de couleur mot à mot.
   - Pour : histoire, manifeste.
4. **Révélation d'images.** `clip-path` inset qui s'ouvre pendant que l'image intérieure se dézoome (contre-échelle). Varie l'axe selon la grille.
5. **Profondeur multicouche.** Deux à quatre calques à vitesses différentes ; titre placé derrière un sujet détouré.
   - Pour : paysage, bâtiment, plat signature.
6. **Récit épinglé.** Section épinglée dont une timeline scrubée raconte un parcours (arrivée en bateau, lagune, pavillon).
   - Deux sections épinglées au plus par page.
   - Mobile : version courte, non épinglée.
7. **Défilement horizontal.** Galerie de chambres ou d'expériences, épinglée, qui défile à l'horizontale.
   - Repli mobile : carrousel natif `scroll-snap`.
8. **Galerie à glisser.** Draggable et Inertia, avec un curseur « Glisser ».
   - Repli : défilement tactile natif.
9. **Cartes empilées collantes.** `sticky` ; les cartes précédentes réduisent légèrement d'échelle.
   - Pour : offres, chiffres clés.
10. **Texte-masque et traversée.** Mot géant rempli d'image ou de vidéo, puis zoom jusqu'au plein cadre. Une seule fois par site.
11. **Typographie géante et marquee.** Titre XXL rogné par le cadre ; marquee dont la vitesse ou l'inclinaison suit la vélocité du défilement. À doser avec sobriété pour le luxe.
12. **Curseur contextuel et boutons magnétiques.** Le curseur devient « Voir » ou « Réserver » ; les boutons sont attirés vers le pointeur (`quickTo`).
    - Uniquement sous `pointer: fine`.
13. **Liste survolée avec image.** Survoler une liste (restaurants, expériences) fait apparaître une image qui suit le pointeur ; version distorsion WebGL si le budget le permet.
    - Desktop uniquement.
14. **Transitions de page.** View Transitions (expérimental dans Next, toujours avec repli) ou calque aux couleurs de la marque qui couvre puis découvre, avec le titre de la page suivante.
    - Moins de 900 ms.
15. **Menu plein écran.** Liens en très grand, entrée en cascade, image de fond qui change au survol.
16. **Micro-interactions.** Soulignement qui se dessine, remplissage des boutons, focus visibles, champs vivants, retour après envoi, compteurs, horloge locale (« 17:42 à Assinie »).
17. **Matière vivante.** Grain (`feTurbulence` statique), lumière qui glisse lentement, dégradé maille.
    - Jamais de grain animé en plein écran sur mobile.
18. **Son d'ambiance optionnel.** Désactivé par défaut, bouton discret (vagues, murmure de cuisine).
    - Jamais d'autoplay.
19. **Objet 3D signature.** Un seul objet (sceau, coquillage, monogramme en relief) qui réagit au défilement ou au pointeur.
    - Chargé à la demande, avec poster statique.
20. **Fin de page.** Le footer est un final : typographie énorme, CTA, adresse, horloge locale, retour en haut animé.

---

## ⚡ Recettes d'Auteur Forgées sur le Lab V6 (21 à 27)

21. **Hero 3D Plongeant & Traversée Vertigineuse.**
    - *Intention* : Immerger physiquement l'utilisateur dès le premier geste de scroll en simulant une caméra qui s'enfonce dans le décor.
    - *Mécanisme* : 
      - Le titre principal (ex: *Italiana* 12vw) subit un scale progressif de 1 vers 5 avec translateZ, donnant l'illusion que l'utilisateur traverse le lettrage.
      - L'arrière-plan subit une bascule de perspective (rotateX de 0deg vers 15deg) et une translation vers le bas, imitant une plongée en piqué vers la surface du sol ou de l'eau.
    - *Repli* : Parallaxe classique d'opacité et d'échelle douce sur mobile.

22. **Transitions Brutales « Guillotine & Obturateur » (Slam Transitions).**
    - *Intention* : Casser la monotonie des fondus mous en introduisant des électrochocs visuels aux charnières narratives.
    - *Mécanisme* : Deux ou trois lames géométriques massives aux teintes fortes (ex: Espresso brossé et Or laiton) se croisent à très haute vélocité (< 350ms) au franchissement d'un seuil de scroll, affichant un court énoncé d'impact, avant de s'écarter instantanément pour dévoiler la section suivante.
    - *Repli* : Transition par `clip-path` progressif sans saccade.

23. **Typographie 2.5D Flottante & Lisible (Anti-Chevauchement).**
    - *Intention* : Donner une profondeur architecturale monumentale sans sacrifier la lecture.
    - *Mécanisme* :
      - Mots d'ambiance géants (18vw à 25vw) placés en z-index négatif derrière les cartes de contenu.
      - Chaque lettre ou mot possède sa propre vélocité relative (Y: -30% vs +15% pour la carte).
      - Règle anti-collision : calibrer les marges et décalages verticaux pour qu'aucun mot ne vienne se superposer confusément sur un autre lors du scroll.
    - *Repli* : Texte statique avec opacité douce (0.12) et overflow masqué.

24. **Déambulation Dissymétrique & « Effet Cassé ».**
    - *Intention* : Échapper à la rigidité des grilles catalogues. Créer une promenade sensorielle imprévisible.
    - *Mécanisme* :
      - Les cartes sont réparties en quinconce avec des marges horizontales et verticales variables.
      - L'image et son bloc descriptif sont décorrélés : ils ne partagent pas le même conteneur rigide. L'image dérive plus lentement que sa description, créant un décalage rythmique élégant.
      - Ajout d'un *velocity skewing* microscopique (déformation de 1° à 2° selon la vitesse de la molette) pour une sensation vivante et élastique.
    - *Repli* : Disposition en quinconce statique sans déformation.

25. **Zoom Macro Sensoriel & Pénétration de Matière.**
    - *Intention* : Rendre hommage au travail de la main, aux textures nobles (bois tourné, vannerie, terre cuite, fil d'or).
    - *Mécanisme* : Section épinglée avec timeline étirée (longueur de scroll confortable). L'image globale subit un zoom progressif vers un détail macroscopique haute résolution via un masque `clip-path` circulaire. La typographie d'accompagnement est minimaliste et s'estompe pour laisser parler la matière.
    - *Repli* : Diptyque vue d'ensemble / détail côte à côte.

26. **Épilogue Majestueux & Cadence Contemplative.**
    - *Intention* : Suspendre le temps avant la sortie du site, créer un sentiment de plénitude et d'au revoir mémorable.
    - *Mécanisme* :
      - Décélération programmée du scroll : la timeline finale demande un geste plus ample pour faire progresser les derniers éléments.
      - Titre final d'adieu monumental baigné d'une lueur dorée mouvante.
      - Horloge locale en direct et bouton d'action magnétique à attraction douce.
    - *Repli* : Bloc de conclusion traditionnel et statique.

27. **Mouvement Ambiant Continu & Brise Organique.**
    - *Intention* : Éliminer la sensation de « page morte » entre deux coups de molette.
    - *Mécanisme* :
      - Micro-animations autonomes en CSS/GSAP : ondulation subtile d'ombres de palmes ou de feuillage en superposition (`mix-blend-mode: multiply` ou `overlay`), reflet liquide oscillant doucement, grain imperceptible.
      - Entièrement suspendu sous `prefers-reduced-motion`.
    - *Repli* : Fond statique avec grain texture fixe.

---

## 🧩 COMBINAISONS D'AGENCEMENT MODULAIRES (Guide d'Assemblage)

Pour concevoir des expériences complètes et adaptées à chaque brief client sans jamais répéter le même schéma :

| Combinaison | Profil Métier | Enchaînement Narratif | Effet Signature Principal |
|---|---|---|---|
| **Alpha — La Traversée** | Hôtellerie d'exception, Châteaux, Domaines | Hero 3D Plongeant (21) → Récit Épinglé (6) → Guillotine Slam (22) → Épilogue (26) | Plongée vertigineuse traversant le lettrage vers le paysage |
| **Bêta — Le Diptyque Contra-Scroll** | Mode, Haute Joaillerie, Parfumerie | Ouverture Rideau (1) → Split Contra-Scroll (Images ↑ / Mots ↓) → Zoom Macro (25) → Footer Final (20) | Tension visuelle asymétrique entre image et verbe |
| **Gamma — La Déambulation Vivante** | Résidences, Galeries d'Art, Édition | Hero Typographique XXL (11) → Déambulation Asymétrique « Effet Cassé » (24) → Typo 2.5D (23) → Épilogue (26) | Cartes et textes décorrélés flottant à contretemps |
| **Delta — La Matière Pure** | Artisanat d'Art, Gastronomie, Céramique | Hero Minimaliste Solaire → Révélation d'Images (4) → Zoom Macro Sensoriel (25) → Liste Survolée (13) | Immersion microscopique dans le grain et la texture |
| **Epsilon — Le Choc Électrique** | Événementiel exclusif, Clubs privés, Nightlife | Hero Vidéo Masqué (10) → Slam Guillotine (22) → Typo Marquee Scrub (11) → Boutons Magnétiques (12) | Ruptures angulaires brutales et typographies monumentales |

---

## 🛠️ Sources & Références
- **Codrops** (tympanus.net/codrops) : Démos sous licence MIT.
- **GSAP Showcase officiel** : Patterns certifiés GreenSock.
- **Manifeste Créateur** : `references/MANIFESTE_DIRECTION_ARTISTIQUE_VISION_CREATEUR.md`.

---

## 🎨 Matières vivantes (Paper Shaders)
Package : `@paper-design/shaders-react`
**Coût réel mesuré** : ~570 Ko de JavaScript additionnel et une tâche longue d'initialisation bloquante d'environ 1 087 ms. Ce n'est pas « gratuit ».

**Règles strictes de performance** :
- **Chargement différé obligatoire** : Chargement après le premier rendu via import dynamique (ex: `next/dynamic` sans SSR) + `requestIdleCallback`.
- **Ligne de flottaison (Above the fold)** : Au plus UN seul shader au-dessus de la ligne de flottaison, et obligatoirement couvert par un poster CSS statique le temps du chargement.
- **Mobile** : Ne **jamais** l'activer sur mobile sans fournir un repli d'image/CSS (Fallback).
- **Contexte actif** : Monter/démonter impérativement avec `IntersectionObserver` et s'assurer que `prefers-reduced-motion` désactive le WebGL.

28. **Dégradé Maillé** : `<MeshGradient />`.
    - Repli : Un background-image linéaire CSS ou radial.
29. **Grain** : `<GrainGradient />`.
    - Repli : Image statique avec bruit superposé.
30. **Texture de Papier** : `<PaperTexture />`.
    - Repli : Background CSS avec image de papier.
31. **Verre Cannelé** : `<FlutedGlass image={url} />`.
    - Repli : Filtre CSS `backdrop-filter: blur()`.
32. **Eau sur photo** : `<Water image={url} />`.
    - Repli : Image statique.
33. **Demi-teinte (Halftone)** : `<HalftoneCmyk image={url} />`.
    - Repli : Image filtrée CSS `filter: grayscale(1) sepia(1)`.
34. **Métal Liquide** : `<LiquidMetal image={svgUrl} />`.
    - Repli : SVG statique.
35. **Tramage (Dithering)** : `<Dithering />`.
    - Repli : CSS statique pointillé.
