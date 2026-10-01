# 50. Audits techniques et intégrité de l'esthétique validée

1. Un audit technique (sécurité, performance, accessibilité, lint) se concentre sur l'infrastructure et la qualité de code.
2. Il ne modifie JAMAIS la palette de couleurs, les polices typographiques ni les composants esthétiques validés par le propriétaire.
3. Les choix de direction artistique (moments signature, texture grain, animations, agencements) sont intouchables par un audit.
4. Tout correctif technique doit impérativement s'adapter à la direction artistique en place, sans jamais l'affadir ni la simplifier.
5. Si un composant présente un problème de performance, l'auditeur optimise l'implémentation (GPU, Lerp, unmount) sans altérer le rendu.
6. En cas de conflit technique avéré, l'auditeur consigne l'écart dans `PROJECT_STATUS.md` et attend l'arbitrage du propriétaire.
7. Aucune suppression de composant d'exception ni de jeton de design n'est permise lors d'un audit sans validation humaine.
