#!/bin/bash
# Compiles the engine and runs its checks against a temporary folder.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
swiftc -swift-version 5 -o "$out/engine-tests" \
  mhsMacBoost/Core/*.swift mhsMacBoost/Engine/*.swift Tests/EngineTests/main.swift
"$out/engine-tests"
