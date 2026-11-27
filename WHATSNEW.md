# What's new

## v1.2.6

### Ceramide EAD/CID Stage 2–3 modeling and LiRI hard-outlier enforcement

- **Ceramide positive adduct priors & headgroup losses (`data/lipids_definition.json`, `data/diag_cid_hg.json`, `src/fragments.rs`)**: raised `Cer` `adducts_pos_score` for `[M-H2O+H]+` (`0.5 → 1.0`) and `[M+Na]+` (`0.5 → 0.8`) so canonical in-source dehydrated (including odd-chain `23:0`) and sodiated ceramides clear Stage 1–2 cutoffs; added canonical `Cer [M-H2O+H]+` and `Cer [M+Na]+` headgroup losses (`NL-H2O`, `NL-CH2O`, `NL-CH3OH`, `NL-H2O-CH2O`) and `NL-H2O`/`NL-2H2O` on `Cer [M+H]+`, plus EAD radical losses (`NL-CH3O_rad`, `NL-H2O-CH3O_rad`).
- **Ceramide Stage-2 chain channels (`src/fragments.rs`)**: suppressed non-existent sodiated dehydrated LCB ions on `Cer [M+Na]+` (which previously allowed isobaric `+C2 −3H2` `[M+H]+` polyenes to outscore authentic `[M+Na]+` ceramides); corrected `Cer` sphingoid C2–C3 even-electron cleavage from `rad + H` to `rad − H` (`Sph_C2C3_even`), added `Sph_C2C3_rad-H2O` (`[M+H]+`) and `Sph_C2C3_rad-OH` (`[M+Na]+`), and added N-acyl C2–C3 β-cleavage (`Nacyl_C2C3_rad` / `Nacyl_C2C3_rad-H2O`).
- **Ceramide Stage-3 EAD3 ladder & sphingoid Δ4 gate (`src/stage3_ead3.rs`)**: anchored `Cer [M+H]+` EAD3 chain ladders on `[M+H - H2O]+` (`parent.mz - MASS_H2O`) when water loss is observed, and allowed sphingoid `d`-series Δ4 to satisfy `db_sites_have_own_fragments` via a verified allylic `C6–C7` intensity surge or unshared `C6–C7 − H2O − H` ion without relaxing co-chain-borrowed Δ2/Δ3 rejection.
- **LiRI hard RT rejection (`src/rt_liri.rs`)**: separated `score_protected` (`s2_score >= rt_liri_min_score_protection`) from generic `has_ms2_support` so Tier A/B low-score gross RT outliers (`|Δt| > min(0.15 × rt_span, 45 s)` and `|z| > z_hard`) are hard-rejected while preserving tight-sigma moderate shifts and score-protected calls.

---

## v1.2.5

### BMP formula

- **`src/formula.rs`**: BMP was defined with HBMP's three-chain hydrogen count (`h = 9 + 2C - 2DB`) instead of PG's (`11 + ...`), so every BMP species was 2 H (one double bond) too light. A PG spectrum could therefore be named as BMP with one double bond fewer, and outscore the correct PG (132 of the PG spectra in the NIST20 CID ground truth). BMP now has PG's formula, as a positional isomer should; a regression test pins it.

---

## v1.2.4

### Deterministic LiRI retention-time model and a faster Stage 3

- **LiRI determinism (`src/rt_liri.rs::robust_slope`)**: the ladder slopes that set the double-bond and oxygen retention coefficients sorted each ladder by value only; anchors arrive in hash-map order, so tied anchors took a run-dependent order and the slope across the next step changed from run to run. About one run in four shifted the whole predicted retention-time curve by ~7 s and reclassified a few hundred features at the RT gate (mouse liver: idlevel-1 rows 13,166 vs 13,208). Ties are now broken on retention time; repeated runs are byte-identical.
- **Stage 3 runtime (`src/stage3_ead3.rs`)**: the chain-variant cache (~10^6 small allocations made across worker threads) was freed on the pipeline's critical path, which took ~27 s of a ~31 s Stage 3 on the AMPP plasma run and grew with the thread count. It is now left for the OS to reclaim at process exit. Output is unchanged; the 8-thread mouse-liver run drops from ~2 min to ~20 s.

---

## v1.2.3

### Stage 2: the sn order is audited even when the chain composition is resolved

- **sn-order audit (`src/stage2_chain.rs::sn_resolved`, `src/stage2.rs`)**: a `/` (sn-resolved) name is kept only when an observed fragment is exclusive to the reported order against its sn-swapped rival *and* that rival lies outside the 95% credible set; otherwise the name is reported with `_`. Until v1.2.2 the check ran only when no chain-composition rival existed, so a resolved composition kept an unaudited sn claim: on SPLASH PC 15:0/18:1 CID spectra whose two sn orders scored identically, the report read `PC 18:1/15:0`. CID sn-swaps predict the same fragment masses and are now always reported with `_`; the mass-exclusive EID sn-1 radical fragment can still settle the order.

---

## v1.2.2

### EAD3: saturated co-chain & monoacyl own-site gate + Stage-2 missing-chain fragment fix

- **Evidence audit (`src/stage3_ead3.rs`)**: saturated co-chains now carry their predicted C–C ladder (`fixed_chain_variant`), used only by the resolvability audit, so masses a saturated chain also explains are no longer *exclusive* evidence for a C=C placement. Scores, rankings, credible sets and matched counts are unchanged.
- **Universal idlevel-4 own-site gate `PARAM.s3_min_own_site_frags` (default 1)**: every asserted C=C on every localized chain (multi-chain and single-chain/monoacyl alike) needs that many matched kinetically active site fragments (`k > 2` on unoxidized chains, all bonds when oxidized, within two bonds of the double bond) whose m/z no saturated co-chain's geometric ladder also produces; otherwise the chain's positions are withheld. Eliminates co-chain-borrowed Δ2/Δ3 calls (including those propped up by unscored `k = 1, 2` coincidences) and unsupported monoacyl Δ2/Δ3 calls, while preserving 100% of correct assertions across all ZenoTOF 8600/7600 C=C, E/Z, HETE, HEPE, and OXO standards.
- **Stage-2 missing-chain fragment synthesis (`src/fragments.rs`)**: `FragmentDefs::chain_def` now parses valid `<c>:<db>` chains absent from `diag_cid_chains.json` (`3:2, 5:2, 7:2, 9:2, 11:2, 13:2, 27:2, 29:2, 31:2, 33:2, 35:2`, etc.) instead of silently skipping their fragments, eliminating implausible short-chain Stage-2 splits (e.g. `TG 7:2_18:1_29:2`, `TG 11:2_18:1_27:2`, `PC 11:2_24:0`).

