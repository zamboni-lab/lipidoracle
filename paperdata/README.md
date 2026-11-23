# Files used in LipidOracle's paper

Everything needed to repeat the manuscript's LipidOracle runs: the spectra as MGF, the configuration
of every deposited run, the side files a configuration reads, and a `run.sh` per benchmark. The
results, the engine output of every run, the MS-DIAL comparison and the figures are in the Zenodo
record of the manuscript; the analysis code is in <https://github.com/zamboni-lab/lipidoracle-qc-paper>.
All runs were made with LipidOracle `1.2.5`.

| benchmark | runs | inputs | time (8 threads) |
|---|---|---|---|
| `01_plasma_cid_srm1950` — human plasma by CID (NIST SRM 1950) | 1 | `masster_pos_consensus.mgf`; `martinez_db/martinez_canonical.csv` is the curated table it is compared with | seconds |
| `02_ead_standards` — standards by EID: C=C positions (8600 and held-out 7600), `9Z/9E`, HETE, HEPE, OXO | 6 | `light_all.mgf`, `7600_all.mgf` with `targets.csv`; `cis_trans_all40.mgf`; `hete/*.mgf` with `AMPP_PUFA.csv` | seconds |
| `03_ead_liver` — mouse liver by EID | 1 | `liver_15m_8600.mgf` | about 20 s |
| `04_uvpd` — lipid standards by 213 nm UVPD | 1 | `uvpd-gt-pos.mgf`, the three SPLASH libraries and `splash_ground_truth.csv` | seconds |
| `08_ms3_benchmarks` — MS3 (Almeida MSALL and hybrid MS3; Cabruja TriP-MS3) | 13 | `input/almeida/`, `input/cabruja/`, one configuration per run beside its spectra | seconds |
| `09_plasma_ampp_oxylipins` — plasma AMPP oxylipins by 12 eV EID | 2 | `nist1950_ampp_masster.mgf`, `nist1950_ampp_vw104.mgf` with `AMPP_PUFA.csv` | seconds |
| `10_nist20_cid` — CID ground truth on NIST20 | 2 | **not included** (licensed); `nist20_cid_truth.csv` is the truth table | seconds |

Configurations that sit in `input/` are used as they are; a run's own configuration is in
`configs/<run>.yaml`. Paths inside them are relative to the benchmark folder.

## Re-running a benchmark

```bash
cd 02_ead_standards
bash run.sh                                     # zambonilab/lipidoracle:1.2.5, writes runs/<name>/
LO_BIN=/path/to/lipidoracle bash run.sh         # the same with a local binary
```

`run.sh` lists the exact command line of every run, for example

```bash
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD":/work -w /work zambonilab/lipidoracle:1.2.5 \
    -i input/light_all.mgf -o runs/ead1_targets --polarity pos -p input/lipidoracle.yaml
```

With release `1.2.5`, the `annotation.csv` of every run in 01, 02, 03, 04 and 09 is identical to the
deposited one.

## NIST20

The NIST20 tandem library is licensed, so its spectra are not here. With a licensed copy, export the
high-resolution MS/MS library to MSP with Lib2NIST, build `input/nist20_cid_pos.mgf` and
`input/nist20_cid_neg.mgf` with `data/10_nist20_cid/scripts/build_nist20_cid.py` from the manuscript's
repository, and run `run.sh`.

## Where the inputs come from

* `01`: MASSter consensus features of Metabolomics Workbench study ST003514 (DOI 10.21228/M8JK0Q),
  released CC BY; curated table from Martínez et al., *J. Lipid Res.* 2024 (doi:10.1016/j.jlr.2024.100671).
* `02`: the C=C standards are from Wu et al., ETH Research Collection, DOI 10.3929/ethz-b-000734594
  (twelve accumulation times on a ZenoTOF 8600, a second acquisition on a ZenoTOF 7600); the `9Z/9E`
  and oxylipin standard spectra are ZenoTOF EID acquisitions described in the manuscript's Methods.
* `03`: a commercial mouse-liver extract on the same ZenoTOF 8600.
* `04`: in-house 213 nm UVPD spectra of SPLASH standards.
* `08`: Almeida et al., *J. Am. Soc. Mass Spectrom.* 2015;26:133–148, and Cabruja et al.,
  *Anal. Chim. Acta* 2021;1184:339023.
* `09`: AMPP-derivatized fatty acids of NIST SRM 1950 plasma, 12 eV EID on a ZenoTOF 8600.
