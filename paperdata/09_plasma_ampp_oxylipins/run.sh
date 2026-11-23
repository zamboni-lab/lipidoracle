#!/usr/bin/env bash
# Repeat the deposited 09_plasma_ampp_oxylipins runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.5}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
lo -i input/nist1950_ampp_masster.mgf -o runs/masster_qc --polarity pos -p configs/masster_qc.yaml
lo -i input/nist1950_ampp_vw104.mgf -o runs/vw104_qc --polarity pos -p configs/vw104_qc.yaml
