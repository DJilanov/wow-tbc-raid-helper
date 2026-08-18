#!/usr/bin/env bash
set -euo pipefail

ADDON_NAME="TbcRaidCoach"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/$ADDON_NAME"
DIST_DIR="${DIST_DIR:-$ROOT_DIR/dist}"

log() {
    printf '[release] %s\n' "$*"
}

fail() {
    printf '[release] ERROR: %s\n' "$*" >&2
    exit 1
}

if [[ ! -f "$SRC_DIR/$ADDON_NAME.toc" ]]; then
    fail "TOC file not found: $SRC_DIR/$ADDON_NAME.toc"
fi

VERSION="$(awk -F': ' '/^## Version:/ {print $2; exit}' "$SRC_DIR/$ADDON_NAME.toc")"
if [[ -z "$VERSION" ]]; then
    fail "could not read addon version from TOC"
fi

mkdir -p "$DIST_DIR"
ZIP_PATH="$DIST_DIR/$ADDON_NAME-$VERSION.zip"
if [[ -e "$ZIP_PATH" ]]; then
    ZIP_PATH="$DIST_DIR/$ADDON_NAME-$VERSION-$(date +%Y%m%d%H%M%S).zip"
fi

if command -v zip >/dev/null 2>&1; then
    (
        cd "$ROOT_DIR"
        zip -qr "$ZIP_PATH" "$ADDON_NAME" \
            -x "$ADDON_NAME/.DS_Store" \
            -x "$ADDON_NAME/**/*.DS_Store" \
            -x "$ADDON_NAME/**/*.swp" \
            -x "$ADDON_NAME/**/*.tmp"
    )
elif command -v ditto >/dev/null 2>&1; then
    (
        cd "$ROOT_DIR"
        ditto -c -k --norsrc --keepParent "$ADDON_NAME" "$ZIP_PATH"
    )
else
    fail "neither zip nor ditto is available"
fi

log "Created release archive:"
log "$ZIP_PATH"
