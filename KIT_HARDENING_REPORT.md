# KIT_HARDENING_REPORT.md

Rapport de mise à jour du starter kit `~/dev/saas-starter-kit` (gabarit
réutilisable, PAS un projet applicatif). Chaque section reprend une étape de
la démarche REASONING du prompt de mise à jour, avec la commande exacte
exécutée comme preuve.

## 1. Localiser ou créer le dossier cible - OK

Le dossier existait déjà (`~/dev/saas-starter-kit`, créé le 23 août), avec
uniquement `.agents/rules/` (6 fichiers), `rules-extensions/` (vide) et un
`README.md` - aucun signe de vraie application (pas de `package.json`, pas
de `node_modules`, pas de config DB). Le garde-fou de sécurité de CONTEXT a
été appliqué avant de continuer : ce n'est pas le mauvais dossier.

Preuve :
```
ls -la ~/dev/saas-starter-kit
# → .agents/, README.md, rules-extensions/ uniquement
```

## 2. État Git du dossier kit - OK

Aucun `.git` présent avant intervention. Initialisé :
```
cd ~/dev/saas-starter-kit && git init
```
Aucune modification non commitée préexistante à signaler (dossier neuf côté
Git).

## 3. Scan de secrets défensif - OK

`gitleaks` était déjà installé (`/usr/bin/gitleaks`, `gitleaks version`
n'affiche pas de numéro exploitable - binaire visiblement construit sans
`ldflags` de version - mais la commande `detect` fonctionne normalement).

```
gitleaks detect --no-git -v -s .
# → "no leaks found"
```
Aucun secret trouvé, avant comme après écriture des 7 fichiers de règles.

## 4. Écriture des 7 fichiers de règles + README - OK avec une exception signalée

Les 6 fichiers suivants ont été remplacés directement par le contenu fourni
(anciennes versions confirmées être de simples versions antérieures du même
contenu, sans personnalisation, via comparaison des sections/têtes de
chapitre) :
- `.agents/rules/00-code-quality-core.md` (ancienne version : 11 sections ;
  nouvelle : 14 sections, ajout observabilité détaillée + discipline de
  session longue)
- `.agents/rules/05-ai-agent-safety.md`
- `.agents/rules/10-security-checklist.md`
- `.agents/rules/15-privacy-legal-checklist.md`
- `.agents/rules/20-launch-checklist.md`
- `README.md`

