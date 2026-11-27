# Notes for coding agents

This repository holds the LipidOracle documentation site and test data. The
annotation engine itself is **not** in this repo — it ships only as a Docker
image, `zambonilab/lipidoracle`. There is nothing here to build, compile, or
install.

## If you are asked to run LipidOracle

Read [.claude/skills/lipidoracle/SKILL.md](.claude/skills/lipidoracle/SKILL.md)
first. It is the complete operating guide: the Docker invocation, the two-step
first run, how to configure `lipidoracle.yaml`, and how to interpret the
outputs. Claude Code loads it automatically as a skill; other agents should read
it as a plain document.

Supporting references, both linked from the skill:

- [.claude/skills/lipidoracle/reference/lipidoracle.default.yaml](.claude/skills/lipidoracle/reference/lipidoracle.default.yaml)
  — every parameter with its default and an inline explanation.
- [.claude/skills/lipidoracle/reference/outputs.md](.claude/skills/lipidoracle/reference/outputs.md)
  — every output file and column.

## The one-paragraph version

LipidOracle starts from an `.mgf` or `.mzML`; it does not read vendor formats and
does not do peak picking. Produce the MGF upstream with
[MASSter](https://github.com/zamboni-lab/masster-dist)
(`sample.find_features()` → `sample.find_ms2()` → `sample.export_mgf(...)`, and
`study.import_oracle(...)` to pull the results back) or with MZmine. Both MS1
and MS2 scans go in one file, tagged with `MSLEVEL`.

Then put that single file in a folder, pick an output folder, and run:

```bash
docker run --rm -v /abs/in:/input -v /abs/out:/output zambonilab/lipidoracle:1.2.6
```

The first run writes a commented `lipidoracle.yaml` into the output folder and
exits without annotating — that is expected (`--run-defaults` skips this step). Review the file, then run the exact
same command again to get `annotation.csv`, `summary.csv`, `dashboard.html`, and
`diag/`.

## Things that commonly go wrong

- Relative `-v` paths create empty Docker volumes. Always mount absolute paths.
- More than one `.mgf` or `.mzML` in the input folder makes auto-detection ambiguous.
- An MGF without `MSLEVEL` lines is read as MS2-only — the MS1 stage then finds
  nothing. `RTINSECONDS` must be seconds, and `FEATURE_ID` is what links results
  back to the upstream feature table.
- Editing a config that is not inside the mounted output folder has no effect.
- A run that only prints "Created default parameters" succeeded; re-run it.

## Things that commonly get misread

These are results, not failures. Reporting them as errors is the most common way
an agent misrepresents a LipidOracle run.

- **An idlevel-4 name with no positions** (`FA 20:4`, not `FA 20:4(5,8,11,14)`)
  means the spectrum did not determine them. Positions are written into the
  name only when one placement carries enough posterior mass.
  `diag/s3_resolvability.csv` says how uncertain it was.
- **`score_s3` of 1.0 is not high confidence.** It is normalised against each
  spectrum's own best candidate, so the top hit always reads 1.0 whether the
  evidence is decisive or absent. It ranks within a spectrum; it does not measure
  confidence, and it is not comparable across stage-3 engines (`ead1`, `ead2`,
  `ead3`, `uvpd`, `uvpd2`, `oad`, `oad2`, `ozid`, `had` — selected via `WORKFLOW.stage3`).
- **A `name` ending in `[DB sn1: ...]`** is a name plus a confidence tail. Strip
  everything from ` [` onward before parsing; the remainder is a strict
  Shorthand2020 name.
- **A `smiles` value with no `|...|` tail** is fully determined, not truncated.
  The tail appears only when something was left ambiguous.

## Repository conventions

- `docs/` is the published GitHub Pages site (plain HTML, no build step).
  `nomenclature.html` and `stage3.html` are the authoritative pages for naming
  and for acyl-chain localisation respectively.
- Licensed PolyForm Noncommercial 1.0.0. Non-commercial use only.
