# YAML configuration reference

A LipidOracle configuration is a YAML file with two top-level sections:

- `WORKFLOW` selects **what** to run and which files to use. Start here.
- `PARAM` controls **how** matching, filtering, scoring, and reporting behave. The supplied defaults are deliberately broad and should normally be retained until a run is evaluated.

The shipped [`lipidoracle.yaml`](../.claude/skills/lipidoracle/reference/lipidoracle.default.yaml) (`/data/lipidoracle.yaml` in the image) is the full, commented template. Configuration names are case-sensitive. Use YAML booleans such as `true` and `false`, and quote strings that contain special characters.

## Start with `WORKFLOW`

```yaml
VERSION: x.y.z

WORKFLOW:
  mz_target: ''
  lipidoracle: true
  stage2: qc-cid
  library_extra: []
  stage3: false
  rt_check: hydra
  rt_ref: ''
  is_peaks: ''
```

### Workflow controls

| Key | Values | What it does |
| --- | --- | --- |
| `mz_target` | empty string or target CSV | Restricts analysis to precursor targets. The CSV supplies target *m/z* values. Useful for focused QA or validation, not routine untargeted discovery. |
| `lipidoracle` | `true` / `false` | Enables the internal MS1 and MS2 workflow. Stage 1 runs whenever it is enabled. |
| `stage2` | `false`, `true` / `qc-cid`, `legacy`, or `qc-ead` | Selects the stage-2 MS2 fragment simulation engine (`qc-cid` default). Set `false` to skip stage 2 and run stage 1 only. See [MS1 and MS2 matching](ms1-ms2-matching.md). |
| `library_extra` | list of `.csv` or `.csv.gz` paths | Appends external library files. Paths may be local relative paths or container paths such as `/data/...`. |
| `stage3` | `false`, `ead1`, `ead2`, `ead3`, `uvpd`, `uvpd2` (`uvpd193`, `uvpd213`, `uvpd266`, `uvpd355`), `oad`, `oad2`, `ozid`, or `had` | Runs one acquisition-specific chain-localization engine after stages 1 and 2. See [Stage 3 with EAD](stage3-ead.md) and [Oxidation](oxidation.md). |
| `rt_check` | `false`, `liri`, `hydra`, or `legacy` | Runs one RT checking engine. `hydra` is the default; `liri` is the more conservative choice. See [Retention time](retention-time.md). |
| `rt_ref` | empty string or RT reference CSV | Optional external RT anchors with columns `hg,c,db,mod,rt`. The engine aligns this file onto the current run's RT axis before using it. |
| `is_peaks` | empty string or internal-standard CSV | Adds internal-standard peak matching at stage 1. Bundled EquiSPLASH, LightSPLASH, and UltimateSPLASH files can be used. |

### Select an appropriate stage-2 engine

`WORKFLOW.stage2` controls which MS2 fragment simulator generates the internal headgroup and acyl-chain library for stage 2 when `WORKFLOW.lipidoracle: true`:

