#!/usr/bin/env bash
# tools/video-ingest.sh
# Intégration semi-automatique des vidéos générées par Flow/Veo.

SLUG="$1"
if [ -z "$SLUG" ]; then
  echo "Erreur : slug du projet manquant."
  echo "Usage: ./video-ingest.sh <slug>"
  exit 1
fi

PROJECT_DIR="$HOME/dev/$SLUG"
INBOX="$PROJECT_DIR/assets-video/inbox"
OUT_VIDEO="$PROJECT_DIR/public/videos"
OUT_IMAGE="$PROJECT_DIR/public/images"
PROVENANCE="$OUT_IMAGE/PROVENANCE.md"

mkdir -p "$OUT_VIDEO" "$OUT_IMAGE"

if [ ! -d "$INBOX" ]; then
  echo "Dossier $INBOX introuvable."
  exit 0
fi

MAX_DURATION=12
MAX_SIZE=$((4 * 1024 * 1024)) # 4 Mo en octets

for file in "$INBOX"/*.mp4; do
  [ -f "$file" ] || continue
  
  basename=$(basename "$file" .mp4)
  echo "=== Traitement de $basename ==="
  
  # Validation du conteneur
  format=$(ffprobe -v error -show_entries format=format_name -of default=noprint_wrappers=1:nokey=1 "$file")
  if [[ ! "$format" == *"mp4"* && ! "$format" == *"mov,mp4,m4a,3gp,3g2,mj2"* ]]; then
    echo "❌ Rejeté : faux fichier MP4 ($format)."
    continue
  fi
  
  # Validation de la durée
  duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$file")
  duration_int=${duration%.*}
  if [ "$duration_int" -gt "$MAX_DURATION" ]; then
    echo "❌ Rejeté : durée (${duration_int}s) supérieure à ${MAX_DURATION}s."
    continue
  fi
  
  mp4_out="$OUT_VIDEO/${basename}.mp4"
  webm_out="$OUT_VIDEO/${basename}.webm"
  poster_out="$OUT_IMAGE/${basename}_poster.jpg"
  
  # Encodage MP4 H.264 (sans audio)
  echo "Encodage H.264 (CRF 28)..."
  ffmpeg -hide_banner -loglevel error -y -i "$file" -an -vcodec libx264 -crf 28 -preset fast -maxrate 3.5M -bufsize 7M "$mp4_out" </dev/null
  
  size=$(stat -c%s "$mp4_out")
  if [ "$size" -gt "$MAX_SIZE" ]; then
    echo "⚠️ Taille excessive ($size octets). Essai avec bitrate strict (2M)..."
    ffmpeg -hide_banner -loglevel error -y -i "$file" -an -vcodec libx264 -b:v 2M -maxrate 2M -bufsize 4M "$mp4_out" </dev/null
    size=$(stat -c%s "$mp4_out")
    if [ "$size" -gt "$MAX_SIZE" ]; then
       echo "❌ Échec : impossible de respecter le budget de 4 Mo ($size octets)."
       rm -f "$mp4_out"
       continue
    fi
  fi
  
  # Encodage WebM (sans audio)
  echo "Encodage WebM VP9..."
  ffmpeg -hide_banner -loglevel error -y -i "$file" -an -vcodec libvpx-vp9 -crf 35 -b:v 0 -deadline realtime "$webm_out" </dev/null
  
  # Extraction Poster
  echo "Extraction Poster JPEG..."
  ffmpeg -hide_banner -loglevel error -y -i "$file" -vframes 1 -q:v 2 "$poster_out" </dev/null
  
  # Traçabilité
  echo "- \`${basename}_poster.jpg\` : générée avec Flow/Veo, illustrative" >> "$PROVENANCE"
  
  echo "✅ Succès : MP4 ($((${size} / 1024)) KB), WebM et Poster générés."
done
