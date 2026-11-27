#!/usr/bin/env bash
# Repeat the deposited 03_ead_liver runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.6}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
lo -i input/liver_15m_8600.mgf -o runs/benchmark7 --polarity pos -p input/lipidoracle.yaml