---

## v1.2.1

### EAD3: saturated co-chain peaks no longer count as C=C evidence

- **Evidence audit (`src/stage3_ead3.rs`)**: saturated co-chains now carry their predicted C–C ladder (`fixed_chain_variant`), used only by the resolvability audit, so masses a saturated chain also explains are no longer *exclusive* evidence for a C=C placement. Scores, rankings, credible sets and matched counts are unchanged.
- **New idlevel-4 gate `PARAM.s3_min_own_site_frags` (default 1)**: every asserted C=C needs that many matched site fragments (cleavages within two bonds) whose m/z no saturated co-chain also produces; otherwise the chain's positions are withheld. Applies only to chains with a saturated co-chain; single-chain lipids (oxylipins, LPC) are not gated. Removes most Δ2/Δ3 calls borrowed from a saturated co-chain's ladder (e.g. `PC 16:0/18:1(2)`); withholds no correct call on the ZenoTOF 8600 standards.

---

## v1.1.20

### Default `WORKFLOW.stage2: qc-cid`, EAD3 `idlevel 4` consensus `E/Z` calling, and compute hardware logging

- **Compute hardware detection & startup banner (`src/gpu.rs`, `src/main.rs`)**: `GpuContext::new` probes for available hardware GPUs (`/proc/driver/nvidia/gpus`, `nvidia-smi`, Windows display class registry, and macOS `system_profiler`, honoring `CUDA_VISIBLE_DEVICES` and `LIPIDORACLE_GPU_DEVICE`) and logs `Compute: GPU (<device>)` or `Compute: CPU (<n> cores)` directly after `Params:`.
- **`WORKFLOW.stage2: qc-cid` default (`src/config.rs`, `data/lipidoracle.yaml`)**: `WORKFLOW.stage2` (`Stage2Selector::default()` and `stage2: true`) now defaults to `qc-cid` (`Stage2Engine::QcCid`).
- **EAD3 `idlevel 4` consensus `E/Z` calling (`src/stage3_ead3.rs`, `src/ms3.rs`)**:
  - Added `infer_consensus_chain_db_geometry` across `structural_level4_name_with_geom`, `aggregate_level4_name_honest`, and `aggregate_level4_name` so `idlevel = 4` chains whose double-bond positions `db_pos` are asserted retain unanimous `Z`/`E` calls across the credible set even when `-OH`/`=O` or sibling-chain positions remain unasserted.
  - Updated `infer_chain_db_geometry` to distinguish activated (`co_bond_activated`) vs. unactivated co-chain cleavages on the methyl-side vinylic bond (`k_methyl = d + 1`) so heteroacyl saturated tails (`16:0`, `18:0`, `18:1(9)`) do not self-mask terminal PUFA `Z` calls (`18:2(9Z,12Z)`, `20:3(8Z,11,14Z)`, `20:4(5Z,8,11,14Z)`), while `co_any_collides` continues to guard single-sided `E` calls.
- **Stage 3 log formatting & `L4 E/Z calling` statistics (`src/main.rs`)**:
  - Indented `WARNING cap active: s3_max_candidates=...` directly under the `EAD3` column.
  - Added `L4 E/Z calling` summary line reporting localized and `Z`/`E`-called double bonds, `idlevel-4` rows, and precursors.
- **Toolchain (`rust-toolchain.toml`, `mk.versions`)**: updated pinned Rust toolchain to `1.100.0`.

---

## v1.1.19

### $\text{MS}^3$ single-chain and *sn*-position resolution (`CID > CID`, `CID > UVPD`, `CID > EAD`, `CID > OzID`, `CID > OAD`, `CID > HAD`)

LipidOracle (`src/ms3.rs`, `src/stage2.rs`, `src/stage3_*.rs`, `src/mgf.rs`, `src/mzml.rs`) now ingests and scores $\text{MS}^3$ spectra across both Stage 2 and Stage 3:

1. **MGF and mzML $\text{MS}^3$ ingestion & parent linking (`src/ms3.rs`, `src/mgf.rs`, `src/mzml.rs`)**:
   - Parses `MSLEVEL=3` scans, explicit transition tags (`MS1_MZ`/`PRECURSOR_MZ`, `MS2_MZ`/`MS3_MZ`/`ISOLATION_MZ`, `PARENT_SCAN`, `MS3_PARENT_UID`), Thermo filter strings (`Full ms3 <mz1>@cid... <mz2>@...`), and mzML `<precursorList>` hierarchies.
   - Normalizes `prec_mz` to the intact $\text{MS}^1$ lipid precursor $m/z_1$, records the isolated $\text{MS}^2$ product ion $m/z_2$ (`MS3_MZ=<mz2>`), trims $\text{MS}^3$ peaks above $m/z_2 - \text{ms2\_mztrim}$, and links paired $\text{MS}^3$ scans to their parent $\text{MS}^2$ feature (`prec_uid`) while also supporting standalone $\text{MS}^3$ runs without a companion $\text{MS}^2$ scan.
   - Identifies the isolated $\text{MS}^2$ intermediate (`match_ms2_intermediate`) and maps it to the exact retained acyl chains (`retained_positions`): single-chain ions (`[FA - H]-`, `[LPL + H]+`, `[LPL + Na]+`, `[cLPA - H]-`, `[MAG - H2O + H]+`, `[RCO]+`), two-chain DAG-like ions (`[M+NH4 - NH3 - R_kCOOH]+` / `[DAG - OH]+`, `[M+Na - R_kCOOH]+`, `[M+Na - R_kCOONa]+`, `[M+H - R_kCOOH]+`), and headgroup-loss 1,3-dioxolane ions (`[PL + Na - headgroup]+`, `[PL + H - headgroup]+`).
2. **Stage-2 `CID > CID` (TriP-MS3) acyl-chain resolution (`src/stage2.rs`, `src/ms3.rs`)**:
   - Implements **TriP-MS3** (Cabruja et al., *Anal. Chim. Acta* 2021, 1184:339023; PMC8502232): `simulate_ms3_cid_fragments` predicts second-generation acylium (`[RCO]+`, `[RCO - H2O]+`), monoacylglycerol (`[MAG - H2O + H]+` / `[RCO + C3H6O2]+`, `[RCO + C3H4O]+`), neutral fatty-acid/ketene loss, and `[FA - H]-` fragments exclusively from the chains retained in the isolated $\text{MS}^2$ intermediate.
   - Transition-specific fragments (`ms3:<mz2>:<label>`) are passed into `stage2_chain::assess`, resolving individual fatty acyl chains of triacylglycerols and glycerophospholipids (`s2_resolvability = yes`).
