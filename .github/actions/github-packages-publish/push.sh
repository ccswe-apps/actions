#!/usr/bin/env bash
# Pushes nupkg/*.nupkg (and each matching .snupkg) to the GitHub Packages feed at SOURCE.
set -euo pipefail

dotnet nuget add source --name github --username "$FEED_USERNAME" --password "$FEED_PASSWORD" \
  --store-password-in-clear-text "$SOURCE"
dotnet nuget push "nupkg/*.nupkg" --source "$SOURCE" --api-key "$FEED_PASSWORD" --skip-duplicate
