# Inventaire des Scènes Architecturales

Cet inventaire recense les "scènes" majeures (sections React/GSAP) récurrentes extraites de nos implémentations de référence (Maison d'Akoula et Koffi & Diabaté Architectes). Elles constituent le catalogue des expériences visuelles premium à réutiliser.

## 1. Le Hero Monumental
- **Exemples** : `Hero.tsx` (Akoula), `SolarBriseSoleilCanvas.tsx` (Koffi)
- **Description** : Scène d'ouverture vertigineuse. Au lieu d'un simple fade-in, l'utilisateur "plonge" physiquement dans la scène via un fort effet de scale (ex: 1 vers 5) ou un rendu Canvas interactif (jeu de lumière brise-soleil).
- **Rôle** : Asseoir immédiatement la dimension premium et physique du projet.

## 2. Le Zoom Macro par Masque (TextMaskZoom)
- **Exemples** : `TextMaskZoom.tsx` (Présent dans Akoula et Koffi)
- **Description** : L'utilisateur scrolle et traverse littéralement la typographie géante pour "tomber" dans la matière. Le lettrage sert de masque (*clip-path* ou SVG mask) à une vidéo ou une image riche en texture (bois de teck pour Akoula, béton et végétal pour Koffi).
- **Rôle** : Casser la barrière de l'écran, rendre la matière palpable (le "toucher" digital).

## 3. La Déambulation Asymétrique (Sticky Gallery)
- **Exemples** : `StickyPavillons.tsx` (Akoula), `StickyLandmarks.tsx` (Koffi)
- **Description** : Section à épinglage (ScrollTrigger pin) où le défilement vertical se transforme en déambulation asymétrique. Application typique de "l'effet cassé" : les images défilent à une vélocité différente des textes, sans alignement rigide.
- **Rôle** : Mettre en valeur les pavillons ou les réalisations majeures en forçant l'utilisateur à ralentir et contempler, évitant le défilement frénétique.

## 4. La Profondeur Stratifiée (Depth Section)
- **Exemples** : `LagoonDepthSection.tsx` (Akoula), `ArchitecturalDepthSection.tsx` (Koffi)
- **Description** : Exploitation de la parallaxe sur 3 couches minimum (premier plan flouté/proche, sujet central, typographie 2.5D flottante en arrière-plan). La vitesse de chaque couche est différente.
- **Rôle** : Créer l'illusion d'un espace 3D profond (immersion dans la lagune ou dans un volume architectural) pour immerger le visiteur dans l'atmosphère spatiale du lieu.

---
*Note: Ces composants sont les piliers de notre direction artistique. Ils doivent être utilisés avec discernement, en veillant à la continuité cinématographique et à la fluidité (budget de performance).*