3. **Stage-3 `CID > UVPD`, `CID > EAD`, and `CID > OzID` single-chain localization & $\omega$-degeneracy breaking (`src/ms3.rs`)**:
   - `resolve_stage3_ms3` runs the configured Stage-3 engine (`ead1`, `ead2`, `ead3`, `uvpd`, `uvpd2`, `ozid`, `oad`, `oad2`, `had`, `pb`, `epox`) on a single-chain proxy for each isolated chain (`localize_single_chain_on_spectrum`) and subtracts matched single-chain neutral losses from sibling chains on multi-chain $\text{MS}^2/\text{MS}^3$ spectra (`localize_single_chain_with_subtraction`).
   - Breaks cross-chain $\omega$-degeneracy that is indistinguishable in $\text{MS}^2$ alone (e.g., resolving `PC 16:1(7)_18:1(11)` from `PC 16:1(9)_18:1(9)` when $\text{MS}^3$ isolates `[LPC 16:1 + H]+` at $m/z\ 494.3241$) and supports `ead3` *cis* (`Z`) / *trans* (`E`) inference on the isolated chain.
4. **Blanksby `CID > OzID` 1,3-dioxolane *sn*-1 / *sn*-2 regioisomer resolution (`src/ms3.rs`, `src/stage2.rs`)**:
   - Implements the headgroup-loss cyclic ketene-acetal (1,3-dioxolane) $\text{MS}^3$ OzID pathway (Brown et al., *Anal. Chem.* 2011; Pham et al., *Anal. Chem.* 2014; Poad et al., *Anal. Chem.* 2018): ozonolysis of the exocyclic $sn-2$ $\text{C}_1=\text{C}_2$ bond on `[PL + Na - headgroup]+` (e.g., `[PC + Na - 183.0660]+` at $m/z\ 599.5010$) yields the $sn-1$-diagnostic carbonate-aldehyde (`[C_{c1+4}H_{2c1+4-2d1}O_{5+ox1}Na]+`, e.g., $m/z\ 379.2455$ for $sn-1 = 16:0$) and Criegee (`+15.9949 Da`, $m/z\ 395.2404$) pair (`dioxolane_sn1_ozid_pair`), resolving $sn-1/sn-2$ regioisomers (`_` $\to$ `/`) alongside native acyl $\text{C}=\text{C}$ positions.

---

## v1.1.18

### mzML & mzTab-M 2.0 I/O, 4D CCS modeling, Paternò–Büchi (`pb`) & Epoxidation (`epox`), Cardiolipin MS2 scoring, MS1 `M+2`/ISF deconvolution, and CPU/GPU Stage-3 acceleration

- **Direct `.mzML` / `.mzML.gz` input and HUPO-PSI `mzTab-M 2.0` export (`src/mzml.rs`, `src/mztab.rs`)**:
  - Native streaming `.mzML` and `.mzML.gz` parser decoding 32-bit and 64-bit IEEE-754 little-endian binary arrays (`MS:1000521`, `MS:1000523`) with or without zlib compression (`MS:1000574`), extracting MS level (`MS:1000511`), scan polarity (`MS:1000129`/`MS:1000130`), retention time in seconds or minutes (`MS:1000016`), ion-mobility drift time / $1/K_0$ / CCS (`MS:1002476`, `MS:1002815`, `MS:1002954`), and precursor isolation metadata (`MS:1000744`).
  - Automatic `annotation.mztab` export conforming to the HUPO-PSI `mzTab-M 2.0.0-M` specification (`MTD`, `SMF`, `SML`, and `SME` tables with Shorthand2020 `idlevel` $\to$ MSI confidence mapping, SMILES/CXSMILES, theoretical/experimental neutral mass, adducts, and matched diagnostic fragment evidence).
- **4D Ion-Mobility Collision Cross Section (`CCS`) engine (`src/ccs.rs`, `src/config.rs`)**:
  - Mason–Schamp calibration from drift time ($\text{ms}$) or reduced mobility $1/K_0$ ($\text{V}\cdot\text{s/cm}^2$), class- and adduct-specific power-law $\text{CCS}_{\text{pred}}(m/z, \text{class}, \text{adduct}, \Sigma\text{db}, \Sigma\text{ox})$ with double-bond compaction ($-0.85\ \text{Å}^2/\text{db}$) and oxidation shift ($+2.1\ \text{Å}^2/\text{O}$), and configurable `WORKFLOW.ccs: true` / `PARAM.ccs_tol_pct` filtering and scoring.
- **Stage-3 Paternò–Büchi (`pb`) and Epoxidation (`epox`) engines (`src/stage3_pb.rs`, `src/config.rs`)**:
  - Supports `WORKFLOW.stage3: pb` (with `PARAM.s3_pb_reagent: acetone | 2-acetylpyridine | benzophenone`) and `WORKFLOW.stage3: epox` (mCPBA / Paternò epoxidation), predicting `[2+2]` oxetane retro-cleavage aldehyde/alkene pairs ($\Delta m = 26.0157\text{ Da}$ for acetone PB) and $+15.9949\text{ Da}$ oxirane ring-cleavage aldehyde/olefin pairs across 1-, 2-, and 3-chain lipids.
- **Cardiolipin (`CL`, `MLCL`, `DLCL`) 4-chain MS2 scoring & hierarchical pruning (`src/fragments.rs`, `src/stage2_qc.rs`, `src/stage2.rs`)**:
  - Full `[M-2H]2-` and `[M-H]-` carboxylate `[RCOO]-`, ketene/FA neutral-loss (`[M-2H-FA]2-`, `[M-2H-Ketene]2-`), and phosphatidic acid (`[PA-H]-`, `[LPA-H2O-H]-`) fragment simulation, paired with $O(N_{\text{FA}}^2)$ hierarchical pair pruning prior to 4-tuple assembly.
- **MS1 Type-II `M+2` isotopologue & in-source fragmentation (`ISF`) deconvolution (`src/stage1.rs`)**:
  - `deconvolve_ms1_isotopologues_and_isf` computes theoretical $^{13}\text{C}_2$ `M+2` envelopes for co-eluting $\Delta\text{db} = +1$ precursors (`+2.01565 Da`, $\Delta\text{RT} \le 0.15\text{ min}$) and flags co-eluting in-source fragments (`LPC` $\leftarrow$ `PC`, `DG` $\leftarrow$ `TG`, `Cer` $\leftarrow$ `HexCer`/`SM` within $\Delta\text{RT} \le 0.05\text{ min}$).
