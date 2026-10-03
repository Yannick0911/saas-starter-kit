# Plan du Build en Deux Phases (v2)

Ce document décrit l'architecture du build en deux phases pour le pipeline n8n, orchestré au niveau du worker bash (`tools/n8n-build.sh`). Cette approche préserve le contrat strict avec n8n via `build.json` (7 champs invariables) sans nécessiter de modification ni de nouveaux nœuds dans le workflow n8n.

---

## Architecture Générale

Le build est scindé en deux phases autonomes exécutées successivement dans le même worker de fond :
- **Phase A (Direction Artistique & Briefs)** : exploration créative et cadrage visuel.
- **Phase B (Construction en Session Neuve)** : développement complet du site en consommant les livrables de la Phase A.

La Phase B s'exécute dans une **session neuve** (aucun `--resume`). Les livrables de la Phase A étant écrits sur disque (`DESIGN_DIRECTION.md` et `docs/brief-visuel.json`), la session neuve garantit un contexte propre, évite l'accumulation inutile de tokens d'historique et élimine les risques d'état divergent.

---

## 1. Étape 9.1 : Build en Deux Phases (Sans Gemini - Implémenté)

### A. Phase A - Direction Artistique & Briefs
- **Rôle** : Directeur Artistique & Lead Designer.
- **Plafonds** : `--max-turns 60`, `--max-budget-usd 4`.
- **Processus** : absorption du Manifeste, des règles du starter kit, du brief de marque et des inspirations. Application obligatoire du skill `direction-artistique-premium`.
- **Livrables attendus** :
  1. `DESIGN_DIRECTION.md` : 3 directions explorées, notées, et sélection de la direction argumentée.
  2. `docs/brief-visuel.json` : objet JSON contenant le tableau `images` avec pour chaque image : `id` (unique), `sujet`, `cadrage`, `lumiere`, `ratio`, `palette`, `usage`, `filename` (conforme à `^[a-z0-9][a-z0-9_-]*\.(jpg|jpeg|png|webp)$`).
- **Arrêt strict** : aucun code, aucun scaffolding, aucun téléchargement d'asset en Phase A.

### B. Validation & Sas Technique
Entre les deux phases, le script bash effectue les vérifications suivantes :
1. **Validation des artefacts** : `DESIGN_DIRECTION.md` non vide, `docs/brief-visuel.json` syntaxiquement valide (vérifié via Node.js), tableau `images` non vide, identifiants uniques, noms de fichiers normalisés et sécurisés (rejet absolu de `..`, de slashs ou d'extensions non supportées).
2. **Copie automatique du Motion Kit** : les composants de scènes (`motion-kit/banc-essai/src/components/`) sont copiés par le script vers `src/components/motion-kit/` du projet client (garantit que les composants existent sans dépendre de l'agent).
3. **Gestion des échecs en Phase A** :
   - Si la Phase A échoue, est coupée par max-turns/budget ou produit des artefacts invalides : la Phase B **n'est pas lancée**. Le statut est marqué `is_error=true` avec `subtype="phase_a_incomplete"` (évitant qu'une limite de tours en A ne déclenche à tort la Porte 1 n8n sur un projet non codé).
   - Si la Phase A est bloquée par un dépassement de quota ("session limit" / "usage limit") : la Phase B **n'est pas lancée**, et le message brut de quota ainsi que son `subtype` sont fidèlement conservés dans `build.json`.

### C. Phase B - Construction
- **Rôle** : Lead Developer & Creative Developer.
- **Plafonds** : `--max-turns 300`, `--max-budget-usd 16`.
- **Session** : session NEUVE (`claude -p`).
- **Processus** : lecture de `DESIGN_DIRECTION.md`, absorption de `docs/brief-visuel.json`, assemblage des composants du Motion Kit, intégration des images Unsplash calibrées selon le brief visuel via `curl`, scaffolding, développement des pages, passage de la boucle visuelle et tests de validation.

### D. Persistance d'État & Idempotence
- **`phase.json`** : fichier d'état interne situé à côté de `build.json`, mis à jour de façon atomique (`mktemp` + `os.replace`), consignant les métriques et statuts de chaque phase.
- **`BUILD_FROM=B`** : permet de relancer directement la Phase B si la Phase A est déjà marquée `ok` et que ses artefacts sont intacts sur disque.
- **`build.json`** : agrégation finale conforme au contrat n8n (7 champs) :
  - `session_id` : session de B (ou de A si B n'a pas démarré).
  - `num_turns` : somme A + B.
  - `total_cost_usd` : somme A + B.
  - `is_error`, `subtype`, `result` : statut de la dernière phase exécutée (sauf surcharge explicite pour échec de A).

### E. Configuration (`pipeline.conf`)
- Fichier : `~/.config/n8n-pipeline/pipeline.conf` (gabarit : `docs/pipeline.conf.example`).
- Lecture sécurisée par `awk` (liste blanche stricte : `GEMINI_IMAGES`, `GEMINI_CRITIC`). Jamais de `source` ni d'`eval`.
- En étape 9.1, les options `GEMINI_*=on` sont ignorées avec un avertissement (`WARN`) dans les logs du worker.

---

## 2. Étape 9.2 : Intégration Asynchrone de Gemini (À venir)

L'étape 9.2 ajoutera l'orchestration des modèles Gemini entre la Phase A et la Phase B :
1. **Génération d'assets visuels (`GEMINI_IMAGES=on`)** :
   - Lecture de `docs/brief-visuel.json`.
   - Génération asynchrone des visuels via Gemini (`generate_image`).
   - Sas d'extraction ("airlock") copiant les images générées vers `public/images/` ou `assets-gemini/`.
   - Repli doux automatique : en cas d'échec ou d'indisponibilité de Gemini, la Phase B bascule en mode Unsplash / assets programmatiques sans casser le build.
2. **Critique visuelle augmentée (`GEMINI_CRITIC=on`)** :
   - Analyse critique automatisée des captures de rendu via un sous-agent de critique multimodale.
