# ÉTAT UNIFIÉ DU PIPELINE

## 1. Composants (saas-starter-kit)
- `tools/convert-video-to-frames.sh` | c12475d
- `tools/extract-site.sh` | 52b9d68
- `tools/init-project.sh` | 7468cec
- `tools/n8n-build.sh` | 6174e35
- `tools/n8n-extract-inputs.sh` | 81d3043
- `tools/n8n-init-project.sh` | 62002ad
- `tools/n8n-ledger.sh` | 317f1e4
- `tools/n8n-porte1.sh` | 62002ad
- `tools/n8n-register-delivery.sh` | cc1d51c
- `tools/new-premium-project.sh` | d23b035
- `tools/porte1-check.sh` | 62002ad
- `tools/porte1-static-guard.sh` | 62002ad
- `tools/visual-check.sh` | 9bf2ec0
- `.claude/skills/direction-artistique-premium` | cc1d51c
- `.claude/skills/frontend-design` | 0253905
- `.claude/skills/gsap-core` | 0253905
- `.claude/skills/gsap-performance` | 0253905
- `.claude/skills/gsap-plugins` | 0253905
- `.claude/skills/gsap-react` | 0253905
- `.claude/skills/gsap-scrolltrigger` | 0253905
- `.claude/skills/gsap-timeline` | 0253905
- `.claude/skills/gsap-utils` | 0253905
- `.claude/skills/impeccable` | fcddc88
- `.claude/skills/ui-ux-pro-max` | ffb08ef
- `tools/n8n-sandbox-settings.json` | 58ea0a5

## 2. Run Koffi & Diabaté Architectes
**Fichiers produits par le pipeline n8n (`~/.local/state/n8n-pipeline/koffi-diabate-architectes/`) :**
- `build.json` : `{"state": "TERMINE", "session_id": "5c5fcf2c-0f21-4fcb-b620-1f9be6df3d64", "num_turns": 115, "total_cost_usd": 5.5384832, "is_error": true, "subtype": "success", "result": "You've hit your session limit · resets 9:50pm (Africa/Abidjan)"}`
- `porte1.json` : `{"state": "TERMINE", "attempts": 1, "porte1": "NON_EXECUTEE", "details": "{\"duration_api_ms\":0,\"stop_reason\":\"stop_sequence\",\"session_id\":\"17043220-ba38-4b18-9333-18d0caaaf8bc\",\"total_cost_usd\":0,\"usage\":{\"output_tokens_details\":{\"thinking_tokens\":0},\"input_tokens\":0,\"cache_creation_input_tokens\":0,\"cache_read_input_tokens\":0,\"output_tokens\":0,\"server_tool_use\":{\"web_sear"}`
- `worker.err` : Vide.
- `ledger.jsonl` : `{"slug": "koffi-diabate-architectes", "date": "2026-10-01T18:17:49.873196+00:00", "build": {"cout": 5.5384832, "tours": 115, "duree": null, "subtype": "success", "session": "5c5fcf2c-0f21-4fcb-b620-1f9be6df3d64"}, "porte1": {"verdict": "NON_EXECUTEE", "nombre_d_appels": 1, "duree": 4}, "gemini": null}`

**Commits du projet :**
Ce qu'a produit le pipeline :
- `6feae88 chore: socle Next.js 16, jetons de design et de mouvement, direction artistique`
- `573f4dc feat(logique): filtrage des projets, horloges locales et brief de projet`
- `f67949d feat(home): assemblage de la page d'accueil (Hero, PiseChapter, ProjectsHover, DistinctionsRail)`

La refonte faite ensuite avec Gemini :
- `6118977 feat(manifeste): refonte intégrale de l'expérience Koffi & Diabaté selon le Manifeste V2`
- `8acc25d fix(polish): suppressHydrationWarning sur html et élimination des avertissements Three.js`

## 3. Constats ouverts
- `ui-ux-pro-max` : Les chemins absolus vers `${CLAUDE_PLUGIN_ROOT}` devaient être modifiés.
- Prompt de build : Détails perdus ("dossier blueprint contient...", chemin "impeccable", "livré le mouvement"), mentions de `manifeste.md` sans le chemin complet.
- `references-maison` : Pas de captures de référence pour l'instant.
- Akoula : `docs/MANIFESTE_DIRECTION_ARTISTIQUE_VISION_CREATEUR.md` a été modifié par l'audit (pointeur) mais n'a pas été commité.
- Mission 1B : Aucun commit correspondant aux tags `[g1b-N]` n'a été trouvé. Le travail n'a pas été fusionné ou initié sur cette base.

## 4. Questions ouvertes pour le propriétaire
1. Dois-je entamer la mission 1B ou considérons-nous qu'elle est en attente / obsolète suite à ces révisions globales ?
2. L'authentification `agy` sous SSH est désormais résolue en exportant les variables d'environnement du bus de session (`XDG_RUNTIME_DIR` et `DBUS_SESSION_BUS_ADDRESS`). L'exécutable sous `~/.local/bin/agy` peut donc être lancé de manière asynchrone sans surcoût de clés API.
3. Le format de rapport `porte1.json` tronqué est-il problématique pour le parsing de vos scripts N8N ? (Il s'est arrêté brutalement après cache_read_input_tokens).
