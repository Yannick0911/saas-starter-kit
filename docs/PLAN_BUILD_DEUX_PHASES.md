# Plan du Build en Deux Phases (Premium)

Ce document décrit la séparation du pipeline de build pour inclure la génération asynchrone d'assets par Gemini (via Antigravity / `agy`) avant la construction finale par Claude.

## 1. Phase A (Claude) - Direction Artistique & Briefs
**Objectif :** Définir la vision avant de générer la moindre image.
1. **Processus** : Claude lit `ESSENCE.md`, le `Manifeste`, et le brief client.
2. **Sortie 1** : Création de `DESIGN_DIRECTION.md` (3 directions, notes, et choix final).
3. **Sortie 2** : Création de `docs/brief-visuel.json` contenant deux tableaux :
   - `images` : `[ { "id": "hero_01", "sujet": "...", "cadrage": "...", "lumiere": "...", "ratio": "16:9", "palette": ["#C4623C", "#F8F4EE"], "usage": "Background Hero", "filename": "hero_01.jpg" } ]`
   - `videos` : `[ { "id": "plan_01", "but": "...", "duree": 8, "ratio": "16:9", "mouvement_camera": "...", "lumiere": "...", "ancres_palette": ["..."], "boucle": true, "elements_a_eviter": "...", "filename": "hero_01.mp4" } ]`
4. **Arrêt** : Claude s'arrête explicitement ici. Il ne scaffold pas le site. 

## 2. Phase Gemini (Génération)
Puisque `agy` rencontre des problèmes d'authentification sous SSH (Mission 5), l'exécution de Gemini est déléguée au **n8n-systemd-worker.sh**.
1. **Exécution** : Un `.job` demande à `agy` de lire `brief-visuel.json` et de générer les images demandées (via l'outil `generate_image`).
2. **Extraction (Le Sas Airlock)** : Les images générées aboutissent dans le répertoire `brain` de Gemini. 
   - *Besoin* : Créer un script `tools/lib/airlock.py` (ou modifier `gout-extract.py` en ce sens) pour isoler les `.png/.jpg` du dossier `brain` de la dernière session Gemini et les copier vers le répertoire `assets-gemini/` du projet client.

## 3. Phase B (Claude) - Construction (`--resume`)
**Objectif :** Coder le site avec les assets définitifs.
1. **Processus** : Le pipeline relance Claude avec le flag `--resume` (reprise de la conversation de la Phase A).
2. **Construction** : Claude scaffold le projet (Next.js, Tailwind). Il intègre les scènes complexes (d'après l'Inventaire) en utilisant **Paper Shaders** et les images générées présentes dans `assets-gemini/`.

## 4. Nœuds N8N à ajouter (Types exacts)
Dans le workflow N8N, les nœuds suivants doivent être insérés entre l'étape actuelle "Prompt Claude" et une nouvelle étape "Prompt Claude (Resume)" :
- **Node `n8n-nodes-base.executeCommand` (Génération Gemini)** : Au lieu d'appeler `agy` directement en SSH, ce nœud exécute : `echo "agy --task 'Générer images brief-visuel.json' --wait" > ~/.local/state/n8n-queue/phase_gemini_${ID}.job`
- **Node `n8n-nodes-base.executeCommand` (Vérification / Polling)** : Un nœud qui vérifie la présence du fichier `.log` de la tâche pour confirmer la fin.
- **Node `n8n-nodes-base.if` (Échec doux)** : Vérifie si le dossier `assets-gemini/` contient les images attendues. 
  - *Chemin True* : Phase B normale.
  - *Chemin False (Échec doux)* : La Phase B est lancée, mais Claude est instruit d'utiliser des placeholders statiques ou Unsplash.

## 5. Coûts estimés et Mesures (`ledger.jsonl`)
- **Phase A (Claude)** : ~50k tokens in, 2k tokens out (Coût : ~0.18$)
- **Génération Gemini** : 4 à 6 appels `generate_image` (Coût variable, quota Google AI Pro partagé. Surveiller la saturation).
- **Phase B (Claude, `--resume`)** : ~60k tokens in (le contexte est rechargé), 4k tokens out (Coût : ~0.25$)
- **Coût total par build** : ~0.45$ à 0.60$ (hors génération vidéo Flow/Veo qui reste manuelle et semi-automatisée à l'ingestion).
- **Mesure** : L'outil `n8n-build.sh` devra parser l'utilisation du quota Gemini et inscrire le delta dans `ledger.jsonl`.
