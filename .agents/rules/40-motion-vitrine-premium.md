# 40. Mouvement des vitrines premium

S'applique quand `PROJECT_STATUS.md` declare « Type de projet : vitrine premium ». Pour ce type
de projet, prime sur les consignes de retenue de la regle 30.

## Principe
Le mouvement fait partie du livrable et de l'identite. Il ne se mesure pas au nombre d'effets,
mais a la force d'un ou deux moments signature et a la coherence d'un langage de mouvement. Le
choix des recettes est libre (skill direction-artistique-premium et son cookbook) et se
justifie par l'identite du client.

## Exigences
1. **Un ou deux moments signature**, decrits dans `DESIGN_DIRECTION.md` et `docs/motion-plan.md`
   (intention, emplacement, recette, repli).
2. **Un langage de mouvement en jetons** (courbes, durees) utilise partout ; aucune valeur
   d'animation codee en dur hors des jetons.
3. **Une choregraphie d'arrivee** sur la page d'accueil ; pas de prechargeur decoratif de plus
   de 1,5 s.
4. **Des transitions entre les pages** (View Transitions avec repli, ou calque).
5. **Des micro-interactions** sur tous les elements interactifs (liens, boutons, cartes, menu,
   formulaires).
6. **Un mouvement lie au defilement la ou il raconte quelque chose** (revelations, epinglage,
   profondeur), pas partout a l'identique.

Un fondu-montee identique applique a chaque bloc ne satisfait aucune de ces exigences.

## Garde-fous
- `prefers-reduced-motion` respecte partout, avec un repli statique soigne.
- Effets de pointeur sous `pointer: fine` uniquement, avec un repli tactile.
- Aucune animation de largeur, hauteur, top ou left : transform, opacity, clip-path, filter.
- Three.js et canvas :
  - charges a la demande depuis un composant client, jamais dans le bundle initial ;
  - absents sans WebGL, sous reduced-motion, et sur mobile s'ils sont trop lourds ;
  - avec un poster statique.
- GSAP : contextes et ScrollTrigger nettoyes au demontage ; Lenis synchronise avec
  ScrollTrigger selon la documentation installee.
- Performance : LCP de la page d'accueil mesure, hero precharge, images dimensionnees.
- Accessibilite AA : contraste, focus visible, texte reel dans le DOM pour tout texte anime.

## Tracabilite
Dans `PROJECT_STATUS.md` : sections « Effets livres » et « Effets envisages et ecartes, et
pourquoi ».
