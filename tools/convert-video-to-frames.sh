#!/usr/bin/env bash
set -euo pipefail

INPUT_VIDEO="${1:-}"
OUTPUT_DIR="${2:-}"

if [ -z "$INPUT_VIDEO" ] || [ -z "$OUTPUT_DIR" ]; then
  echo "Usage: ./convert-video-to-frames.sh <input_video.mp4> <output_dir>"
  exit 1
fi

mkdir -p "$OUTPUT_DIR"
echo "Conversion de $INPUT_VIDEO en sequence JPEG a 15 FPS..."
ffmpeg -i "$INPUT_VIDEO" -vf "fps=15,scale=1920:-1" -q:v 3 "$OUTPUT_DIR/frame_%03d.jpg"
echo "Termine dans $OUTPUT_DIR."
