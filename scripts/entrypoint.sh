#!/usr/bin/env bash
# ============================================================================
# Docker Entrypoint Script for Style Synth
# ============================================================================
# This script is the default entrypoint for the container.
# It can be used in different modes:
#  - Default: run analysis with /data as input, /output as output
#  - Interactive: start a bash shell
# ============================================================================

set -euo pipefail

# ============================================================================
# Configuration
# ============================================================================
INPUT_DIR="${1:-/data}"
OUTPUT_DIR="${2:-/output}"
OUTPUT_FILE="${OUTPUT_DIR}/profile.json"

# ============================================================================
# Helper functions
# ============================================================================
show_banner() {
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║        Style Synth - Docker Container                      ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
}

show_usage() {
    cat << 'EOF'
Usage: 

  # Default: run analysis (use docker-build-run.sh instead)
  docker run --rm -v $(pwd)/articles:/data -v $(pwd)/output:/output style-synth:latest

  # Interactive shell
  docker run --rm -it -v $(pwd)/articles:/data -v $(pwd)/output:/output style-synth:latest /bin/bash

  # View this help
  docker run --rm style-synth:latest --help

Mounted volumes:
  - articles    → /data (read-only)
  - output      → /output (read-write)

Recommended: Use ./docker-build-run.sh from the host instead.
EOF
}

# ============================================================================
# Main logic
# ============================================================================
show_banner

# Handle different invocation modes
# Skip '--' if present (used with docker run)
if [[ "${1:-}" == "--" ]]; then
    shift || true
fi

if [[ $# -eq 0 ]]; then
    # No arguments: run analysis mode
    echo "📊 Running Style Profile Analysis"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    INPUT_DIR="/data"
    OUTPUT_DIR="/output"
    OUTPUT_FILE="${OUTPUT_DIR}/profile.json"
elif [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]]; then
    show_usage
    exit 0
elif [[ "$1" == "/bin/bash" ]] || [[ "$1" == "bash" ]] || [[ "$1" == "shell" ]]; then
    # Interactive shell mode
    echo "🔧 Starting interactive shell..."
    echo ""
    exec /bin/bash
else
    # Custom invocation with arguments
    INPUT_DIR="${1:-/data}"
    OUTPUT_DIR="${2:-/output}"
    OUTPUT_FILE="${OUTPUT_DIR}/profile.json"
    
    echo "📊 Running Style Profile Analysis"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
fi

# ============================================================================
# Validate inputs
# ============================================================================
if [[ ! -d "$INPUT_DIR" ]]; then
    echo "❌ Input directory not found: $INPUT_DIR"
    echo ""
    echo "Make sure to mount the articles directory:"
    echo "  docker run --rm -v ./articles:/data -v ./output:/output style-synth:latest"
    exit 1
fi

MD_COUNT=$(find "$INPUT_DIR" -maxdepth 1 -name "*.md" -type f | wc -l)
if [[ $MD_COUNT -eq 0 ]]; then
    echo "❌ No Markdown files (.md) found in: $INPUT_DIR"
    exit 1
fi

echo "  Input:   $INPUT_DIR"
echo "  Output:  $OUTPUT_FILE"
echo "  Files:   $MD_COUNT Markdown files"
echo ""

# ============================================================================
# Create output directory
# ============================================================================
mkdir -p "$OUTPUT_DIR"

# ============================================================================
# Run the analysis
# ============================================================================
echo "🚀 Starting analysis..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

/usr/local/bin/build_style_profile.sh "$INPUT_DIR" "$OUTPUT_FILE"

# ============================================================================
# Verify and summarize
# ============================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✨ Analysis complete!"
echo ""

if [[ -f "$OUTPUT_FILE" ]]; then
    FILE_SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
    echo "✅ Profile generated: $OUTPUT_FILE ($FILE_SIZE)"
    echo ""
    
    # Show summary
    echo "📊 Summary:"
    python3 -c "
import json
try:
    with open('$OUTPUT_FILE') as f:
        data = json.load(f)
        meta = data.get('metadata', {})
        readable = data.get('readability', {})
        style = data.get('stylometry', {})
        print(f\"  Language:           {meta.get('language', 'N/A')}\")
        print(f\"  Gulpease Index:     {readable.get('gulpease_target', ['N/A'])[0]}\")
        print(f\"  Lexical Density:    {style.get('lexical_density', 'N/A')}\")
        print(f\"  Type-Token Ratio:   {style.get('type_token_ratio', 'N/A')}\")
        print(f\"  Passive Voice:      {style.get('passive_voice_ratio', 'N/A')}\")
except Exception as e:
    print(f'  (Parsing info: {e})')
" 2>/dev/null || true
    echo ""
else
    echo "❌ Output file not found: $OUTPUT_FILE"
    exit 1
fi

echo "✅ Done!"
