#!/usr/bin/env bash
# Repeat the deposited 02_ead_standards runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.5}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
lo -i input/light_all.mgf -o runs/ead1_targets --polarity pos -p input/lipidoracle.yaml
lo -i input/7600_all.mgf -o runs/7600_ead1/ead1_targets --polarity pos -p input/lipidoracle.yaml
lo -i input/cis_trans_all40.mgf -o runs/cis_trans_ead3 --polarity pos -p configs/cis_trans_ead3.yaml
lo -i input/hete/HETE_all_sum_spectra.mgf -o runs/hete_ead3 --polarity pos -p configs/hete_ead3.yaml
lo -i input/hete/HEPE_all_sum_spectra_corrected.mgf -o runs/hepe_ead3 --polarity pos -p configs/hepe_ead3.yaml
lo -i input/hete/OXO_all_sum_spectra.mgf -o runs/oxo_ead3 --polarity pos -p configs/oxo_ead3.yaml