**Exception signalée et traitée avec confirmation utilisateur** :
`.agents/rules/25-port-allocation.md` (nom différent du `25-project-
conventions.md` attendu) contenait une personnalisation volontaire claire -
une procédure concrète de vérification de ports (`ss -tuln` + `docker ps
-a`) et un retour d'expérience réel ("vécu concrètement sur SoutraFood, deux
fois dans la même mission"), absents de la version générique fournie dans le
prompt. Conformément à la condition d'arrêt prévue pour ce cas, la question
a été posée avant d'agir. Décision de l'utilisateur : **fusionner**. Le
nouveau `.agents/rules/25-project-conventions.md` contient donc : la
procédure `ss -tuln`/`docker ps -a` et le retour d'expérience SoutraFood
(repris intégralement de l'ancien fichier) + la nouvelle règle anti-emoji
dans l'UI (ajoutée depuis le prompt). L'ancien `25-port-allocation.md` a été
supprimé après fusion.

Fichier nouveau créé (n'existait pas avant) :
- `.agents/rules/30-web-design-workflow.md`

Aucun `master_rules.md` / `master_rules_2.md` (alias "HSP-2026") trouvé dans
le dossier :
```
find . -iname "*master_rules*"
# → aucun résultat
```

## 5. Dossier `rules-extensions/` - OK

Dossier vide confirmé (`find rules-extensions -type f` → aucun résultat
avant intervention). `rules-extensions/README.md` ajouté, expliquant que ce
dossier reçoit un `RULES.<stack>.md` par projet consommateur du kit, et
reste vide dans le gabarit lui-même.

## 6. Pre-commit hook sur le dépôt kit - OK, testé réellement

`pre-commit` était déjà installé (`/home/sycy0911/anaconda3/bin/pre-commit`,
version 4.6.2) - pas de réinstallation nécessaire.

`.pre-commit-config.yaml` créé avec le hook officiel `gitleaks/gitleaks`
(rev `v8.21.2`). Installé :
```
pre-commit install
# → pre-commit installed at .git/hooks/pre-commit
```

**Test réel effectué** (pas une simple lecture de config) :
1. Premier essai avec un faux secret mal formé
   (`AWS_SECRET_ACCESS_KEY = "AKIAIOSFODNN7EXAMPLE..."`) → le hook a <!-- gitleaks:allow -->
   **laissé passer** le commit (exit code 0) car le format ne correspondait
   à aucune règle par défaut de gitleaks (ce n'était ni un vrai format de
   clé d'accès, ni un vrai format de clé secrète AWS).
2. Commit de test annulé proprement (`git update-ref -d refs/heads/master`,
   le dépôt n'avait encore aucun commit réel).
3. Deuxième essai avec un format fiablement détecté par les règles par
   défaut de gitleaks (token GitHub `ghp_...`) :
   ```
   git commit -m "test: fake secret..."
   # → Detect hardcoded secrets.................................Failed
   # → RuleID: github-pat + generic-api-key, exit code: 1
   ```
   Le hook a correctement **bloqué** le commit.
4. Fichier de test supprimé, `git status` propre avant de continuer.

Le hook est donc confirmé actif et fonctionnel, avec la réserve suivante à
noter : un secret mal formé ou d'un type non couvert par les règles par
défaut de gitleaks (ex. un secret interne à l'entreprise, sans préfixe
reconnaissable) ne serait pas détecté - la vigilance humaine reste le
premier filet, gitleaks le second.

## 7. Premier commit propre du kit - OK

```
git add .agents README.md rules-extensions .pre-commit-config.yaml
gitleaks detect --no-git -v -s .   # → no leaks found (dernière vérification avant commit)
git commit -m "Starter kit v2 : 7 fichiers de regles + tooling ..."
```
Commit `4b920da`, 10 fichiers, 961 insertions. `git status` confirme l'arbre
de travail propre après commit.

## 8. Registre de ports partagé - OK, non modifié (déjà initialisé)

`~/dev/PORTS.md` existait déjà, avec des entrées réelles pour plusieurs
projets (chapevent, avanza, smartstream_core, SoutraFood). Conformément à la
consigne ("si le fichier existe déjà... ne le modifie pas"), **aucune
modification apportée**. Vérification de cohérence avec le format décrit
dans `25-project-conventions.md` (tableau `Port | Projet | Service | Type`) :
cohérent, le fichier existant suit exactement ce format.

## 9. Plugins globaux - OK, déjà installés (aucune action nécessaire)

Les deux plugins étaient déjà présents sur les deux registres avant cette
session :

```
claude plugin list
# → ponytail@ponytail       Version: 4.9.0  Scope: user  Status: ✔ enabled
# → superpowers@superpowers-dev  Version: 6.3.0  Scope: user  Status: ✔ enabled

agy plugin list
# → superpowers (source: gemini-cli, importedAt 2026-08-22T23:42:10Z)
# → ponytail    (source: antigravity, importedAt 2026-08-22T23:42:31Z)
```

Le binaire `claude` n'est pas sur le `$PATH` (confirmé via `which claude` →
introuvable) ; il a été localisé et utilisé via
`~/.antigravity-ide/extensions/anthropic.claude-code-2.1.268-linux-x64/resources/native-binary/claude`,
comme anticipé dans le prompt.

## 10. Skill prompt-master - OK

`~/.claude/skills/prompt-master` n'existait pas. Cloné :
```
git clone https://github.com/nidhinjs/prompt-master ~/.claude/skills/prompt-master
```
`SKILL.md` bien présent à la racine du dépôt cloné (32 138 octets), avec
`README.md`, `LICENSE` et un dossier `references/`. Aucun dossier `hooks/`
détecté dans le dépôt cloné (vérification anti-injection de
`05-ai-agent-safety.md` §4) - surface d'attaque minimale. Installation
déclarée valide.

## 11. Rapport final - ce document

`KIT_HARDENING_REPORT.md` écrit à la racine de `~/dev/saas-starter-kit`.

---

## À faire manuellement

- Relire le contenu fusionné de `.agents/rules/25-project-conventions.md`
  pour confirmer que la fusion (procédure ports + anti-emoji) convient
  telle quelle, ou l'ajuster.
- Le hook pre-commit ne détecte que les formats de secrets connus de
  gitleaks (clés AWS/GitHub/Stripe/etc. bien formées) - un secret interne
  sans forme reconnaissable ne serait pas bloqué automatiquement.
- Committer aussi `KIT_HARDENING_REPORT.md` lui-même dans le dépôt kit si
  tu veux le garder comme trace historique (actuellement non commité,
  volontairement laissé de côté pour que tu puisses le lire avant tout
  commit supplémentaire).
- Décider si `.agents/rules/30-web-design-workflow.md`, entièrement
  nouveau, doit être adapté ou raccourci selon les projets réellement visés.

## Rappel

Ce dépôt est le **gabarit**. Il ne tourne pas, ne se déploie pas, et ne
contient aucun projet réel. La prochaine étape pour un usage concret est de
copier son `.agents/rules/` (et l'extension de stack pertinente dans
`rules-extensions/`) dans un nouveau projet ou un projet existant, en
suivant la séquence décrite dans le `README.md` de ce kit (sections
"Séquence de démarrage d'un nouveau projet" / "Séquence pour un projet déjà
entamé").
