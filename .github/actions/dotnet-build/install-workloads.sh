#!/usr/bin/env bash
# Installs the space-separated .NET workloads in WORKLOADS (from the repo root, so global.json picks the SDK).
set -euo pipefail

read -r -a names <<< "${WORKLOADS:?}"
dotnet workload install "${names[@]}"
