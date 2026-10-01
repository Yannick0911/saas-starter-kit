# 40. Mouvement des vitrines premium & Direction Artistique

S'applique quand `PROJECT_STATUS.md` déclare « Type de projet : vitrine premium ». Pour ce type
de projet, prime sur les consignes de retenue de la règle 30.

> **Document fondamental** : Se référer au `MANIFESTE_DIRECTION_ARTISTIQUE_VISION_CREATEUR.md`
> (dans le skill `direction-artistique-premium` et `references-maison`).

## Principe
Le mouvement fait partie du livrable et de l'émotion narrative. Il ne se mesure pas au nombre d'effets,
mais à la force d'un ou deux moments signature, à la continuité sans cassure du récit visuel, et à la
noblesse d'un langage de mouvement partagé. Le choix des recettes est libre (cookbook de mouvement)
et se justifie par l'âme du lieu et du client.

## Exigences de Direction Artistique
1. **Un ou deux moments signature**, décrits dans `DESIGN_DIRECTION.md` et `docs/motion-plan.md`
   (hero plongeant 3D, traversée de typographie monumentale, zoom matière macroscopique).
2. **Continuité cinématographique ininterrompue** : le site est un plan-séquence. Les sections
   s'emboîtent sans friction. Interdiction d'ajouter des séparateurs de section artificiels ou
   un « fil » dessiné sur le côté pour symboliser la continuité.
3. **Transitions de rupture percutantes** : introduire au moins un claquement d'obturateur ou
   un volet géométrique (« slam transition » / guillotine) à un pivot narratif majeur pour
   créer un électrochoc visuel.
4. **Déambulation & Effet cassé** : les cartes et blocs d'offres ne sont pas sagement alignés
   dans une grille rigide. Décorréler l'axe Y et la vitesse de l'image de ceux de sa description.
5. **Dramaturgie du tempo de scroll** : vélocité de scroll raccourcie et réactive pour éviter
   la fatigue ; décélération volontaire et cadence contemplative sur l'épilogue final.
6. **Un langage de mouvement en jetons** (courbes, durées) utilisé partout ; aucune valeur
   d'animation codée en dur hors des jetons.
7. **Une chorégraphie d'arrivée** sur la page d'accueil ; pas de préchargeur décoratif de plus
   de 1,5 s.
8. **Des micro-interactions d'orfèvrerie** sur tous les éléments interactifs (liens, boutons
   magnétiques, cartes déambulantes, sceaux d'authenticité rotatifs).

Un fondu-montée identique appliqué à chaque bloc ne satisfait aucune de ces exigences.

## Garde-fous Techniques (120 FPS Direct GPU)
- `prefers-reduced-motion` respecté partout, avec un repli statique soigné.
- Effets de pointeur sous `pointer: fine` uniquement, avec un repli tactile.
- Aucune animation de `width`, `height`, `top` ou `left` : uniquement `transform` et `opacity`.
- Three.js et canvas :
  - chargés à la demande depuis un composant client, jamais dans le bundle initial ;
  - absents sans WebGL, sous reduced-motion, et sur mobile s'ils sont trop lourds ;
  - avec un poster statique obligatoire pour un LCP < 1.5s.
- GSAP : contextes nettoyés au démontage avec `gsap.context()` ; Lenis synchronisé avec
  ScrollTrigger via le ticker partagé.
- Performance : zéro saccade, zéro fuite mémoire lors du scroll rapide.
- Accessibilité AA : contraste suffisant (texte sombre sur fond solaire, texte ivoire sur
  fond espresso), focus visible, texte réel dans le DOM.

## Traçabilité
Dans `PROJECT_STATUS.md` : sections « Effets livrés » et « Effets envisagés et écartés, et
pourquoi ».
