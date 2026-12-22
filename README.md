<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/zamboni-lab/lipidoracle/main/docs/assets/lipidoracle-lockup-dark-transparent.svg">
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/zamboni-lab/lipidoracle/main/docs/assets/lipidoracle-lockup-light-transparent.svg">
    <img alt="LipidOracle" src="https://raw.githubusercontent.com/zamboni-lab/lipidoracle/main/docs/assets/lipidoracle-lockup-light-transparent.svg" height="96">
  </picture>
</p>

# LipidOracle

Lipid annotation from MS1 and MS2 spectra: accurate-mass matching, MS2 scoring, retention-time validation, C=C / oxidation localisation from EAD or UVPD data, etc.

**Preprint: [LipidOracle: Ambiguity-aware lipid annotation across fragmentation methods](https://chemrxiv.org/doi/full/10.26434/chemrxiv.15009711/v1)**

**Documentation: <https://zamboni-lab.github.io/lipidoracle/>**

This repository holds the documentation site and the test data. 

The software ships as the Docker image `zambonilab/lipidoracle` as described in [Run LipidOracle](docs/running-lipidoracle.md).

## Guides

- [Run LipidOracle](docs/running-lipidoracle.md) - installation, MGF preparation, a minimum configuration, and custom libraries.
- [YAML configuration reference](docs/yaml-configuration.md) - start with the `WORKFLOW` section, then tune `PARAM` only when needed.
- [Built-in library](docs/built-in-library.md) - internal library scope, rarity, adducts, and optional external libraries.
- [MS1 and MS2 matching](docs/ms1-ms2-matching.md) - annotation levels, scoring, thresholds, and chain resolvability.
- [Stage 3 with EAD](docs/stage3-ead.md) - C=C and oxygen-site localization, candidate selection, and confidence reporting.
- [Oxidation analysis](docs/oxidation.md) - what MS1, MS2, and EAD2 can and cannot establish for oxygenated lipids.
- [Retention-time checking](docs/retention-time.md) - LiRI, HYDRA, legacy filtering, and RT reference files.
- [Outputs and dashboard](docs/outputs-dashboard.md) - CSV exports, diagnostic files, and interactive review.

Using an AI coding agent? See [AGENTS.md](AGENTS.md) — the repository carries a
LipidOracle skill that teaches agents the full Docker workflow, the parameter
file, and how to read the outputs.

## Run

Input is a single `.mgf` or `.mzML` carrying both MS1 and MS2 scans, stored in a local folder `<INPUT-FOLDER>`. 

Ensure Docker is installed locally. Refer to [Docker Desktop](https://docs.docker.com/desktop/) for installation instructions.

```bash
docker pull zambonilab/lipidoracle

docker run --rm \
  -v <INPUT-FOLDER>:/input \
  -v <OUTPUT-FOLDER>:/output \
  zambonilab/lipidoracle
```

If no `lipidoracle.yaml` is found in either input or output folder, LipidOracle writes a default one to the output folder and stops, so you
can review it before the real run (pass `--run-defaults` to skip this step). The defaults use the internal library with the
QC-CID stage-2 simulator and the HYDRA retention-time check. See
[Parameters](https://zamboni-lab.github.io/lipidoracle/params.html) for the
full reference.

## Test data

Two ready-to-run datasets in `testdata/`:

| Folder | Spectra | Size | Notes |
| --- | ---: | ---: | --- |
| `cid/` | 9,948 | 32 MB | CID run, annotation to idlevel 1–2. Completes in seconds. |
| `ead/` | 38,255 | 12 MB | EAD run. Set `stage3: ead1` to localise C=C. |

## Paper data

`paperdata/` holds the input files behind the six benchmarks of the LipidOracle paper, ready to
re-run with LipidOracle `1.2.6`: the spectra each benchmark was acquired on, with the configuration
it ran under - human plasma by CID, the EID C=C, *cis*/*trans* and oxylipin standards, the EID mouse
liver, the UVPD standards, AMPP-derivatized plasma oxylipins by EID, and the NIST2020 CID ground truth
(truth table only; the library is licensed). Nothing else is in there; the results and the scoring
references live with the paper's data record.

Each folder is self-contained, so a configuration finds the files it names when the engine is
run from that folder. Each has a `run.sh` with the exact command line of every run;
`paperdata/README.md` describes them and where the spectra come from.

```bash
cd paperdata/02_ead_standards
bash run.sh        # zambonilab/lipidoracle:1.2.6, writes runs/<name>/
```

## License

Copyright (c) 2026 ETH Zurich (Zamboni Lab). All rights reserved.

LipidOracle is licensed under the **LipidOracle Noncommercial License 1.0** ([LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)) — strictly for noncommercial academic research, education, and personal study use. Any for-profit, commercial, fee-for-service (including core-facility or recharge-center billing, whether for-profit or non-profit), or clinical/diagnostic use — as well as redistribution, modification, or reverse engineering — is prohibited without a separate written commercial license from Zamboni Lab / ETH transfer at ETH Zurich.
