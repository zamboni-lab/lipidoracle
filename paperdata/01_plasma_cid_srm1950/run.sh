#!/usr/bin/env bash
# Repeat the deposited 01_plasma_cid_srm1950 runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.5}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
lo -i input/masster_pos_consensus.mgf -o runs/consensus_pos_ms2only --polarity pos -p configs/consensus_pos_ms2only.yaml
