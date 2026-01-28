#!/usr/bin/env bash
# ============================================================================
# docker-build-run.sh - Build Docker image and run analysis
# ============================================================================
set -euo pipefail

ARTICLES_DIR="${1:-articles}"
OUTPUT_DIR="${2:-output}"
IMAGE_NAME="style-synth:latest"

# Resolve to absolute paths
ARTICLES_DIR="$(cd "$ARTICLES_DIR" 2>/dev/null && pwd)" || { echo "❌ Articles directory not found: $ARTICLES_DIR"; exit 1; }
OUTPUT_DIR="$(mkdir -p "${OUTPUT_DIR%/*}" && cd "${OUTPUT_DIR%/*}" && pwd)/${OUTPUT_DIR##*/}"
mkdir -p "$OUTPUT_DIR"

echo "🔨 Building Docker image: $IMAGE_NAME"
docker build -t "$IMAGE_NAME" .

echo ""
echo "🚀 Running analysis in container..."
docker run --rm \
  -v "$ARTICLES_DIR:/data" \
  -v "$OUTPUT_DIR:/output" \
  "$IMAGE_NAME"

echo ""
echo "✅ Done! Results in: $OUTPUT_DIR/profile.json"