| `stage2` value | Intended evidence | Scope and behavior |
| --- | --- | --- |
| `qc-cid` or `true` | Collision-induced dissociation (CID/HCD, default) | First-principles RRKM/TS-2D master-equation CID simulator ($E^* = 46\text{ kcal/mol}$, $s_{\text{eff}} = 8.5$). Prunes high-barrier ($>50\text{ kcal/mol}$) headgroup artifacts and adds `TG`/`DG [M+Na]+` $\text{Na}^+$-retained `[M+Na-RCOOH]+` ions, `PE`/`PS [M+H]+` ketene losses, `PC [M+H]+` *sn*-1 ketene/FA losses, and PUFA ($\text{db} \ge 4$) retro-ene `[RCOO-CO2]-` ions. |
| `legacy` | Empirical rule-based CID/HCD or EAD | Empirical rule-based headgroup (`data/diag_cid_hg.json`) and acyl/alkyl/sphingoid fragment simulator. Includes ether-`PE`/`PS` acylium gating, conserved `TG`/`DG` symmetry reaction degeneracy, `SM`/`HexCer`/`LacCer` sphingoid dehydration and amide ketene losses, `PC [M+Na]+` sodiated ketene loss, and negative-mode `FA [M-H]-` and `[M+Ac-H]-` / `[M+HCOO]-` profiles. |
| `qc-ead` | 10–20 eV electron-activated dissociation (EAD) | First-principles 10–20 eV QC-EAD stage-2 simulator. Combines the `qc-cid` thermal channels with EAD-specific electronic/radical headgroup and glycerol-backbone diagnostics (`GPC+H-CH3OH` $m/z\ 226.0839$, `GPC+H` $m/z\ 258.1101$, `SM` C2–C3 phosphocholine cleavages $m/z\ 225.0999 / 253.0948$, homolytic ester acyloxyl radical loss `[M+Adduct-RCOO•]+`, Baba's regioisomeric *sn*-1 glycerol C1–C2 radical loss `[M+Adduct-R1COOCH2•]+`, and sphingoid C2–C3 backbone ions). |
| `false` | MS1-only screening | Skips stage 2 entirely and reports stage-1 accurate-mass matches only. |

### Select an appropriate stage-3 engine

Do not use an engine simply because it produces more detailed names. The engine must match how the fragments were acquired.

| `stage3` value | Intended evidence | Scope and decision |
| --- | --- | --- |
| `false` | Routine CID/HCD or no localization data | Skip stage 3. Stage 2 results remain valid. |
| `ead1` | EAD chain-cleavage spectra | Heuristic C=C localization for unoxidized species. Oxidized species are skipped. |
| `ead2` | EAD chain-cleavage spectra | Exact-formula C=C, hydroxyl, and ketone candidate model. Required for supported oxidized-lipid localization. |
| `ead3` | EAD chain-cleavage spectra | Whole-chain quantum-chemistry (`lipidoracle-qc`) radical evaluation on top of `ead2`'s exact-formula model (capturing allylic/bis-allylic V-shape, capto-dative hydroxy-pentadienyl, vinylic $\sigma$-radical barrier, $\alpha$-oxo, and Gasteiger–Marsili carboxyl inductive damping) plus post-localization *cis* (`Z`) / *trans* (`E`) double-bond stereochemical inference from flanking vinylic multiplets (`18:1(9Z)` vs. `18:1(9E)`, withholding the suffix when inconclusive). |
| `uvpd` | 193/213 nm UVPD | UVPD-specific allylic cleavage model for unoxidized chains. |
| `uvpd2` | 193, 213 (default), 266, or 355 nm UVPD | Whole-chain quantum-chemistry (`lipidoracle-qc`) multi-wavelength UVPD engine supporting both unoxidized (`C=C`) and oxidized (`-OH`, `=O`) chains (`PARAM.s3_uvpd_wavelength_nm`). |
| `oad` | OAD spectra | OAD profile-gated workflow. Existing validation is strongest for PC `[M+H]+`, TG `[M+NH4]+`, and SM `[M+H]+`; other supported classes are extrapolations. |
| `oad2` | OAD spectra | Joint candidate competition across all stage-2 parents for a feature. |
| `ozid` | Ozone-induced dissociation | Requires paired aldehyde and Criegee evidence. Unsupported chemistry is skipped rather than approximated. |

`true` is accepted as an alias for `ead1`. Typing an unrecognized engine is an error, not a silent skip. Only one stage-3 engine runs for a feature.

## `PARAM`: high-impact settings

The following groups cover normal parameter tuning. Run the full template unchanged first, preserve the YAML with each output folder, and tune one group at a time.

### Performance, library size, and adducts

```yaml
PARAM:
  ncores: 6
  rarity_max: 3
  rarity_penalty: 0.15
  ms2_maxO: 2
  ms1_maxO: 2
  remove_d: false
  adducts: ['[M+H]+', '[M+NH4]+', '[M+Na]+', '[M+H-H2O]+', '[M-H2O+H]+', '[M-H]-', '[M+Ac-H]-', '[M+FA-H]-', '[M-2H]2-', '[M+HCOO]-']
  adduct_likelihood: [1, 0.5, 0.3, 0.3, 0.3, 1, 0.5, 0.5, 0.5, 1]
```

- `ncores` controls parallel MS2 scoring. Use a value appropriate for the machine and shared workload.
- `rarity_max` defines which rarity indices are admitted to library generation. Lower values are more conservative. `rarity_penalty` downweights rare candidates that remain eligible.
- `ms1_maxO` and `ms2_maxO` cap extra side-chain oxygen considered during library generation. Increasing them expands both chemical coverage and the candidate space.
- `remove_d` removes deuterated library entries. Supply deuterated internal standards through `is_peaks` instead of relying on them in a general library.
- `adducts` and `adduct_likelihood` are parallel lists. Every likelihood must correspond to the adduct at the same position. Restrict the list to adducts genuinely expected in the solvent and polarity to reduce competing candidates.

### Spectrum cleanup and mass tolerances

```yaml
PARAM:
  ms2_noise_abs: 10
  ms2_noise_prc: 0.3
  ms2_mztrim: 5
  ms1_tolerance: 0.01
  ms2_tolerance: 0.02
  ms1_ppm_penalty: 0.03
```

| Setting | Meaning | Tuning principle |
| --- | --- | --- |
| `ms2_noise_abs` | Absolute fragment intensity floor. | Raise only when the data contain genuine low-level noise that survives centroiding. |
| `ms2_noise_prc` | Percentile floor from 0 to 1. The applied floor is the larger of this percentile and `ms2_noise_abs`. | Lower to retain sparse low-intensity spectra. |
| `ms2_mztrim` | Removes fragments at or above `precursor_mz - ms2_mztrim`. | Increase to remove precursor/neutral-loss clutter, but do not remove expected diagnostic ions. |
| `ms1_tolerance` | Precursor matching tolerance in Da. | Set from calibrated mass accuracy and acquisition resolution. |
| `ms2_tolerance` | Fragment matching tolerance in Da. | Set from fragment mass accuracy. It directly controls false and missed fragment matches. |
| `ms1_ppm_penalty` | Per-absolute-ppm penalty in the stage-1 score. | Normally leave at the default after the tolerance has been calibrated. |

OzID deliberately applies only `ms2_noise_abs`: a weak member of the required aldehyde/Criegee pair must not be removed by percentile filtering.

### Stage 1 and stage 2 thresholds

```yaml
PARAM:
  s1_lo_score_cutoff: 0.2
  s1_score_top_cutoff: 0.5
  s2_selection: posterior
  s2_lo_score_cutoff: 0.2
  s2_min_matched_rel: 0.01
  s2_score_top_cutoff: 0.9
  s2_compress_undefined_chains_to_species: true
  S2_unresolvable_chains_to_species: false
  s2_unresolvable_sn_to_unknown: true
  s2_chain_temperature: 1.0
  s2_chain_dump_candidates: false
  s2_suppress_idlevel1_if_idlevel2: true
```

- The `*_lo_score_cutoff` parameters are absolute floors. `s2_score_top_cutoff` retains candidates relative to the best score for the feature. Although the template describes `s1_score_top_cutoff` similarly, the current stage-1 implementation retains only strict best-score ties, so it does not preserve near-best MS1 candidates.
- `s2_selection` picks how the idlevel-2 candidate list is cut. `posterior` (default, shown above) keeps the smallest set holding `s2_post_credible_level` of a softmax posterior (`s2_post_temperature`, `s2_post_odds_floor`) and rewrites `s2_score` to that probability, moving the raw score to `s2_score_raw`. `s2_selection: legacy` instead applies `s2_lo_score_cutoff` then `s2_score_top_cutoff`. Both stages therefore select the same way, over the candidate set each one enumerates; `legacy` remains available when an absolute cutoff is wanted instead — see [MS1 and MS2 matching](ms1-ms2-matching.md).
- `s2_compress_undefined_chains_to_species` prevents a multi-chain annotation from claiming a chain split when only headgroup evidence was observed. A collapsed name is reported at `idlevel 1`.
- `S2_unresolvable_chains_to_species` is stronger, and off by default. It reports a species-level result when no exclusive observed fragment distinguishes the winning chain arrangement from its rival. A collapsed name is reported at `idlevel 1`, while `stage` stays 2 and the verdict stays in `s2_resolvability`. The default instead keeps the chain composition and strips only the *sn* claim, because the arrangement the collapse withholds is generally the right one; enable this key when a reported name must not outrun the evidence. Review `diag/s2_chain_resolvability.csv` before changing it, in either direction.
- `s2_unresolvable_sn_to_unknown` is the milder fallback. It changes `/` to `_`, retaining chain composition while removing an unproven *sn* claim, so the row stays at `idlevel 2`.
- `s2_chain_temperature` influences diagnostic chain posteriors only. It is not calibrated as a probability.
- `s2_chain_dump_candidates` writes all scored arrangements for calibration and troubleshooting. It can make diagnostics large.
- `s2_suppress_idlevel1_if_idlevel2` avoids duplicating the same feature at both specificity levels in the compact export.

See [MS1 and MS2 matching](ms1-ms2-matching.md) for the score and resolvability logic.

### Stage 3 enumeration and selection

```yaml
PARAM:
  s3_include_ms1_monochain: true
  s3_max_unsaturated: 6
  s3_max_oxygen: 2
  s3_max_candidates: 100000
  s3_intensity_scaling: 'none'
  s3_oxo_rarity_prior: 0.85
  s3_uvpd_wavelength_nm: 213.0
  s3_selection: posterior
  s3_post_temperature: 0.01
  s3_post_temperature_ead1: 0.03
  s3_post_temperature_ead2: 0.003
  s3_post_temperature_ead3: 0.03
  s3_post_credible_level: 0.95
  s3_post_odds_floor: 0.125
  s3_post_min_mass: 0.5
  s3_output_max: 100
  s3_output_extra: 2
```

`ead2` expands each eligible chain into C=C and supported oxygen-site isomers. A `20:4;O` token can have roughly 22,300 valid hydroxyl/ketone hypotheses before multi-chain combinations. Keep `s3_max_candidates` high enough that the true isomer is not stride-sampled out before scoring. This limit controls computational cost **and** potential recall.

`posterior` is the recommended selection mode. It uses a softmax over the closed stage-3 isomer set and retains the smallest score-ranked set reaching `s3_post_credible_level`. The engine-specific temperatures were fitted to their score models and should not be treated as cosmetic display settings. A position enters the idlevel-4 consensus only when its marginal posterior mass reaches `s3_post_min_mass`.

`legacy` (also accepted as `cutoff`) retains candidates within `s3_legacy_cutoff` of the top score and reports agreement across them. It is retained for reproduction of historical workflows; it makes more assertions but is less conservative.

Other important stage-3 controls are:

| Key | Purpose |
| --- | --- |
| `s3_min_margin`, `s3_min_matched` | EAD1 assertion gates for top-two raw-score separation and matched fragment count. |
| `s3_min_own_site_frags` | EAD3 idlevel-4 gate: minimum matched site fragments per asserted C=C whose m/z no saturated co-chain also predicts (default 1; 0 disables). |
| `s3_ead2_gate_db_on_resolvability` | Experimental EAD2 gate for C=C assertions. Disabled by default because it has a steep recall cost. |
| `s3_report_position_tuples` | EAD2 output option that reports joint position hypotheses instead of independent per-position marginals. |
| `s3_uvpd_wavelength_nm` | Laser wavelength in nm for `uvpd2` (`193`, `213` [default], `266`, or `355`). |
| `s3_null_decoys` | Diagnostic-only scoring of impossible allene placements. Never produces annotations. |
| `ozid_require_complete_pair`, `ozid_min_complete_pairs`, `ozid_formula_mz_tolerance` | OzID-specific evidence gates. |

### Retention time and diagnostics

`rt_deviation_cutoff` is the final generic formula-model check. Values from 0 to 1 are fractions of the observed RT span, values above 1 are seconds, and `0` disables that final cutoff. The default `0.15` is intentionally loose. The `rt_liri_*`, `rt_hydra_*`, and `rt_legacy_*` families only apply to their respective selected engine. See [Retention time](retention-time.md).

For troubleshooting, `debug: true` enables verbose logs, while `ms2id_cleanup` and `ms1_filter` control consistency filtering. Disable them only for diagnosis. `lipidomics_data_quality_scoring: true` adds lipidomics data-quality columns.

## A safe configuration workflow

1. Begin with the supplied template and edit `WORKFLOW` only.
2. Confirm input polarity, expected adducts, and mass tolerances on known standards or representative files.
3. Inspect `annotation.csv`, `diag/`, and the dashboard before tuning cutoffs.
4. Change one parameter group at a time, record why, and keep the YAML in the output folder.
5. Treat stage-3 position calls and RT-based removals as evidence to review, not unqualified ground truth.
