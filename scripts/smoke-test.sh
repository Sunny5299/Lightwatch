#!/usr/bin/env bash

set -euo pipefail

VERSION="${1:?Version required}"

BASE_URL="http://127.0.0.1"

echo "Starting internal HTTP smoke testing"

echo "Testing website: $BASE_URL"

# Test index page

curl --fail --silent --show-error \
    --retry 5 \
    --retry-delay 2 \
    --max-time 15 \
    "$BASE_URL/index.html" \
    --output /dev/null

echo "Index page test passed"

# Test health endpoint

curl --fail --silent --show-error \
    --max-time 15 \
    "$BASE_URL/health.json" |
    python3 -m json.tool

echo "Health endpoint test passed"

# Test version endpoint

curl --fail --silent --show-error \
    --max-time 15 \
    "$BASE_URL/version.json" |
    python3 -m json.tool

echo "Version endpoint test passed"

# Verify deployed release

DEPLOYED_VERSION=$(curl --fail --silent \
    --show-error \
    --max-time 15 \
    "$BASE_URL/release-id.txt")

echo "Expected version: $VERSION"
echo "Deployed version: $DEPLOYED_VERSION"

if [ "$DEPLOYED_VERSION" != "$VERSION" ]; then
    echo "ERROR: Deployment version mismatch"
    exit 1
fi

echo "All HTTP smoke tests passed"

echo "SMOKE_TEST_SUCCESS"
