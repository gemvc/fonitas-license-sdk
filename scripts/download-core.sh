#!/usr/bin/env bash
# Downloads the prebuilt libfonitas_core native library for the current (or requested) OS
# from the public GitHub Releases of gemvc/fonitas-license-sdk and verifies its SHA-256 checksum.
#
# Usage:
#   ./scripts/download-core.sh [VERSION] [OUTPUT_DIR] [TARGET_OS]
# Examples:
#   ./scripts/download-core.sh                    # latest release for current OS into ./
#   ./scripts/download-core.sh v2.2.0 ./native    # specific release into ./native
#   ./scripts/download-core.sh latest ./dist windows

set -euo pipefail

VERSION="${1:-latest}"
OUT_DIR="${2:-.}"
TARGET_OS="${3:-$(uname -s | tr '[:upper:]' '[:lower:]')}"

REPO="gemvc/fonitas-license-sdk"
if [ "$VERSION" = "latest" ]; then
  BASE_URL="https://github.com/${REPO}/releases/latest/download"
else
  BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
fi

case "$TARGET_OS" in
  linux*)
    ASSET="libfonitas_core-linux-x86_64.so"
    DEST_NAME="libfonitas_core.so"
    ;;
  darwin*|macos*)
    ASSET="libfonitas_core-macos-universal.dylib"
    DEST_NAME="libfonitas_core.dylib"
    ;;
  mingw*|msys*|cygwin*|windows*)
    ASSET="fonitas_core-windows-x86_64.dll"
    DEST_NAME="fonitas_core.dll"
    ;;
  *)
    echo "Unsupported target OS: ${TARGET_OS} (use linux, macos, or windows)" >&2
    exit 1
    ;;
esac

mkdir -p "$OUT_DIR"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading ${ASSET} from ${BASE_URL}..."
curl -fsSL "${BASE_URL}/${ASSET}" -o "${TMP_DIR}/${ASSET}"
curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"

if command -v sha256sum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && grep " ${ASSET}\$" SHA256SUMS.txt | sha256sum -c -)
elif command -v shasum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && grep " ${ASSET}\$" SHA256SUMS.txt | shasum -a 256 -c -)
else
  echo "Warning: sha256sum/shasum not found; skipping checksum verification." >&2
fi

cp "${TMP_DIR}/${ASSET}" "${OUT_DIR}/${DEST_NAME}"
echo "Installed ${OUT_DIR}/${DEST_NAME}"
