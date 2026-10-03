# Inventaire Exhaustif des Scènes (Akoula Lab V2)

Ce document remplace l'ancien inventaire partiel. Il documente exhaustivement les scènes monolithiques et composants organiques identifiés dans `src/app/lab/page.tsx`.

## 1. La Plongée du Hero (Acte I)
- **Nom** : Hero Bespoke "Akoula" avec Plongée 3D
- **Combinaison du manifeste** : Espace Physique (Profondeur) + Sur-mesure (Bespoke)
- **Fichier et lignes** : `src/app/lab/page.tsx:1208-1341` (logique d'animation L.395-462)
- **Dépendances** : GSAP, ScrollTrigger, `lenis`
- **Champs de contenu** : Titre principal (lettre O géante), vidéo d'arrière-plan, sous-titres, texte de baseline
- **Valeurs de marque à transformer en variables** : Police du grand titre (`--font-display`), couleurs d'overlay, vitesse de plongée (`--transition-duration`)
- **Défauts connus** : Tâche longue (Long Task) au chargement initial du composant Hero (JS lourd sur le calcul de taille du masque).
- **Verdict** : À généraliser (pattern de "plongée" applicable à d'autres projets SaaS ou Portfolio).

## 2. Les Lames "Guillotine" (Transitions)
- **Nom** : Transitions Brutales "Guillotine"
- **Combinaison du manifeste** : Brutalisme / Effet Cassé + Cinématique
- **Fichier et lignes** : `src/app/lab/page.tsx` (Logique L.506-547)
- **Dépendances** : GSAP, ScrollTrigger
- **Champs de contenu** : Couleur des blocs de transition, vitesse
- **Valeurs de marque à transformer en variables** : Couleurs des lames (`--color-guillotine`), courbes d'accélération (`--ease-shock`)
- **Défauts connus** : Sur certains mobiles, l'animation de taille (scale) peut provoquer un Layout Thrashing si elle n'est pas limitée à `transform: scale()`.
- **Verdict** : Propre au client dans sa forme actuelle, mais l'idée de *Transition Cassée* est réutilisable.

## 3. Déambulation en Cartes / Typographies Flottantes (Actes II & III)
- **Nom** : Atmosphères en dérive asymétrique / Demeures
- **Combinaison du manifeste** : Asymétrie et Organique + Typographie Monumentale
- **Fichier et lignes** : `src/app/lab/page.tsx:1343-1888` (Logique L.549-722)
- **Dépendances** : GSAP, ScrollTrigger
- **Champs de contenu** : Listes d'images, descriptions courtes, mots-clés superposés
- **Valeurs de marque à transformer en variables** : Polices pour les mots flottants (`--font-accent`), décalages d'asymétrie (`--spacer-drift`)
- **Défauts connus** : Les textes peuvent se superposer de façon illisible si l'écran est très étroit ou si la longueur des mots n'est pas anticipée.
- **Verdict** : Réutilisable. Le pattern de "dérive" (drift) est excellent.

## 4. Le Diptyque Contre-Défilement (Acte IV)
- **Nom** : Diptyque Asymétrique Contra-Scroll (60/40)
- **Combinaison du manifeste** : Asymétrie et Organique + Mouvement Cinématique
- **Fichier et lignes** : `src/app/lab/page.tsx:1890-2012` (Logique L.724-781)
- **Dépendances** : GSAP, ScrollTrigger
- **Champs de contenu** : Images gauche, textes droite (ou inversement), ratios 60/40.
- **Valeurs de marque à transformer en variables** : Vitesse du contre-scroll (`--scroll-parallax-speed`), couleurs de fond des blocs textes
- **Défauts connus** : Très coûteux en peinture (paint) si les images ne sont pas optimisées, problème potentiel d'accessibilité (perte de repère).
- **Verdict** : À généraliser pour les sections "Features" des SaaS.

## 5. Le Zoom Matière Épinglé (Acte V)
- **Nom** : Zoom Kinétique dans la Matière (Ralenti)
- **Combinaison du manifeste** : Rythme Émotionnel (Ralenti/Étiré) + Toucher et Matière
- **Fichier et lignes** : `src/app/lab/page.tsx:2014-2156` (Logique L.783-922)
- **Dépendances** : GSAP, ScrollTrigger (pinning)
- **Champs de contenu** : Titres superposés, Image/Vidéo haute résolution pour le fond
- **Valeurs de marque à transformer en variables** : Échelle du zoom final (`--zoom-scale`), délai avant déclenchement.
- **Défauts connus** : Le "pinning" avec GSAP peut entrer en conflit avec certaines implémentations natives de smooth scrolling si les z-index sont mal gérés.
- **Verdict** : À généraliser (très fort impact mémoriel).

## 6. L'Épilogue (Acte VI)
- **Nom** : Épilogue Majestueux & Horizon Solaire
- **Combinaison du manifeste** : Silence et Contraste (Espace de respiration final)
- **Fichier et lignes** : `src/app/lab/page.tsx:2158-2226` (Logique L.924-1094)
- **Dépendances** : GSAP, ScrollTrigger
- **Champs de contenu** : Slogan final, liens de conclusion, formulaire de contact éventuel
- **Valeurs de marque à transformer en variables** : Espace négatif supérieur (`--spacer-epilogue`), taille de la police finale
- **Défauts connus** : Manque parfois d'appel à l'action clair (CTA).
- **Verdict** : Réutilisable.

## 7. Composants Spécifiques : L'Horloge Locale
- **Nom** : Widget Horloge Locale
- **Combinaison du manifeste** : Bespoke (Détail de soin)
- **Fichier et lignes** : `src/app/lab/page.tsx`
- **Dépendances** : Hooks React (`useEffect`, `setInterval`), `date-fns` ou équivalent
- **Champs de contenu** : Fuseau horaire (ex: "Africa/Abidjan")
- **Valeurs de marque à transformer en variables** : Typographie monospace ou serif (`--font-mono`), format (12h/24h)
- **Défauts connus** : Hydration Mismatch fréquent dans Next.js (l'heure serveur diffère de l'heure client lors du premier rendu).
- **Verdict** : Réutilisable (si correction de l'Hydration Mismatch).

## 8. Les Sceaux
- **Nom** : Sceaux Décoratifs (Botanique/Solaire)
- **Combinaison du manifeste** : L'Élégance du Signe
- **Fichier et lignes** : `src/app/lab/page.tsx:1268`
- **Dépendances** : CSS pur (Rotation continue en `@keyframes`)
- **Champs de contenu** : Texte circulaire (SVG textPath)
- **Valeurs de marque à transformer en variables** : Vitesse de rotation, couleur du trait SVG
- **Défauts connus** : Le rendu du texte le long d'un chemin SVG peut être saccadé sur certains vieux navigateurs.
- **Verdict** : À généraliser.

## 9. L'Icône de Palmier
- **Nom** : Icônes d'Orfèvrerie Botanique (Palmiers)
- **Combinaison du manifeste** : Bespoke / Identitaire
- **Fichier et lignes** : `src/app/lab/page.tsx:55`
- **Dépendances** : SVGs natifs
- **Champs de contenu** : Code SVG
- **Valeurs de marque à transformer en variables** : Aucune (généralement remplacé par un logo SVG injecté).
- **Défauts connus** : Hardcodé pour le client Akoula.
- **Verdict** : Propre au client (doit être remplacé par un slot SVG personnalisable).

---

## Schéma JSON de contenu commun aux scènes (Draft)

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "properties": {
    "site": {
      "type": "object",
      "properties": {
        "timezone": { "type": "string", "example": "Africa/Abidjan" },
        "accentIconSvg": { "type": "string", "description": "SVG path for the accent icon (like the palm tree)" }
      }
    },
    "scenes": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "type": {
            "type": "string",
            "enum": ["hero_plongee", "diptyque", "derive_cartes", "zoom_matiere", "epilogue"]
          },
          "content": {
            "type": "object",
            "properties": {
              "headline": { "type": "string" },
              "subhead": { "type": "string" },
              "media": {
                "type": "array",
                "items": {
                  "type": "object",
                  "properties": {
                    "url": { "type": "string" },
                    "alt": { "type": "string" },
                    "type": { "type": "string", "enum": ["image", "video", "shader"] }
                  }
                }
              },
              "callToAction": { "type": "string" }
            }
          },
          "options": {
            "type": "object",
            "properties": {
              "speed": { "type": "string", "enum": ["slow", "normal", "fast"] },
              "reverse": { "type": "boolean" },
              "theme": { "type": "string", "enum": ["light", "dark", "transparent"] }
            }
          }
        },
        "required": ["type", "content"]
      }
    }
  }
}
```
