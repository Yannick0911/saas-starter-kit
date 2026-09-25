# tools/extract-design-system/ — deux outils distincts, deux usages distincts

Ce dossier contient **deux outils d'extraction séparés**. Ils ne se fusionnent
jamais, même si leur logique de crawl (Playwright, multi-pages, 4 pages max,
même gestion d'erreur par page) se ressemble : leur donnée cible et leur
cadre légal d'usage sont complètement différents.

## `extractor.js` — site d'INSPIRATION

Usage : `node extractor.js <url>`

Capture le **design** d'un site tiers pris comme référence visuelle
(palette CSS via `getComputedStyle`, `@keyframes`, règles de transition,
bibliothèques d'animation détectées, structure HTML par route, images).
Utilisé par `tools/init-project.sh <url>` pour produire le
`<PROJET>_BLUEPRINT.md` d'un nouveau projet.

**Cadre légal** : le site analysé est une inspiration tierce, pas un
client. On ne persiste jamais de fichier média autre qu'image (aucune
police, vidéo, modèle 3D téléchargé). Le contenu textuel n'est jamais
extrait — seul le design l'est.

## `extract-client-content.js` — site EXISTANT d'un PROSPECT

Usage : `node extract-client-content.js <url>`

Capture le **contenu réel** du site déjà en ligne d'un prospect (texte
intégral par page, structure de navigation, services/produits proposés,
coordonnées trouvées, images nommées par leur contexte plutôt que de
façon aléatoire) pour construire une proposition en feature-parity avant
de la sublimer visuellement avec `extractor.js` sur un site
d'inspiration séparé. Ne capture jamais de variable CSS, keyframe, règle
d'animation ou bibliothèque détectée — hors périmètre de cet outil.

Sortie : `contenu_<nom-site>/CONTENU_<nom-site>.md` + `contenu_<nom-site>/images/`.

**Cadre légal — différent de `extractor.js`, à respecter strictement :**
- Le contenu et les images extraits ici appartiennent au prospect
  lui-même. Les réutiliser pour lui construire une proposition/PoC à LUI
  présenter est une pratique commerciale normale.
- Ce contenu/ces assets **ne servent jamais à un autre client** que
  celui dont ils proviennent.
- Le PoC construit à partir de cette extraction **n'est jamais publié
  publiquement** ni présenté comme déjà en ligne — c'est une maquette de
  proposition, jamais un remplacement de fait.
- **Si le prospect décline, le contenu extrait est supprimé**, jamais
  réutilisé ailleurs (portfolio, autre client, exemple public).

## Quand utiliser lequel

| Situation | Outil |
|---|---|
| Un client valide un site qu'il aime visuellement, sans rapport avec lui | `extractor.js` |
| Un prospect a déjà un site, on veut reprendre son contenu en feature-parity | `extract-client-content.js` |
| Les deux à la fois (site actuel du prospect + inspiration visuelle externe) | Lancer les deux outils séparément, sur deux URL différentes |

## Usage autonome

Depuis n'importe quel dossier, sans option :

```bash
extract-site https://ui.aceternity.com/
```

Lance uniquement `extractor.js` (jamais `extract-client-content.js`) et range
tout, nommé par le site, dans `~/dev/extractions/`. L'URL doit commencer par
`http://` ou `https://`, sinon la commande affiche l'usage et sort avec le
code 1. À la fin : chemin du dossier, nombre de pages crawlées, nombre
d'images téléchargées.

```
~/dev/extractions/<slug>_<AAAA-MM-JJ>/
├── <slug>_BLUEPRINT.md
└── <slug>_assets/
    ├── <slug>_001.<ext>
    ├── <slug>_002.<ext>
    └── ...
```

- `<slug>` vient de l'URL (`https://www.bocuse.fr/fr/` → `bocuse-fr-fr`).
- Rien n'est jamais écrasé : si le dossier existe déjà, le suivant prend le
  suffixe `-2`, `-3`, etc.
- Le blueprint se termine par une section « Images de référence » qui
  associe chaque fichier `<slug>_assets/<slug>_NNN.<ext>` à son URL d'origine.
- Installation : `~/.local/bin/extract-site` est un lien symbolique vers
  `tools/extract-site.sh`.
- `extractor.js` accepte `--out <dossier absolu> --prefix <slug>` (à fournir
  ensemble) ; sans ces options il garde sa sortie historique
  (`<nom_site>/blueprint.md` + `images/img_*`), utilisée par `init-project.sh`.

**Rappel** : les assets d'un site tiers servent de référence visuelle. Ils
ne sont jamais réutilisés dans un livrable client.
