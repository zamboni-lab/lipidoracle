#!/usr/bin/env bash
# Repeat the deposited 08_ms3_benchmarks runs with the published engine image; writes runs/<name>/.
# Set LO_BIN to a local lipidoracle binary to run without Docker.
set -euo pipefail
cd "$(dirname "$0")"
IMAGE="${IMAGE:-zambonilab/lipidoracle:1.2.5}"
lo() { if [ -n "${LO_BIN:-}" ]; then "$LO_BIN" "$@"; else
  docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work "$IMAGE" "$@"; fi; }
lo -i input/almeida/almeida_neg_ftms2_only.mgf -o runs/almeida_neg_ftms2_only --polarity neg -p input/almeida/neg_ftms2_only.yaml
lo -i input/almeida/almeida_neg_msall_itms3.mgf -o runs/almeida_neg_msall_itms3 --polarity neg -p input/almeida/neg_msall_itms3.yaml
lo -i input/almeida/almeida_pos_ftms2_only.mgf -o runs/almeida_pos_ftms2_only --polarity pos -p input/almeida/pos_ftms2_only.yaml
lo -i input/almeida/almeida_pos_msall_itms3.mgf -o runs/almeida_pos_msall_itms3 --polarity pos -p input/almeida/pos_msall_itms3.yaml
lo -i input/almeida/almeida_stage3_cid_ead_ms3.mgf -o runs/almeida_s3_cid_ead_ms3 --polarity pos -p input/almeida/s3_cid_ead_ms3.yaml
lo -i input/almeida/almeida_stage3_cid_ozid_ms3.mgf -o runs/almeida_s3_cid_ozid_ms3 --polarity pos -p input/almeida/s3_cid_ozid_ms3.yaml
lo -i input/almeida/almeida_stage3_cid_uvpd_ms3.mgf -o runs/almeida_s3_cid_uvpd_ms3 --polarity pos -p input/almeida/s3_cid_uvpd_ms3.yaml
lo -i input/almeida/almeida_stage3_ozid_ms2_only.mgf -o runs/almeida_s3_ozid_ms2_only --polarity pos -p input/almeida/s3_ozid_ms2_only.yaml
lo -i input/cabruja/cabruja_mixtures_ms2_only.mgf -o runs/cabruja_mix_ms2_only --polarity pos -p input/cabruja/mix_ms2_only.yaml
lo -i input/cabruja/cabruja_mixtures_trip_ms3.mgf -o runs/cabruja_mix_trip_ms3 --polarity pos -p input/cabruja/mix_trip_ms3.yaml
lo -i input/cabruja/cabruja_tier2a_ms2_single_nl.mgf -o runs/cabruja_tier2a_ms2_single_nl_collapse --polarity pos -p input/cabruja/tier2a_ms2_single_nl_collapse.yaml
lo -i input/cabruja/cabruja_tier2a_ms2_single_nl.mgf -o runs/cabruja_tier2a_ms2_single_nl_raw --polarity pos -p input/cabruja/tier2a_ms2_single_nl_raw.yaml
lo -i input/cabruja/cabruja_tier3_trip_ms3.mgf -o runs/cabruja_tier3_trip_ms3_collapse --polarity pos -p input/cabruja/tier3_trip_ms3_collapse.yaml