- **Unified Stage-3 combinatorial solver, exact score factorization, and GPU/SIMD kernels (`src/stage3.rs`, `src/gpu.rs`, `src/peakmatch.rs`)**:
  - Consolidated `src/stage3.rs` driver across all 10 Stage-3 engines with exact per-chain additive score factorization (`factorized_top_k_and_partition`, computing the exact Boltzmann partition function $Z = \prod_k \sum_{v_k} \exp(s_k(v_k)/\tau)$ in $O(\sum_k |V_k|)$), admissible A* branch-and-bound (`branch_and_bound_multi_chain`), and `infer_db_geometry_ze` vinylic multiplet *cis* (`Z`) / *trans* (`E`) inference in `ead1` and `uvpd2`.
  - Compiled-in GPU / wide-SIMD batch scoring (`src/gpu.rs`, `PARAM.gpu: auto | true | false`) with embedded WGSL compute kernel (`STAGE3_BATCH_WGSL`) and `[f32; 8]` wide-SIMD execution.
  - 1D Monge dynamic programming and $O(1)$ `0.01 Da` `SpectrumGrid` lookup in `src/peakmatch.rs` (`match_peaks`), eliminating per-candidate bipartite graph allocations and heap sorting.
- **Joint Stage 2 + Stage 3 Bayesian posterior, portable HYDRA JSON models, branched-chain SMILES, and WebGL dashboard (`src/output.rs`, `src/rt_hydra.rs`, `src/smiles/forward.rs`, `src/assets/dashboard.js`)**:
  - `apply_joint_stage2_stage3_posterior` combines Stage-2 (`s2_prob`) and Stage-3 (`s3_prob`) evidence over shared `prec_uid` candidates.
  - Portable JSON model export/import (`HydraModelSnapshot::to_json_str` / `from_json_str`), $O(N \log M)$ Fenwick-tree `order_violations`, and stack-allocated `[f64; 39]` descriptors in `src/rt_hydra.rs`.
  - Branched-chain `iso-` ($\omega-2$ methyl) and `anteiso-` ($\omega-3$ methyl) acyl SMILES generation (`src/smiles/forward.rs`, `src/nomenclature.rs`).
  - Automatic Plotly `scattergl` WebGL rendering for large ($>2{,}000$ point) chromatogram and Kendrick mass-defect plots in `src/assets/dashboard.js`.

---

## v1.1.17

### Calibrated `s2_prob` posterior and 22 core, Stage-2, Stage-3, SMILES/CXSMILES, RT, LDQ, and dashboard bug fixes

- **Calibrated Stage-2 posterior column (`s2_prob`, `src/output.rs`, `src/stage2_select.rs`)**:
  - `s2_score` preserves the raw Stage-2 `hybrid_score` in $[0, 1]$, while the new `s2_prob` column reports the null-anchored (`0.08`) temperature-scaled softmax posterior probability across competing Stage-2 candidates.
- **Core mass, adduct, and chain-library fixes (`src/formula.rs`, `src/fragments.rs`, `src/lipid_def.rs`, `data/lipids_definition.json`)**:
  - Fixed formate/acetate neutral-loss precursor mass (`prec_mz - mass(HCOOH)` for `[M+HCOO]-`, `prec_mz - mass(CH3COOH)` for `[M+CH3COO]-` / `[M+Ac-H]-`) in `src/fragments.rs`.
  - Fixed `MGDG` `db_disp` (`1` $\to$ `0`) in `data/lipids_definition.json` so saturated `MGDG` species do not emit an impossible $-2\text{H}$ headgroup formula.
  - Divided multi-charged precursor $m/z$ by $|z|$ (`CL [M-2H]2-`, $z = -2$) in `src/stage1.rs` and `src/stage2.rs`.
  - Propagated deuterium label counts (`;dN`) into `ChainEntry` (`src/lipid_def.rs`) and `chain_element_counts` (`src/fragments.rs`) so deuterated internal standards (`PC 15:0_18:1;d7`) produce exact Stage-2 and Stage-3 fragment masses.
