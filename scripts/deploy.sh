#!/usr/bin/env bash

set -euo pipefail

STORAGE_ACCOUNT="${1:?Storage account required}"
CONTAINER="${2:?Container required}"
VERSION="${3:?Version required}"
MANAGED_IDENTITY_CLIENT_ID="${4:?Managed identity client ID required}"

APP_DIR="/var/www/lightwatch"
RELEASE_DIR="$APP_DIR/releases/$VERSION"

if [[ ! "$VERSION" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "Invalid release version"
    exit 1
fi

TEMP_DIR=$(mktemp -d)

trap 'rm -rf "$TEMP_DIR"' EXIT

mkdir -p "$APP_DIR/releases"
mkdir -p "$APP_DIR/history"

if [ -e "$RELEASE_DIR" ]; then
    echo "Release already exists"
    exit 1
fi

echo "Authenticating using VM Managed Identity"

az login --identity \
    --client-id "$MANAGED_IDENTITY_CLIENT_ID" \
    --allow-no-subscriptions \
    --output none

echo "Downloading release from Azure Blob Storage"

az storage blob download \
    --account-name "$STORAGE_ACCOUNT" \
    --container-name "$CONTAINER" \
    --name "lightwatch-${VERSION}.zip" \
    --file "$TEMP_DIR/release.zip" \
    --auth-mode login \
    --output none

echo "Extracting release"

mkdir -p "$RELEASE_DIR"

unzip -q "$TEMP_DIR/release.zip" \
    -d "$RELEASE_DIR"

test -f "$RELEASE_DIR/index.html"
test -f "$RELEASE_DIR/health.json"
test -f "$RELEASE_DIR/version.json"

chmod -R a+rX "$RELEASE_DIR"

echo "Preserving previous release"

PREVIOUS=""

if [ -L "$APP_DIR/current" ]; then
    PREVIOUS=$(readlink -f "$APP_DIR/current")
fi

printf '%s\n' "$PREVIOUS" \
    > "$APP_DIR/history/$VERSION.previous"

echo "Validating Nginx"

nginx -t

echo "Activating new release"

ln -sfn "$RELEASE_DIR" "$APP_DIR/current.next"

mv -Tf "$APP_DIR/current.next" "$APP_DIR/current"

echo "Verifying local website"

curl --fail --silent --show-error \
    --max-time 20 \
    http://localhost/index.html \
    --output /dev/null

DEPLOYED_VERSION=$(curl --fail --silent \
    --show-error --max-time 20 \
    http://localhost/release-id.txt)

test "$DEPLOYED_VERSION" = "$VERSION"

echo "DEPLOYMENT_SUCCESS"
