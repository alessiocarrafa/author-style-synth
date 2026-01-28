# ------------------------------
# Dockerfile for style‑profile toolchain
# ------------------------------
# Builds a lightweight container with all prerequisites
# to run build_style_profile.sh on a folder of Markdown files.
#
# Usage example:
#   docker build -t style-profiler:latest .
#   docker run --rm -v $(pwd)/articles:/data style-profiler:latest \
#       /usr/local/bin/build_style_profile.sh /data /data/profile.json
# ------------------------------

FROM python:3.13.5-slim-bookworm AS base

# ------------------------------
# 1. OS‑level dependencies
# ------------------------------
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    pandoc \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# ------------------------------
# 2. Python environment
# ------------------------------
ENV VENV_PATH=/opt/venv
RUN python -m venv ${VENV_PATH}
ENV PATH="${VENV_PATH}/bin:${PATH}"

# Upgrade pip & install libraries
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir \
    spacy \
    textstat \
    lexicalrichness \
    faststylometry

# Download the Italian spaCy model (≈ 12 MB)
RUN python -m spacy download it_core_news_sm

# ------------------------------
# 3. Container setup
# ------------------------------
WORKDIR /workspace

# Copy scripts into the image
COPY scripts/build_style_profile.sh /usr/local/bin/
COPY scripts/entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/build_style_profile.sh /usr/local/bin/entrypoint.sh

# Set entrypoint
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
