# DIRECTIVES DE DESIGN (Généré depuis Blueprint & Effets)

## 1. Couleurs et Rôles
- `--content-text-color` : **white**

## 2. Typographie
- Non spécifié

## 3. Espacements & Dimensions
- Non spécifié

## 4. Rayons (Border Radius)
- Non spécifié

## 5. Ombres (Shadows)
- Non spécifié

## 6. Mouvement (Courbes, durées, effets mesurés)

### Variables CSS (Transitions & Timings)
- Non spécifié

### Effets mesurés (Synthèse)
- **Effets de scroll mesurés** : 0 distinct(s) [MESURÉ]
- **Instances ScrollTrigger actives** : 0 [MESURÉ]
- **Interactions de survol mesurées** : 0 [MESURÉ]
- **Bannière consentement fermée** : Non détectée ou fermée [MESURÉ]
- **Changements DOM dynamiques (mutations observées)** : 0 [MESURÉ]
- **Captures enregistrées** : load-0.3s.jpg, load-1.0s.jpg, load-2.0s.jpg, load-3.0s.jpg [MESURÉ]
- **Comportement introductif** : les captures montrent l'évolution visuelle entre 0.3s et 3.0s (rideau, montée en opacité ou spinner initial). [INFÉRÉ]
- Aucun lien interne navigable identifié [MESURÉ]
- **Captures mobile** : mobile-00.jpg, mobile-50.jpg, mobile-100.jpg (0%, 50%, 100% de la hauteur) [MESURÉ]
- Analyse terminée dans le délai sans incident bloquant. [MESURÉ]
- [INFÉRÉ] Les bibliothèques non exposées sur window peuvent être embarquées dans des bundles compilés sans altérer leur fonctionnement visuel.

## 7. À faire et à éviter
- **À FAIRE** : Utiliser rigoureusement ces variables CSS globales pour garantir la cohérence visuelle.
- **À FAIRE** : Lier les animations complexes à GSAP ou ScrollTrigger s'ils sont mentionnés dans les effets mesurés, sinon privilégier CSS.
- **À FAIRE** : S'assurer que le mouvement respecte toujours la requête média `prefers-reduced-motion`.
- **À ÉVITER** : Injecter de nouvelles couleurs hexadécimales en dur.
- **À ÉVITER** : Empiler de multiples bibliothèques d'animation. Respecter celles détectées.
- **À ÉVITER** : Créer des espacements arbitraires en dehors du système établi.
