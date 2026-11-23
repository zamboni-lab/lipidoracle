#!/usr/bin/env bash
# Repeat the deposited 10_nist20_cid runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.5}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
for p in pos neg; do [ -f "input/nist20_cid_$p.mgf" ] || { echo "input/nist20_cid_$p.mgf missing: export it from your licensed NIST20 copy (see README.md)"; exit 1; }; done
lo -i input/nist20_cid_pos.mgf -o runs/pos --polarity pos -p configs/lipidoracle.yaml
lo -i input/nist20_cid_neg.mgf -o runs/neg --polarity neg -p configs/lipidoracle.yaml
