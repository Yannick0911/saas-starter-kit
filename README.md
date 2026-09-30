# SaaS Starter Kit — v2 (durci)

Socle réutilisable pour chaque nouveau projet SaaS. v2 = fichiers durcis
après audit croisé OWASP Top 10:2025, OWASP API Security Top 10, recherche
2025-2026 sur les risques spécifiques au vibe coding (slopsquatting,
injection de prompt, RLS Supabase), et droit ivoirien/RGPD.

## Contenu de ce dossier

- `.agents/rules/00-code-quality-core.md` — socle qualité stack-agnostique
  (+ CI, migrations, observabilité)
- `.agents/rules/05-ai-agent-safety.md` — **nouveau** : risques spécifiques
  au code généré par IA (dépendances hallucinées, injection de prompt,
  niveaux d'autonomie, test RLS obligatoire)
- `.agents/rules/10-security-checklist.md` — checklist sécurité durcie
  (mapping OWASP 2025, Argon2id, BOLA, CORS, webhooks, en-têtes HTTP,
  supply chain)
- `.agents/rules/15-privacy-legal-checklist.md` — **nouveau** : Loi
  ivoirienne n°2013-450/ARTCI + RGPD si audience internationale
- `.agents/rules/20-launch-checklist.md` — checklist lancement/SEO
  (+ Core Web Vitals, accessibilité WCAG 2.2 AA)
- `.agents/rules/25-project-conventions.md` — **nouveau** : registre de
  ports partagé (`~/dev/PORTS.md`), standard anti-emoji dans l'UI
- `.agents/rules/30-web-design-workflow.md` — **nouveau** : reverse
  engineering de sites de référence, bibliothèques DESIGN.md, vocabulaire
  motion design, vérification visuelle via le browser subagent Antigravity
- `.agents/rules/35-premium-feel-checklist.md` — checklist ressenti premium,
  système de composants, copywriting, direction artistique et motion
- `.agents/rules/40-motion-vitrine-premium.md` — **nouveau** : standard de
  mouvement et 8 recettes d'animation obligatoires pour vitrines premium
- `.agents/rules/45-tendances-design-2026.md` — **nouveau** : 15 techniques
  classées, palettes luxe et direction anti-IA issues des tendances 2026
- `rules-extensions/` — extensions par stack, à créer au fur et à mesure
  (`RULES.python-fastapi.md`, `RULES.node-next.md`...)

## Outils installés une fois pour toutes (globaux, pas par projet)

| Outil | Rôle | Commande |
|---|---|---|
| superpowers | Méthodologie SDLC (brainstorm → plan → TDD → review) | `agy plugin install https://github.com/obra/superpowers` |
| ponytail | Anti-sur-ingénierie, code minimal | `agy plugin install https://github.com/DietrichGebert/ponytail` |

## Outils installés par projet

| Outil | Rôle | Commande |
|---|---|---|
| impeccable | Design anti-slop, skill actif par défaut | `npx impeccable install` puis `/impeccable init` (projet neuf) ou `/impeccable document` (projet existant) |
| gitleaks | Scan de secrets pre-commit + CI | voir section outillage sécurité du tuto |

## Décisions prises (ne pas réinstaller sans relire pourquoi)

- `emilkowalski/skills` : uniquement `ask-sonner`, `pick-ui-library`,
  `animate` en usage ponctuel — jamais en skill "always-on" pour éviter un
  conflit avec impeccable.
- `taste-skill` : non installé (redondant avec impeccable). À revoir
  seulement pour les skills de génération d'images de référence si un projet
  en a besoin.
- `orca`, `loop-engineering` : mis de côté, à réévaluer une fois plusieurs
  projets/clients actifs en simultané.

## Séquence de démarrage d'un nouveau projet

1. `mkdir mon-projet && cd mon-projet && git init`
2. Copier `.agents/rules/` de ce kit dans le nouveau projet.
3. Ajouter l'extension de stack pertinente dans `rules-extensions/`.
4. `npx impeccable install`
5. Ouvrir Antigravity dans le dossier du projet, taper `/impeccable init`.
6. Décrire l'idée en langage naturel — laisser le skill `brainstorming` de
   superpowers poser ses questions avant tout code.
7. Avant mise en production : demander un audit contre
   `10-security-checklist.md`, `15-privacy-legal-checklist.md` et
   `20-launch-checklist.md`, plus `/impeccable audit`.

## Séquence pour un projet déjà entamé

Voir le tuto associé — la différence principale : un audit de baseline
(secrets déjà commités, RLS déjà en place ou non, dépendances déjà
installées) doit précéder toute mise en place des nouvelles règles, pour ne
pas confondre dette technique préexistante et nouveau travail.
