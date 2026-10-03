#!/usr/bin/env bash
# n8n-systemd-worker.sh
# Prototype d'exécuteur systemd pour N8N.
# Contourne le problème d'authentification de `agy` sous SSH en déportant l'exécution
# dans un processus géré par la session utilisateur locale (via systemd).
#
# N8N (depuis son nœud SSH) pose simplement un fichier .job contenant la commande
# dans le dossier de queue. Ce worker le détecte, l'exécute et stocke les logs.

QUEUE_DIR="$HOME/.local/state/n8n-queue"
mkdir -p "$QUEUE_DIR"

echo "Démarrage du worker n8n-systemd-worker. Surveillance du dossier : $QUEUE_DIR"

while true; do
  # On boucle sur les fichiers .job (2>/dev/null pour éviter l'erreur si vide)
  for job in "$QUEUE_DIR"/*.job; do
    if [ -f "$job" ]; then
      echo "[$(date -Iseconds)] Tâche trouvée : $(basename "$job")"
      
      logfile="${job%.job}.log"
      
      # Lecture sécurisée et exécution de la commande
      echo "=== DÉBUT DE L'EXÉCUTION ===" > "$logfile"
      cmd=$(cat "$job")
      echo "$cmd" >> "$logfile"
      
      # Évaluation de la commande avec bash
      bash -c "$cmd" >> "$logfile" 2>&1
      rc=$?
      
      echo "=== FIN DE L'EXÉCUTION (Code: $rc) ===" >> "$logfile"
      
      # Suppression du job une fois traité
      rm -f "$job"
      echo "[$(date -Iseconds)] Tâche terminée (Code: $rc)."
    fi
  done
  
  sleep 5
done