- **Stage-2 & Stage-3 localization and stereochemistry fixes (`src/stage2.rs`, `src/stage3_*.rs`, `src/stage3_confidence.rs`, `src/smiles/`)**:
  - Retained zero-hit Stage-2 candidates alongside matched rivals so `stage2_select` computes honest relative posteriors (`src/stage2.rs`).
  - Updated `position_marginals` to accumulate probability mass across the union of double-bond and modification bitmasks rather than attributing joint probability separately to each site (`src/stage3_confidence.rs`).
  - Added `exclusive_fragments_ppm` to prevent adjacent candidate fragments within `ms2_tol_ppm` from falsely canceling each other as non-exclusive (`src/stage3_confidence.rs`).
  - Scoped `oad2` `idlevel = 4` candidate aggregation to each parent Stage-2 species (`src/stage3_oad2.rs`).
  - Recomputed `smiles` via `smiles::name2smiles` whenever Stage 3 upgrades or aggregates a lipid identity (`src/stage3_*.rs`).
  - Fixed CXSMILES stereobond `/` and `\` placement across conjugated/methylene-interrupted polyenes, partial stereochemical assignments (`18:2(9Z,12)`), sphingoid $\Delta^3$/$\Delta^4$ double bonds, and base-26 polymer `Sg:n` variable indices (`src/smiles/forward.rs`, `src/smiles/reverse.rs`).
- **MGF, RT, LDQ, and HTML dashboard fixes (`src/mgf.rs`, `src/rt.rs`, `src/rt_liri.rs`, `src/ldq.rs`, `src/dashboard.rs`, `src/assets/dashboard.js`)**:
  - Exempted deuterated internal standards (`;dN`) from `remove_d` de-isotoping (`src/mgf.rs`).
  - Used non-anchor features for RT calibration residuals and computed exact leave-one-out (`LOO`) residuals in `rt_liri` (`src/rt.rs`, `src/rt_liri.rs`).
  - Fixed LDQ `L3.5` (checking matched Stage-3 fragment count), `L3.2` (dynamic `rt_range` tolerance), and `L1.4` (`is_ok` gate) scoring (`src/ldq.rs`).
  - Escaped `</script>` sequences in embedded dashboard JSON, fixed RDKit fallback rendering, and preserved numeric sorting on formatted table columns (`src/dashboard.rs`, `src/assets/dashboard.js`).

---

## v1.1.10

### EAD3 tentative *cis* (`Z`) / *trans* (`E`) double-bond stereochemical inference and conclusiveness gating

`WORKFLOW.stage3: ead3` (`src/stage3_ead3.rs`, `src/nomenclature.rs`) now performs a two-step hierarchical annotation:

1. **Regioisomer (`Δ`) localization with allylic satellite consistency cap**: localizes double-bond positions `db_pos` via the whole-chain QC allylic V-shape profile, capping unoxidized allylic `-H`/`+H` satellite credit at `1.25 × homo_scaled` (`build_fast_ead_variants`) so mobile-proton closed-shell neutral alkane losses (e.g., `-C8H18` at $m/z\ 630.413$ in protonated `PE 18:1/18:1`) cannot mimic displaced allylic cleavages.
2. **Post-localization `Z`/`E` stereochemical inference (`infer_chain_db_geometry`)**: for each localized double bond $d$, inspects the flanking vinylic cleavage multiplets on the headgroup side ($k_{\text{head}} = d - 1$, $\text{C}_{d-1}\text{–C}_d$, where *trans* `E` strongly enhances `+H` relative to `0•` and `-H`) and on the methyl side ($k_{\text{methyl}} = d + 1$, $\text{C}_{d+1}\text{–C}_{d+2}$, where *trans* `E` inverts `-H / 0• > 1`).
3. **Per-bond conclusiveness gating (`Option<char>`)**: returns `Some('Z')` or `Some('E')` (emitting `18:1(9Z)` / `18:1(9E)` and `/C=C\` / `/C=C/` in SMILES) only when flanking vinylic multiplets pass five physical conclusiveness gates; returns `None` (withholding the `Z`/`E` suffix to emit bare `18:1(9)` or partial stereochemistry such as `PE 18:0/18:2(9Z,12)` and `PC 16:0/20:4(5Z,8,11,14Z)`) whenever a bond is bis-allylic masked in interior PUFAs, below the `15 cts` vinylic `0•` SNR floor, missing its H-transfer satellite, affected by heteroacyl saturated co-chain overlap on `C{d-1}–C{d}(-H)`, or discordant between sides.
4. **Validation**: achieves **40 / 40 (100.0%)** `9Z` vs. `9E` accuracy across `PC 18:1/18:1` and `PE 18:1/18:1` at $10\text{ eV}$ and $12\text{ eV}$ KE (`dev/benchmarks/benchmark10`), and **57 / 57 (100.0%) `Z` (*cis*)** with **0% false *trans* (`E`)** on conclusive bonds across 397 `idlevel = 4` features (881 localized `C=C` bonds) in untargeted mouse liver LC-EAD-MS/MS (`testdata/liver-ead-gt`).

---

## v1.1.7

### Quantum-chemistry-based Stage-2 simulation engines (`WORKFLOW.stage2`: `False`, `legacy`, `qc-cid`, `qc-ead`) and legacy Stage-2 fixes

`WORKFLOW.stage2` selects the MS2 fragment simulator used by Stage 2 when `WORKFLOW.lipidoracle: True`:

- **`legacy` (or `True`, default)**: empirical rule-based Stage-2 headgroup (`data/diag_cid_hg.json`) and acyl/alkyl/sphingoid cleavage simulator, now with 5 chemistry fixes:
  1. Ether-linked `PE`/`PS` (`O-`/`P-`) no longer emit acylium (`[RC=O]+`) or `[RC=O-H2O]+` ions from alkyl/alkenyl chains (`!has_ether` gate).
  2. `deduplicate_fragments()` sums weights of coincident fragments from identical chains in symmetric `TG`/`DG` species (conserving reaction-channel degeneracy).
  3. `SM`, `HexCer`, `Hex2Cer`, and `LacCer [M+H]+` include sphingoid dehydration ions (`[Sph+H-H2O]+`, `[Sph+H-2H2O]+`) and `SM [M+H]+` amide ketene loss (`[M+H-Ketene(FA)]+`).
  4. `PC [M+Na]+` includes sodiated ketene loss (`[M+Na-Ketene(FA)]+`).
  5. Negative-mode `FA [M-H]-` (`[M-H-H2O]-`, `[M-H-CO2]-`) and `[M+Ac-H]-` / `[M+CH3COO]-` (`PC`, `LPC`, `SM`, `Cer`, `HexCer`, `Hex2Cer`, `LacCer`) headgroup and acyl/sphingoid rules are supported.
- **`qc-cid`**: first-principles RRKM/TS-2D QC-CID Stage-2 simulator ($E^* = 46\text{ kcal/mol}$, $s_{\text{eff}} = 8.5$), filtering high-barrier ($>50\text{ kcal/mol}$) headgroup artifacts and adding `TG`/`DG [M+Na]+` $\text{Na}^+$-retained `[M+Na-RCOOH]+` ions, `PE`/`PS [M+H]+` ketene losses, `PC [M+H]+` minor *sn*-1 ketene/FA losses, and PUFA ($\text{db} \ge 4$) retro-ene decarboxylation `[RCOO-CO2]-` anions.
- **`qc-ead`**: first-principles 10–20 eV QC-EAD Stage-2 simulator, extending `qc-cid` thermal channels with EAD electronic/radical headgroup and glycerol-backbone diagnostics (`PC`/`LPC [M+H]+` `GPC+H-CH3OH` $m/z\ 226.0839$ and `GPC+H` $m/z\ 258.1101$, `SM [M+H]+` C2–C3 phosphocholine cleavages $m/z\ 225.0999 / 253.0948$, homolytic ester C–O acyloxyl radical loss `[M+Adduct-RCOO•]+`, Baba's regioisomeric *sn*-1 glycerol C1–C2 radical loss `[M+Adduct-R1COOCH2•]+`, and sphingoid C2–C3 backbone ions).
- **`False`**: skips Stage 2 and reports Stage-1 accurate-mass annotations only.

---

### UVPD2: Whole-chain quantum-chemistry multi-wavelength UVPD engine (`193`, `213` [default], `266`, `355 nm`)

`WORKFLOW.stage3` now accepts **`uvpd2`** (and wavelength shorthands `uvpd193`,
`uvpd213`, `uvpd266`, `uvpd355`), backed by `src/stage3_uvpd2.rs` and
`PARAM.s3_uvpd_wavelength_nm: 213.0` (`193`, `213` [default], `266`, and `355 nm`).

- **Wavelength-selective chromophore physics**: models $\pi \to \pi^*$ and
  $n \to \sigma^* / n \to \pi^*$ absorption cross-sections $\sigma(\lambda)$ across
  isolated alkenes, bis-allylic PUFAs, conjugated dienes ($\Delta p = 2$),
  conjugated enones, and divinyl-carbinols, while suppressing the high-BDE
  central $C(sp^2)-C(sp^2)$ single bond inside conjugated dienes.
- **Oxidized (`-OH`, `=O`) + unoxidized (`C=C`) acyl-chain localization**:
  unlike baseline `uvpd` (which skips `;O` chains), `uvpd2` enumerates and
  localizes joint `C=C`, `-OH`, and `=O` positions using capto-dative
  $\alpha$-OH and Norrish Type I/II $\alpha$-ketone photolysis.
- **Full technical writeup**: see [`dev/uvpd2.md`](dev/uvpd2.md).

---

### Formate adducts `[M+HCOO]-` for PC, LPC, SM, PE, LPE, Cer, HexCer

All PC/LPC/SM/Cer/HexCer classes (incl. ether/plasmalogen variants) now consider
`[M+HCOO]-` as the primary negative adduct; PE/LPE list it as a minor channel
(score 0.5, rarity 1). New MS/MS profiles in `data/diag_cid_hg.json`:
SM ([M-CH3]-, m/z 168, PO3-), LPE, Cer and HexCer (loss of HCOOH, then H2O,
CH2O or hexose). The PE formate profile now loses HCOOH instead of the PC-only
methyl formate. Fixes: PE formate chain fragments were 1.008 Da off; SM and
HexCer no longer predict bogus [RCOO]- ions from amide/sphingoid chains in
negative mode (HexCer uses the Cer chain rule).

### Stage-2 evidence gate: `s2_min_matched_rel`

A stage-2 candidate is now discarded unless its most intense matched peak is at
least `PARAM.s2_min_matched_rel` (default `0.01`) of the spectrum's base peak.
The hybrid score is mostly the fraction of *predicted* fragments matched, so a
single noise peak could previously carry a one-fragment prediction (e.g. DG 7:0_7:0
matched to a peak at 0.16% of the base peak). `0` disables the gate. The shipped
`data/lipidoracle.yaml` also sets `ms2_noise_prc` back to 0.3.

On `testdata/cid` this removes 16% of idlevel-2 features; stage-3 benchmarks and
the Martinez benchmark are unchanged.

---


## v1.0.264

### The reported ID level follows the reported name

`idlevel` now describes what the reported name claims, and `stage` describes
which stage derived it. The two used to be the same number, which made the
species-level collapses report more specificity than their names carried:

- `s2_compress_undefined_chains_to_species` (headgroup-only evidence) and
  `S2_unresolvable_chains_to_species` (the resolvability audit found no
  exclusive fragment) rewrite the name to the sum composition. Those rows are
  now `idlevel 1` instead of 2, with `stage` still 2.
- `s2_unresolvable_sn_to_unknown` is unaffected: the chain composition is
  still claimed, so the row stays at `idlevel 2`.

The audit verdict (`s2_resolvability`, `diag/s2_chain_resolvability.csv`) is
written whichever way the options are set, so what changes is the reported
level, never the measurement.

Internally, every decision that means "this spectrum was identified from its
MS2 data" (MS1 fallback suppression, RT training and protection, stage-3
parent admission) now keys on `stage`, so runs that collapse names behave
exactly as before apart from the reported level.

### Confidence tails and resolvability diagnostics are byte-reproducible

Two outputs depended on thread scheduling and hash order, so the same input and
config produced different bytes from run to run (found on liver-ead;
`dev/benchmarks/adduct_fragment_audit.md` has the measurements):

- The idlevel-4 confidence tail (`FA 20:3 [C=C: Δ3 65%, Δ6 65%, ...]`) is built
  from per-position marginals summed over a `HashMap` of position-tuples. Rust
  seeds that hasher per process, so the same f64s were added in a different
  order, and a last-bit difference is enough to swap two entries that print the
  same percentage. Every aggregating engine (ead1, ead2, ead3, had, uvpd) now
  sorts the tuple map before anything is summed over it, and the renderer orders
  printed entries on the printed percentage, ties falling to position number.
- `diag/s3_resolvability.csv` was written in worker-completion order. It is now
  sorted by `spec_uid` and then by its rendered cells -- `spec_uid` alone is not
  unique, because one parent spectrum contributes a row per candidate name.

Nothing asserted changes: idlevel-1/2/3 rows, idlevel-4 structural names and the
idlevel counts are identical across runs both before and after. What changes is
that `annotation.csv` and the diagnostic are now byte-identical across runs,
which is what makes a version-to-version diff readable.
`dev/check_run_reproducibility.sh` runs the check.

### The unresolvable-chain collapse is off by default

`S2_unresolvable_chains_to_species: True` rewrites an arrangement to its sum
composition when the resolvability audit finds no exclusive fragment separating
it from its best rival. The audit is right that the split is not proven, but the
withheld split is generally the correct one: on light-ead the chain assignment
was right in 58 further spectra that the collapse discarded, and stage 3, given
an unresolved composition instead of those chains, asserted nothing further
(`dev/benchmarks/benchmark2/README.md`, §5.3 and Tables 1.1-1.2). The shipped
`data/lipidoracle.yaml` therefore sets it `False`.

The default now reports the arrangement at `idlevel 2` with the *sn* claim
dropped (`s2_unresolvable_sn_to_unknown: True`), and the option remains
available for runs that must not name a split the data do not prove. Nothing
else changes: the verdict still lands in `s2_resolvability` and
`diag/s2_chain_resolvability.csv`, so the abstention stays visible and
measurable. The internal default in `src/config.rs` was already `false`; this
aligns the shipped YAML with it.

## v1.0.243

Stage 3's scoring and selection are now harmonized across all five acyl-chain
engines (EAD1, EAD2, OAD, UVPD, OzID). Two things change what a run produces
if it isn't already on the shipped defaults.

### 1. `score_s3` reports the actual posterior probability

Under the default `s3_selection: posterior`, `score_s3` used to be the old
per-spectrum log/MAD rescale: the top candidate was always pinned to exactly
`1.0`, and every candidate at or below a robust floor clamped flat to `0.0`,
regardless of how much evidence actually separated them. That column now
carries the candidate's posterior probability directly — the same quantity
`s3_post_credible_level`, `s3_post_odds_floor`, and `s3_post_min_mass` are
defined against. A decisive call now reads `0.98`; a three-way tie reads
`0.34`, `0.33`, `0.33` — instead of `1.0`, `1.0`, `1.0` for all three.

Emitted rows sum to the credible mass, not to `1`, since only the credible
set (plus a few context rows) gets written; mass pruned by the odds floor
stays visibly absent rather than being redistributed onto the survivors.
Because probabilities span many orders of magnitude, the column is now
formatted adaptively (up to six decimals, or scientific notation below
`1e-4`) instead of a fixed three decimals, which used to flatten a
meaningful fraction of idlevel-3 rows to an indistinguishable `0.000`.

The old rescale behavior is unchanged under `s3_selection: legacy`.

### 2. `s3_intensity_scaling` and `s3_score_rescaling` now apply to every engine

Both keys used to be inconsistent across engines:

- **`s3_intensity_scaling`** was read by EAD2 only; EAD1 and OAD silently
  hardcoded `sqrt` regardless of the setting. It now applies uniformly to
  EAD1, EAD2, OAD, and UVPD (OzID has no intensity-weighted score term to
  scale). EAD1's own fitted value is `sqrt`, but the shared default is
  `none` — set `s3_intensity_scaling: 'sqrt'` explicitly if you were relying
  on EAD1's old built-in behavior.
- **`s3_score_rescaling`** used to run unconditionally, even under
  `posterior` selection where its output was immediately discarded, and
  only on EAD1, EAD2, and OAD; UVPD and OzID ignored it entirely. It is now
  confined to `s3_selection: legacy` and applies to all five engines, and
  its default changed from `'mad'` to `'none'` — matching the Python
  reference's own unnormalized output. This only affects `legacy`
  selection; `posterior`, the default, was already unaffected by this key.

Both keys still accept the same values as before; only what they apply to,
and what happens when neither is set, has changed.

Nothing needs to be rewritten to upgrade for most users: `s3_selection:
posterior` is already the default, and idlevel-4 names are unchanged (a
softmax is monotone in the raw score, so ranking and selection are
unaffected). Only EAD1 users depending on its old implicit `sqrt` intensity
weighting, or anyone running `s3_selection: legacy` with a non-default
`s3_score_rescaling`, need to check their config.

## v1.0.195

### OAD and OzID stage-3 engines

LipidOracle can now localise acyl-chain double bonds from OAD and OzID spectra
in addition to EAD and UVPD.

- **OAD** implements the MS-DIAL `PCOadSpectrumGenerator` and common acyl OAD
  rules for unoxidised diacyl PC `[M+H]+` spectra. OAD02 and OAD15 are required
  anchors; the remaining OAD ions provide intensity-weighted ranking evidence.
  Unsupported classes, adducts, oxidised lipids, ether chains, and sphingoid
  bases fail closed.
- **OzID** matches formula-aware aldehyde/Criegee product pairs and supports
  the validated PC/PE `[M+H]+`, PI `[M+Na]+`, and DG/TG `[M+NH4]+` profiles.
  Complete diagnostic pairs drive localisation, with methyl-end notation and
  the PUFA double-bond-index correction handled automatically.
- Both engines use the shared posterior candidate selection and report their
  localisation uncertainty in the stage-3 diagnostics. They are selected with
  `WORKFLOW.stage3: oad` or `WORKFLOW.stage3: ozid`.

## v1.0.180

### 1. First implementation of Lipid Data Quality Scoring

The LDQ implements the scoring proposed by Hofmann et al. (*J Lipid Res.* 2025; 66(8):100817).
Scores are reported in the `ldq_*` columns.

## v1.0.173

Three changes matter to anyone reading LipidOracle output: names now follow
Shorthand 2020 exactly, the CXSMILES encoding of structural ambiguity was
repaired, and positional candidates are retained by posterior mass rather than
by a score ratio.

Nothing needs to be rewritten to upgrade. Every renamed parameter and every
legacy name spelling is still accepted, so existing `lipidoracle.yaml` files and
existing custom libraries load unchanged.

---

### 1. Shorthand 2020 nomenclature

The canonical `name` column is now a strict **Shorthand2020** name as defined by
Liebisch et al. (*J Lipid Res.* 2020;61(12):1539–1555).

- **Positional modifiers moved in front of the abbreviation**: `;11OH` and
  `;5oxo`, not the legacy `;OH(11)` / `;oxo(5)`.
- **Legacy spellings are normalised at every input boundary.** `;OH(11)`,
  `;hydroxy(11)`, `;oxo(5)`, `;ep(5)` and `;cyc(3)` all convert on load, so
  older libraries and project files keep working.
- **Full Table 1A coverage** — hydroxyl, ketone, methyl, ethyl, methoxy,
  hydroperoxy, amino, thiol, nitrile, nitro, extra carboxyl, phosphate,
  sulfate, halogens — plus Table 1B rings (`;5Ep`, `;[11-13cy3:0]`).
- **Names that cannot be read unambiguously are refused rather than guessed at.**
  A group on C1 of an acyl chain names the linkage, not a substituent. A
  localised group combined with unlocalised double bonds (`FA 18:2;5OH`) never
  says how the bonds divide across the split, so it returns nothing; give the
  positions and it resolves.

At idlevel 4, localisation confidence is appended to the name as a bracketed
tail rather than forced into the name body:

```
FA 20:4;OH [DB sn1: Δ5 100%, Δ8 100%, Δ12 100%, Δ14 50%, Δ15 50%; OH sn1: 11 100%]
```

The hydroxyl position lives in the tail because writing it into the body
(`FA 20:4;11OH`) would make the name unrepresentable — a group positioned
mid-chain alongside unlocalised bonds does not say how those bonds divide around
it.

### 2. CXSMILES support fixed

Extended CXSMILES is the canonical structure output, and its encoding of
ambiguity was reworked and validated against **CDK**, the reference
implementation for this format.

**Removed:**

- **`ctu:` blocks.** `ctu:` is a ChemAxon *query* feature meaning "match either
  configuration", intended for substructure search. Most toolkits already treat
  a bare `C=C` that way. Emitting it turned every partially determined structure
  into a query without adding any information. A double bond of undetermined
  geometry is now simply written `C=C`.
- **`f:` component groups and `RG:` R-groups** for unresolved sn-position. Both
  were unreadable to some common tooling, and the `RG:` form could not coexist
  with `Sg:` at all — CDK rejects a nested CXSMILES block inside an R-group
  definition, so a name carrying both kinds of ambiguity had to abandon one. An
  R-group also stated the wrong cardinality: read ordinarily it admits
  `PC 16:0/16:0` as well, and 27 assignments for a TG where the name allows 6.

**In their place**, an unresolved sn-assignment is carried by `$snN$` atom
labels on a **complete, connected molecule**, plus a `swappable(sn1,sn2)` token:

```
PC 16:0_18:1(9)
↓
C(COP(=O)([O-])OCC[N+](C)(C)C)(OC(=O)CCCCCCCC=CCCCCCCCC)COC(=O)CCCCCCCCCCCCCCC
|$;;;;;;;;;;;;;sn2;;;;;;;;;;;;;;;;;;;;;sn1$| swappable(sn1,sn2)
```

Every toolkit reads the structure, and the different kinds of ambiguity now
compose freely on the same molecule.

**Also corrected:** the position-variation (`m:`) block now points at a dummy
atom, as the format requires. An unlocalised hydroxyl is written `*O` — the `*`
takes the variable bond, the `O` is the group it carries. CDK silently ignores
an `m:` block pointing anywhere else, and other toolkits reject the string
outright.

**Confidence in the trailer.** Idlevel-4 percentages ride along as
`dbPos(...)` / `mPos(...)` tokens anchored to the same labels, so a name
converts to CXSMILES and back with its percentages intact:

```
FA 18:2 [DB sn1: Δ9 92%, Δ12 88%]
↓
OC(=O)CC=CC=CC |$;sn1$,Sg:n:3:a:ht,Sg:n:5:b:ht,Sg:n:8:c:ht|
constrain(a+b+c=14);dbPos(sn1:9@92,12@88)
```

Note that a **fully determined structure now carries no `|...|` tail at all** —
the presence of a tail is itself the signal that something was left open.

Two caveats if you consume the SMILES column: a renderer that ignores `Sg:`
fails *silently*, drawing a chain many carbons short, so expand before drawing;
and the trailer does not survive a round trip through a toolkit, because
`constrain(...)` and `swappable(...)` live in the title field and get dropped.

### 3. Posterior thresholding for candidate retention

`score_s3` is normalised against each spectrum's own best candidate, so the top
hit always reads 1.0 whether the evidence is overwhelming or absent. There was
no way for the output to say **"this position is not determined"**.

Thresholding on the score *ratio* — the old `ead_chain_cutoff` — inherits that
blindness. Two near-ties and two hundred near-ties both pass, and the number of
survivors says nothing about how well localised the answer is. Measured against
a null of chemically impossible (allene) placements, structures the enumerator
excludes precisely because they cannot occur, **an impossible candidate landed
within 1% of the best real one in 11.4% of features.** No value of the ratio
cutoff separates real from impossible.

The new default, `s3_selection: posterior`, converts raw scores into a
probability distribution with a softmax and keeps the smallest set of candidates
whose probabilities sum to `s3_post_credible_level`. The **size of that set is
the confidence statement**: decisive evidence yields one candidate, an
uninformative spectrum yields many. Positions enter the idlevel-4 name only when
one placement carries at least `s3_post_min_mass`; otherwise the chain is named
at species level and the tail still lists what is known.

The temperature is **fitted, not chosen** — swept against known positions on two
reference sets, where 0.01 maximises discrimination while keeping calibration
error low. Score gaps are taken relative to the top score, so one temperature is
meaningful for both engines despite their raw scores differing by orders of
magnitude.

The trade is coverage against correctness. On a mono-hydroxy reference set with
`ead2`:

| Selection | Positions asserted | Correct |
| --- | ---: | ---: |
| `legacy` (old behaviour) | 84 / 96 | 55 (65%) |
| `posterior` (new default) | 55 / 96 | 40 (73%) |

Set `s3_selection: legacy` to reproduce earlier results.

New diagnostic: `diag/s3_resolvability.csv` carries the posterior over
candidates, the per-position marginals, and the `margin` / `matched_n` columns
behind the idlevel-4 gates. It reports only; it gates nothing.

### 4. EAD engine `ead1` is now intensity-aware

Not headline news, but it changes results more than anything else in this
release.

`ead1`'s score was *matched weight / total predicted weight* — the fraction of
its own ladder that found any peak at all. Because the engine emits three
neutral-loss variants at every bond, that ladder covers nearly every nominal
mass in the window, so roughly 50 of 57 bins matched for **every** hypothesis
alike. On a typical spectrum the entire spread across chemically unrelated
structures was 0.880–0.890: the ranking inside that 1% band was noise, and a
0.99 relative cutoff kept all of it.

The score is now `Σ(weight × √intensity)` over matched peaks, mapped back into
`[0,1]` by the same log/MAD transform `ead2` uses. The Pearson correlation term
is gone, and `s3_min_score` applies after normalisation, where an absolute floor
on a 0–1 scale is meaningful.

| Reference set | Top-1 before | Top-1 after | idlevel-4 asserted | of those, correct |
| --- | ---: | ---: | ---: | ---: |
| `ara-ead` (114 spectra) | 28% | **80%** | 84 / 114 | 98% |
| `light-ead` (163 spectra) | 53% | **75%** | 100 / 163 | 93% |

Two new gates decide whether idlevel 4 claims a position at all, both fitted
against known positions: `s3_min_margin` (0.05) on the relative gap between the
best two candidates, read on the raw scale because normalisation pins the winner
at 1.0 by construction; and `s3_min_matched` (3), because a relative margin can
look decisive when the whole comparison rests on one peak.

The hand-tuned distance-weight array and its ×6 spike at distance 2 were
**kept** — flattening either collapses accuracy to 11–20%, so the published
method's empirical claim about EAD cleavage is load-bearing and correct. Only
its scoring was broken.

### 5. Parameter renames

Every idlevel-3/4 parameter is now prefixed `s3_`. **The old spellings are still
accepted as aliases**, so no config file needs editing.

| Old | New | Note |
| --- | --- | --- |
| `ead_max_unsaturated` | `s3_max_unsaturated` | |
| `ead_max_oxygen` | `s3_max_oxygen` | |
| `ead_max_candidates` | `s3_max_candidates` | |
| `ead_max_output` | `s3_max_output` | |
| `ead_min_score` | `s3_min_score` | now applied after normalisation |
| `ead_intensity_scaling` | `s3_intensity_scaling` | `ead2` only; `ead1` always applies `sqrt` |
| `include_ms1_monochain` | `s3_include_ms1_monochain` | |
| `ead_chain_cutoff` | `s3_legacy_cutoff` | now used only when `s3_selection: legacy` |
| `ead_chain_corr_weight` | `s3_chain_corr_weight` | no longer used by any engine |

The published parameter reference also had drifted from the shipped
`lipidoracle.yaml` and has been corrected: `s3_max_unsaturated` is 6 (documented
as 2), `s3_max_candidates` is 10000 (documented as 30000), and
`s3_legacy_cutoff` is 0.99 (documented as 0.95). These are documentation fixes,
not behaviour changes.

New in this release: `s3_selection`, `s3_post_credible_level`,
`s3_post_min_mass`, `s3_post_temperature`, `s3_min_margin`, `s3_min_matched`,
`s3_null_decoys`.

`WORKFLOW.stage3` now prefers the engine names `ead1` / `ead2` / `uvpd`.
`True`, `v1` and `v2` remain accepted.

---

## Documentation

- [Acyl-chain analysis](https://zamboni-lab.github.io/lipidoracle/stage3.html)
  — the two engines, candidate selection, and every `s3_` parameter.
- [Nomenclature and CXSMILES](https://zamboni-lab.github.io/lipidoracle/nomenclature.html)
  — Shorthand 2020, how ambiguity is encoded, and what the confidence tail means.
- [Parameters](https://zamboni-lab.github.io/lipidoracle/params.html)
  — every setting in `lipidoracle.yaml`.
