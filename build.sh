#!/usr/bin/env bash
set -euo pipefail

ADDON_NAME="TbcRaidCoach"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT_DIR/$ADDON_NAME"
WOW_ADDONS_DIR="${WOW_ADDONS_DIR:-/Applications/World of Warcraft/_anniversary_/Interface/AddOns}"
DEST_DIR="$WOW_ADDONS_DIR/$ADDON_NAME"

log() {
    printf '[build] %s\n' "$*"
}

fail() {
    printf '[build] ERROR: %s\n' "$*" >&2
    exit 1
}

if [[ ! -d "$SRC_DIR" ]]; then
    fail "source addon folder not found: $SRC_DIR"
fi

if [[ ! -f "$SRC_DIR/$ADDON_NAME.toc" ]]; then
    fail "TOC file not found: $SRC_DIR/$ADDON_NAME.toc"
fi

mkdir -p "$WOW_ADDONS_DIR"

SRC_REAL="$(cd "$SRC_DIR" && pwd -P)"
DEST_REAL=""
if [[ -e "$DEST_DIR" ]]; then
    DEST_REAL="$(cd "$DEST_DIR" 2>/dev/null && pwd -P || true)"
fi

if [[ "$DEST_REAL" == "$SRC_REAL" ]]; then
    log "$ADDON_NAME is already linked into the WoW AddOns folder."
    log "$DEST_DIR -> $SRC_REAL"
    log "No copy needed. Run /reload in WoW after local edits."
    exit 0
fi

if [[ -L "$DEST_DIR" ]]; then
    log "Replacing existing symlink at $DEST_DIR"
    rm "$DEST_DIR"
fi

if command -v rsync >/dev/null 2>&1; then
    mkdir -p "$DEST_DIR"
    rsync -a --delete \
        --exclude='.DS_Store' \
        --exclude='*.swp' \
        --exclude='*.tmp' \
        "$SRC_DIR/" "$DEST_DIR/"
else
    TMP_DIR="${DEST_DIR}.tmp.$$"
    rm -rf "$TMP_DIR"
    mkdir -p "$TMP_DIR"
    (cd "$SRC_DIR" && tar --exclude='.DS_Store' --exclude='*.swp' --exclude='*.tmp' -cf - .) | (cd "$TMP_DIR" && tar -xf -)
    rm -rf "$DEST_DIR"
    mv "$TMP_DIR" "$DEST_DIR"
fi

log "Installed $ADDON_NAME to:"
log "$DEST_DIR"
log "Restart WoW or run /reload, then enable TBC Raid Coach if needed."
