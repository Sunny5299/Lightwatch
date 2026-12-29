#!/usr/bin/env bash

set -euo pipefail

VERSION="${1:?Failed release version required}"

APP_DIR="/var/www/lightwatch"

if [[ ! "$VERSION" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "Invalid version"
    exit 1
fi

CURRENT=$(readlink -f "$APP_DIR/current" || true)

FAILED_RELEASE="$APP_DIR/releases/$VERSION"

if [ "$CURRENT" != "$FAILED_RELEASE" ]; then
    echo "Failed release is not active"
    echo "ROLLBACK_SUCCESS"
    exit 0
fi

HISTORY="$APP_DIR/history/$VERSION.previous"

if [ ! -f "$HISTORY" ]; then
    echo "Previous release information missing"
    exit 1
fi

PREVIOUS=$(cat "$HISTORY")

if [ -z "$PREVIOUS" ]; then
    echo "No previous release available"
    exit 1
fi

if [ ! -d "$PREVIOUS" ]; then
    echo "Previous release directory missing"
    exit 1
fi

echo "Restoring previous release"

ln -sfn "$PREVIOUS" "$APP_DIR/current.next"

mv -Tf "$APP_DIR/current.next" "$APP_DIR/current"

curl --fail --silent --show-error \
    --max-time 20 \
    http://localhost/index.html \
    --output /dev/null

echo "ROLLBACK_SUCCESS"
