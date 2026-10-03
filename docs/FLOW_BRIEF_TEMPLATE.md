# Template de Brief Vidéo Flow (Veo 3.1)

Ce document décrit le format utilisé par le pipeline de build pour générer les briefs de vidéos cinématiques (destinées à être créées semi-automatiquement via Google Flow par le propriétaire).

## Structure du Brief

```markdown
### [ID du Plan / Nom du fichier attendu]
- **But dans le site** : (ex: Hero en boucle, transition, ambiance d'arrière-plan)
- **Durée** : 8 s
- **Ratio** : (ex: 16:9 pour desktop, 9:16 pour mobile)
- **Mouvement de caméra** : (ex: Panoramique lent, Dolly in, Statique)
- **Lumière** : (ex: Solaire, golden hour, tamisée)
- **Ancres de palette** : (ex: Terre cuite, ivoire, or brossé)
- **Boucle possible** : Oui / Non
- **Éléments à éviter** : (Toujours inclure : texte généré, logos, visages identifiables, faux locaux imitant le client)
- **Image de départ (optionnelle)** : (Chemin vers l'image générée par Gemini)
- **Nom de fichier attendu** : `[slug_projet]_[id].mp4`
```

---

## Exemples d'application

### Exemple 1 : Hôtel de Luxe (La Maison d'Akoula)
```markdown
### Plan 01 - Hero Lagune
- **But dans le site** : Hero cinématique en boucle d'arrière-plan.
- **Durée** : 8 s
- **Ratio** : 16:9 (Desktop)
- **Mouvement de caméra** : Vol lent en rase-mottes (Dolly in) au-dessus de l'eau.
- **Lumière** : Solaire, fin de journée (Golden Hour), reflets intenses.
- **Ancres de palette** : Sable doré, bleu lagon profond, ivoire.
- **Boucle possible** : Oui (seamless loop).
- **Éléments à éviter** : Aucun texte, pas de visages, pas d'architecture de façade spécifique (pour ne pas inventer un faux hôtel).
- **Image de départ** : `assets-gemini/lagune_initiale.jpg`
- **Nom de fichier attendu** : `akoula_hero_desktop.mp4`
```

### Exemple 2 : Restaurant Gastronomique (Saakan)
```markdown
### Plan 02 - Texture Culinaire
- **But dans le site** : Transition au scroll (TextMaskZoom) pour révéler la matière.
- **Durée** : 8 s
- **Ratio** : 9:16 (Mobile)
- **Mouvement de caméra** : Plan macro statique, très faible profondeur de champ.
- **Lumière** : Chaleureuse, clair-obscur, lumière directionnelle rasante.
- **Ancres de palette** : Rouge épice, noir charbon, éclats d'huile dorée.
- **Boucle possible** : Non.
- **Éléments à éviter** : Visages de cuisiniers, texte, marques d'assiettes.
- **Image de départ** : `assets-gemini/sauce_macro.jpg`
- **Nom de fichier attendu** : `saakan_texture_mobile.mp4`
```
