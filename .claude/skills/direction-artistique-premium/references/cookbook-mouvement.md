# Cookbook de mouvement (recettes a adapter, jamais a empiler)

Choisis selon l'identite. Pour l'API exacte, appuie-toi sur les skills gsap ; pour toute
version de bibliotheque, lis la documentation installee. Chaque recette porte son repli.

1. **Choregraphie d'arrivee.** Une seule timeline : rideau ou `clip-path` qui s'ouvre, titre
   decoupe par lignes masquees (SplitText), media qui se dezoome de 1,12 a 1, puis navigation
   et CTA.
   - Duree totale : 2,2 s au plus.
   - Repli : etat final direct.
   - Piege : le texte et l'image du hero doivent etre dans le HTML des le depart (sinon le LCP
     est retarde).
2. **Hero cinematique vivant.** Boucle video muette avec poster, ou shader (eau, lumiere,
   grain) ; le media descend plus lentement que le texte au defilement.
   - Repli : poster.
3. **Revelation editoriale.** Texte revele par lignes ou par mots au defilement (SplitText et
   ScrollTrigger, scrub doux), ou remplissage de couleur mot a mot.
   - Pour : histoire, manifeste.
4. **Revelation d'images.** `clip-path` inset qui s'ouvre pendant que l'image interieure se
   dezoome (contre-echelle). Varie l'axe selon la grille.
5. **Profondeur multicouche.** Deux a quatre calques a vitesses differentes ; titre place
   derriere un sujet detoure.
   - Pour : paysage, batiment, plat signature.
6. **Recit epingle.** Section epinglee dont une timeline scrubee raconte un parcours (arrivee
   en bateau, lagune, pavillon).
   - Deux sections epinglees au plus par page.
   - Mobile : version courte, non epinglee.
7. **Defilement horizontal.** Galerie de chambres ou d'experiences, epinglee, qui defile a
   l'horizontale.
   - Repli mobile : carrousel natif `scroll-snap`.
8. **Galerie a glisser.** Draggable et Inertia, avec un curseur « Glisser ».
   - Repli : defilement tactile natif.
9. **Cartes empilees collantes.** `sticky` ; les cartes precedentes reduisent legerement
   d'echelle.
   - Pour : offres, chiffres cles.
10. **Texte-masque et traversee.** Mot geant rempli d'image ou de video, puis zoom jusqu'au
    plein cadre. Une seule fois par site.
11. **Typographie geante et marquee.** Titre XXL rogne par le cadre ; marquee dont la vitesse
    ou l'inclinaison suit la velocite du defilement. A doser avec sobriete pour le luxe.
12. **Curseur contextuel et boutons magnetiques.** Le curseur devient « Voir » ou « Reserver » ;
    les boutons sont attires vers le pointeur (`quickTo`).
    - Uniquement sous `pointer: fine`.
13. **Liste survolee avec image.** Survoler une liste (restaurants, experiences) fait apparaitre
    une image qui suit le pointeur ; version distorsion WebGL si le budget le permet.
    - Desktop uniquement.
14. **Transitions de page.** View Transitions (experimental dans Next, toujours avec repli) ou
    calque aux couleurs de la marque qui couvre puis decouvre, avec le titre de la page
    suivante.
    - Moins de 900 ms.
15. **Menu plein ecran.** Liens en tres grand, entree en cascade, image de fond qui change au
    survol.
16. **Micro-interactions.** Soulignement qui se dessine, remplissage des boutons, focus
    visibles, champs vivants, retour apres envoi, compteurs, horloge locale (« 14:32 a
    Assinie »).
17. **Matiere vivante.** Grain (`feTurbulence` statique), lumiere qui glisse lentement, degrade
    maille.
    - Jamais de grain anime en plein ecran sur mobile.
18. **Son d'ambiance optionnel.** Desactive par defaut, bouton discret (vagues, cuisine).
    - Jamais d'autoplay.
19. **Objet 3D signature.** Un seul objet (sceau, coquillage, monogramme en relief) qui reagit
    au defilement ou au pointeur.
    - Charge a la demande, avec poster.
20. **Fin de page.** Le footer est un final : typographie enorme, CTA, adresse, horloge locale,
    retour en haut anime.

## Sources de recettes (pour comprendre, jamais pour copier des assets)
- **Codrops** (tympanus.net/codrops) : plus de 500 demos sous licence MIT. Si du code est
  repris, conserve sa notice de licence en commentaire.
- **Demonstrations officielles GSAP.**
