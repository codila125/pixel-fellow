#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIR="$ROOT_DIR/lambda/pixelate-image"
BUILD_DIR="$ROOT_DIR/.build/pixelate-image"
REQUIREMENTS_FILE="$SOURCE_DIR/requirements.txt"
ARCHITECTURE="${1:-x86_64}"

case "$ARCHITECTURE" in
  x86_64)
    PLATFORM_TAG="manylinux2014_x86_64"
    ;;
  arm64)
    PLATFORM_TAG="manylinux2014_aarch64"
    ;;
  *)
    echo "Unsupported architecture: $ARCHITECTURE" >&2
    echo "Supported values: x86_64, arm64" >&2
    exit 1
    ;;
esac

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

cp "$SOURCE_DIR/app.py" "$BUILD_DIR/app.py"

python3 -m pip install \
  --upgrade \
  --platform "$PLATFORM_TAG" \
  --implementation cp \
  --python-version 3.12 \
  --only-binary=:all: \
  --target "$BUILD_DIR" \
  -r "$REQUIREMENTS_FILE"

find "$BUILD_DIR" -type d -name "__pycache__" -prune -exec rm -rf {} +
find "$BUILD_DIR" -type f -name "*.pyc" -delete

echo "Built Lambda package in $BUILD_DIR for $ARCHITECTURE"

