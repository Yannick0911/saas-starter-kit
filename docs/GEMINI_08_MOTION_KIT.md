# Mission 8 : Moteur de Scènes (Motion Kit)

## Objectif
Extraire les scènes Premium (Akoula V6, Koffi & Diabaté) pour en faire des composants standardisés, performants et prêts à être injectés par Claude lors de la construction des sites.

## Architecture retenue
Le starter-kit (`saas-starter-kit`) ne contenant pas de projet Next.js racine, nous allons créer un répertoire `saas-starter-kit/motion-kit/` qui contiendra :
1. Les composants sources React/GSAP (`components/`)
2. Les shaders avec chargement conditionnel et fallback (`components/shaders/`)
3. Une application de test minimaliste (Banc d'essai Next.js) dans `saas-starter-kit/motion-kit/banc-essai/` pour tester et valider sans erreur console et avec zéro WebGL sur mobile.

## Liste des scènes à standardiser (issues de l'Inventaire)
- `HeroPlongee.tsx` (Hero Bespoke avec profondeur 3D)
- `TransitionGuillotine.tsx` (Lames brutales de transition)
- `DiptyqueAsymetrique.tsx` (Contra-scroll 60/40)
- `ZoomMatiere.tsx` (Épinglage et plongée kinétique)
- `DeriveCartes.tsx` (Déambulation asymétrique)

## Règles de performance strictes
Conformément à la Mission 7F, tout composant shader (`@paper-design/shaders-react`) utilisé dans ces scènes doit respecter le pattern :
```tsx
import dynamic from 'next/dynamic';
import { useMediaQuery } from '@/hooks/useMediaQuery'; // Ou équivalent pour détecter le mobile / reduced-motion

const ShaderFallback = () => <div className="shader-poster-css-fallback" />;

const DynamicShader = dynamic(() => import('@paper-design/shaders-react').then(mod => mod.MeshGradient), {
  ssr: false,
  loading: () => <ShaderFallback />
});
```
Le chargement doit se faire via `requestIdleCallback` (ou au défilement via `IntersectionObserver`). Aucun shader ne s'exécutera sur mobile.

## Prochaines étapes de réalisation
1. Initialiser le banc d'essai (`npx create-next-app banc-essai`).
2. Créer et rapatrier les composants un par un depuis `la-maison-d-akoula`.
3. Passer le Linter (0 erreur).
4. Mesurer l'empreinte JS et valider l'absence de WebGL sur mobile.
