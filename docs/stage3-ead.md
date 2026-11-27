# Stage 3 with EAD: within-chain localization

Stage 3 begins only after stages 1 and 2 have produced an eligible lipid assignment. It does **not** repair a missing or weak stage-2 identification. Its role is to evaluate within-chain C=C positions and, with EAD2/EAD3, supported oxygen-site hypotheses and (in `ead3`) post-localization *cis* (`Z`) / *trans* (`E`) double-bond stereochemistry.

![Example positional-candidate summary for an unsaturated fatty acid](img/04_fa_182_sg.png)

## What stage 3 reports

- **ID level 3:** individual positional isomer candidates that remain credible for a feature.
- **ID level 4:** an aggregate, evidence-aware consensus across retained level-3 candidates.

For a lipid initially identified as `PC 16:0_18:1`, level 3 may contain multiple candidates such as `PC 16:0_18:1(9)` and `PC 16:0_18:1(11)` (or, under `ead3` when flanking vinylic multiplets are conclusive, `PC 16:0_18:1(9Z)` vs. `PC 16:0_18:1(9E)`). Level 4 names a position only when the configured assertion rule is met; otherwise it preserves the unlocalized chain and reports the evidence distribution in the confidence tail.

## Select an EAD engine

```yaml
WORKFLOW:
  stage3: ead1       # or ead2 / ead3
```

| Engine | Use when | Scope |
| --- | --- | --- |
| `ead1` | The data are EAD-style chain-cleavage spectra and lipids are unoxidized. | Heuristic chain ladder for C=C position candidates. Oxidized species are skipped. |
| `ead2` | The data are EAD-style chain-cleavage spectra and oxygenated lipids may be present. | Exact-formula cleavage model for C=C, hydroxyl, and ketone hypotheses. |
| `ead3` | The data are EAD-style chain-cleavage spectra, oxygenated lipids may be present, and you want whole-chain quantum-chemistry radical evaluation plus tentative post-localization *cis* (`Z`) / *trans* (`E`) double-bond stereochemical inference. | Whole-chain QC radical localization (allylic/bis-allylic V-shape, capto-dative hydroxy-pentadienyl, vinylic $\sigma$-radical barrier, $\alpha$-oxo, and Gasteiger–Marsili carboxyl inductive damping) followed by per-bond vinylic multiplet $E/Z$ assignment (`infer_chain_db_geometry`). |

Use `ead2` (or `ead3`) for supported oxidized lipids. Do not use any EAD engine for an OAD, OzID, or UVPD acquisition merely to obtain a positional result. Those methods have their own engine selection in `WORKFLOW.stage3`. For the provenance, whole-chain QC physics, and *cis*/*trans* vinylic stereochemical model of `ead3`, see `dev/ead3.md` and `dev/benchmarks/benchmark10/README.md`.

## Shared EAD workflow

1. Select stage-2 parents at ID level 2 or above. When `s3_include_ms1_monochain: true`, unsaturated single-acyl level-1 parents such as LPC/LPE can enter after MS1, cleanup, and RT filtering.
2. Parse chain tokens such as `16:0_18:1` or `20:4;O`.
3. Enumerate chemically valid within-chain position hypotheses, including combinations across chains.
4. Predict chain-relative diagnostic fragment losses and match them to observed peaks within `ms2_tolerance`.
5. Score candidates using the selected engine, then select a credible set.
6. Write level-3 candidates and aggregate supported structural aspects into level 4.

Saturated chains deliberately contribute no EAD localization ladder: they have no C=C position to determine. Their chain identity belongs to stage 2, not stage 3.

## Candidate-space controls

```yaml
PARAM:
  s3_include_ms1_monochain: true
  s3_max_unsaturated: 6
  s3_max_oxygen: 2
  s3_max_candidates: 100000
  s3_intensity_scaling: 'none'
```

A `20:4` chain has 1,365 non-adjacent C=C arrangements. A `20:4;O` chain can generate roughly 22,300 valid hydroxyl/ketone hypotheses. If `s3_max_candidates` is smaller than the candidate space, the implementation stride-samples hypotheses before scoring. That can remove the true structure before evidence is evaluated. Treat this as a search-coverage limit, not a low score.

`s3_max_oxygen` is honored by `ead2`, `ead3`, and `uvpd2`. `ead1` has no oxygen model, and baseline `uvpd` skips oxygenated (`;O`) chains entirely rather than modeling oxygen sites. `s3_intensity_scaling` can be `none`, `sqrt` or `light`, `log10`, `ln`, or `log2`; it applies to intensity-weighted engines. Keep the setting fixed when comparing runs.

## EAD1 scoring and assertion

EAD1 uses an empirical CH/CH2/CH3 loss ladder, includes `0`, `-H`, and `+H` variants, and matches predicted and observed peaks one-to-one. Its score is intensity aware: matched-fragment weights are combined with transformed intensity and normalized with a log/MAD-type treatment.

EAD1 requires both of these before placing positions in the level-4 name:

```yaml
PARAM:
  s3_min_margin: 0.0
  s3_min_matched: 2
```

- `s3_min_margin` is the minimum relative gap between the best and second-best raw candidate scores: `(s1 - s2) / s1`.
- `s3_min_matched` is the minimum matched diagnostic-fragment count for the winning candidate.

These gates distinguish a decisive winner from a nominally top candidate supported by a single peak. EAD1's resolvability field is diagnostic and does not gate default output.

## EAD2 scoring and oxygen branches

EAD2 derives fragment mass from the elemental difference between intact and cleaved chain fragments, so headgroup and charge-carrier mass cancel. It enumerates non-adjacent C=C positions and hydroxyl/ketone placements on remaining compatible sp3 carbons. Its bond weights distinguish positions alpha to a functional carbon, one bond from an allylic carbon, and default cleavages.

Predicted fragments are matched independently. One observed peak can support multiple predicted fragments, unlike the EAD1 one-to-one matching rule. The raw score is the weighted sum of matched transformed intensities. EAD2 does not apply EAD1's precursor-minus-5-Da diagnostic trim.

For oxygenated hypotheses, `s3_oxo_rarity_prior` multiplies a candidate score for each asserted ketone. The default `0.85` requires stronger raw fragment support for an oxo branch to defeat an isobaric hydroxyl branch. It is a fitted prior, not direct chemical identification.

![Example oxygenated diacyl-glycerol positional representation](img/07_dg_180_182_oh5_sg.png)

## EAD3 scoring, whole-chain quantum-chemistry radical evaluation, and *cis* (`Z`) / *trans* (`E`) inference

`ead3` (`src/stage3_ead3.rs`) integrates the whole-chain quantum-chemistry
(`lipidoracle-qc`) radical evaluation engine on top of `ead2`'s candidate
enumeration, exact-formula fragment masses, and posterior selection. Instead of
classifying a cleaved bond solely by its immediate endpoint labels, `ead3`
evaluates the incipient head ($\text{C}_1..\text{C}_k^\bullet$) and tail
($^\bullet\text{C}_{k+1}..\text{C}_n$) radicals across the entire chain —
capturing bis-allylic activation, donor-conjugated hydroxy-polyenyl
stabilization (as in 12-HETE), vinylogous 1,3-diene-5-ol/5-one
allylic coupling (`qc-vinylogous-diene-ox`), directional concerted retro-ene /
1,2-H-transfer across conjugated dienyl-vinylic bonds (resolving $\pm 4$-carbon
conjugated diene-ol palindromes in 5-, 12-, and 15-HEPE), two-fragment vicinal 1,2-diol (`qc-vicinal-diol`) and opposite-fragment allyl (`qc-allyl+alpha-OH`) versus conjugated 4c–5e `qc-hydroxy-allyl`, and Gasteiger–Marsili carboxyl inductive suppression. Set it with
`WORKFLOW.stage3: ead3` (see `dev/ead3.md`).

### Post-localization *cis* (`Z`) / *trans* (`E`) stereochemical inference in `ead3`

Once $\text{C=C}$ double-bond positions `db_pos` are localized via the allylic V-shape profile, `ead3` inspects the observed `-H`, `0•` (homolytic), and `+H` fragment intensities at the **two flanking vinylic single bonds** immediately adjacent to each localized double bond $d$ (`infer_chain_db_geometry` in `src/stage3_ead3.rs`, rendered via `render_chain_with_geom` in `src/nomenclature.rs`; Baba et al., *Anal. Chem.* 2016; *J. Lipid Res.* 2018):

1. **Headgroup-side vinylic bond ($k_{\text{head}} = d - 1$, $\text{C}_{d-1}\text{–C}_d$)**: In *cis* (`Z`), homolytic scission (`0•`) strongly dominates `+H`, whereas in *trans* (`E`), the extended alkene promotes $\text{H}^\bullet$ abstraction onto the charge-retaining fragment, more than doubling $I_{d-1}(+\text{H}) / I_{d-1}(0^\bullet)$ ($S_{\text{head}}(d) > 0.58 \implies z_{\text{head}}(d) > 0$).
2. **Methyl-side vinylic bond ($k_{\text{methyl}} = d + 1$, $\text{C}_{d+1}\text{–C}_{d+2}$)**: In *cis* (`Z`), homolytic loss (`0•`) exceeds $\beta\text{-H}$ elimination (`-H`), whereas in *trans* (`E`), conjugated 1,3-diene formation inverts the doublet ($R_{\text{methyl}}(d) = I_{d+1}(-\text{H}) / I_{d+1}(0^\bullet) > 0.95 \implies z_{\text{methyl}}(d) > 0$).
3. **What happens when data is not conclusive (`Option<char>`)**: Stereochemistry is evaluated independently per double bond and returns `Some('Z')`, `Some('E')`, or `None`. Whenever a double bond is structurally masked by bis-allylic overlap (e.g., interior $\Delta^8, \Delta^{11}$ in `20:4(5,8,11,14)`), has low vinylic signal-to-noise ($I(0^\bullet) < 15\text{ cts}$ or an undetected satellite), suffers from heteroacyl saturated co-chain overlap on $\text{C}_{d-1}\text{–C}_d(-\text{H})$ or mobile-proton/sodiated alkane interference on $\text{C}_{d+1}\text{–C}_{d+2}(-\text{H})$, or shows discordant/borderline log-evidence between sides, `infer_chain_db_geometry` returns `None`. `render_chain_with_geom` then withholds the `Z`/`E` suffix for that bond, emitting the bare localized position (`PC 16:0/18:1(9)`) or partial stereochemistry (`PE 18:0/18:2(9Z,12)`, `PC 16:0/20:4(5Z,8,11,14Z)`), and `name2smiles` emits `/C=C\` or `/C=C/` only on conclusive bonds and plain `C=C` on inconclusive bonds.

## UVPD and UVPD2 (193, 213 [default], 266, and 355 nm)

LipidOracle provides two UVPD acyl-chain engines:

- **`uvpd` (`src/stage3_uvpd.rs`)**: models 193/213 nm allylic $\text{C}-\text{C}$
  cleavage around each double bond (`0`, `-H`, `+H` triad, reproducing the
  canonical $24.0000\text{ Da}$ `+H`/`-H` and $26.0157\text{ Da}$ `0`/`0`
  diagnostic pairs) with methyl-terminus `;dN` deuterium shifts on unoxidized chains.
- **`uvpd2` (`src/stage3_uvpd2.rs`)**: whole-chain quantum-chemistry (`lipidoracle-qc`)
  UVPD v2 engine supporting **193, 213 (default), 266, and 355 nm**
  (`PARAM.s3_uvpd_wavelength_nm: 213.0`, or shorthand `WORKFLOW.stage3: uvpd193 | uvpd213 | uvpd266 | uvpd355`).
  `uvpd2` models wavelength-selective $\pi \to \pi^*$ and $n \to \sigma^* / n \to \pi^*$
  chromophore cross-sections across isolated alkenes, bis-allylic PUFAs, conjugated
  dienes/enones, and divinyl-carbinols, suppresses the high-BDE central
  $C(sp^2)-C(sp^2)$ bond inside conjugated dienes, and localizes both unoxidized
  (`C=C`) and oxidized (`-OH`, `=O`) chains via Norrish Type I/II photolysis (see
  `dev/uvpd2.md`).
- **`oad` and `oad2` (`src/stage3_oad.rs`)**: oxygen-attachment dissociation (OAD)
  engines requiring OAD02 and OAD15 anchor ions per double bond (`oad2` adds
  allylic/vinylic/homolytic chain cleavage ladders). Support pinned `PC [M+H]+`,
  `TG [M+NH4]+`, and `SM [M+H]+` profiles plus class-analogy profiles across
  glycerophospholipids (`PE`, `MMPE`, `DMPE`, `PS`, `PT`, `PG`, `BMP`, `PI`, `PA`,
  `PMe`, `PEth`, `PGlc`, `PIM1`, `PIM2`, `CDP-DG`), glycerolipids/glycolipids
  (`DG`, `MGDG`, `DGDG`, `SQDG`, `GlcADG`), betaine lipids (`DGTS`, `DGTA`, `DGCC`),
  and sphingolipids (`Cer`, `CerPE`, `HexCer`, `Hex2Cer`/`LacCer`, `Hex3Cer`,
  `SHexCer`, `IPC`/`PI-Cer`).
- **`had` (`src/stage3_had.rs`)**: hydrogen-attachment dissociation (HAD) engine
  scoring diagnostic aldehyde and alkene pair ions across glycerophospholipids,
  glycerolipids/glycolipids, betaine lipids, sphingolipids, and fatty acyls.
- **`pb` and `epox` (`src/stage3_pb.rs`)**: Paternò–Büchi (`pb`, acetone/2-acetylpyridine/benzophenone $+58.0419\text{ Da}$ / $-26.0157\text{ Da}$ aldehyde/alkene pair) and Epoxidation (`epox`, $+15.9949\text{ Da}$ oxirane cleavage pair) $\text{C}=\text{C}$ localization engines.

## $\text{MS}^3$ single-chain and *sn*-position localization (`CID > UVPD`, `CID > EAD`, `CID > OzID`)

When the input contains `MSLEVEL=3` spectra (`src/ms3.rs`), Stage 3 (`resolve_stage3_ms3`) automatically uses them to resolve single-chain double-bond/oxygen positions and $sn-1/sn-2$ regioisomers:

1. **Single-chain isolation (`CID > UVPD`, `CID > EAD`, `CID > OzID`, `CID > OAD`, `CID > HAD`)**:
   - When $\text{MS}^3$ isolates a single-chain $\text{MS}^2$ product ion (`[LPC + H]+`, `[LPC + Na]+`, `[FA - H]-`, `[cLPA - H]-`, `[MAG - H2O + H]+`, or `[RCO]+`), `localize_single_chain_on_spectrum` runs the selected Stage-3 engine (`ead1`, `ead2`, `ead3`, `uvpd`, `uvpd2`, `ozid`, `oad`, `oad2`, `had`, `pb`, `epox`) against a single-chain proxy (`PC 8:0/<chain>`) shifted to the isolated precursor $m/z_2$.
   - This eliminates co-chain spectral congestion and allows `ead3` to evaluate flanking vinylic *cis* (`Z`) / *trans* (`E`) multiplets on the isolated chain without heteroacyl co-chain overlap.
2. **Breaking cross-chain $\omega$-degeneracy via sibling neutral-loss subtraction**:
   - In $\text{MS}^2$ alone, two isomers that share the same set of methyl-end ($\omega$) double-bond offsets — such as `PC 16:1(7)_18:1(11)` ($\omega\text{-}9$ on `16:1`, $\omega\text{-}7$ on `18:1`) and `PC 16:1(9)_18:1(9)` ($\omega\text{-}7$ on `16:1`, $\omega\text{-}9$ on `18:1`) — produce identical $\Delta m$ neutral losses from the intact precursor and are 100% degenerate.
   - Isolating `[LPC 16:1 + H]+` ($m/z\ 494.3241$) in $\text{MS}^3$ pins the $\omega\text{-}9$ ($\Delta^7$) diagnostic pair onto the `16:1` chain, and `localize_single_chain_with_subtraction` subtracts those matched neutral losses from the companion $\text{MS}^2$ (or 2-chain $\text{MS}^3$) spectrum to pin $\omega\text{-}7$ ($\Delta^{11}$) onto the sibling `18:1` chain (`PC 16:1(7)_18:1(11)`, `s3_resolvability = yes`).
3. **Blanksby 1,3-dioxolane *sn*-1 / *sn*-2 + $\Delta$ localization (`CID > OzID`)**:
   - Isolating the sodiated or protonated headgroup-loss cyclic ketene-acetal (1,3-dioxolane) ion (`[PL + Na - headgroup]+`, e.g., `[PC 34:1 + Na - 183.0660]+` at $m/z\ 599.5010$) in $\text{MS}^3$ OzID cleaves both the newly formed exocyclic $\text{C}_1=\text{C}_2$ bond of the $sn-2$ chain — yielding the $sn-1$-diagnostic carbonate-aldehyde ($m/z\ 379.2455$ for $sn-1 = 16:0$) and Criegee ($m/z\ 395.2404$) pair — and the native acyl $\text{C}=\text{C}$ bond (e.g., $-110.1459 / -94.1510\text{ Da}$ for $18:1(9)$ at $m/z\ 489.3551 / 505.3500$), simultaneously resolving `PC 16:0/18:1(9)` (Brown et al., *Anal. Chem.* 2011; Pham et al., *Anal. Chem.* 2014; Poad et al., *Anal. Chem.* 2018).

## Deuterium-labelled standards

None of the EAD engines (`ead1`/`ead2`/`ead3`) are deuterium-aware. Their chain
parsers do not interpret a `;dN` isotope tag, and there is no deuterium-mass
correction in their fragment prediction — a deuterated chain is analyzed as its
undeuterated composition. This differs from the UVPD engine, which does model a
chain `;dN` label on the methyl terminus. Deuterated internal standards are
therefore best matched as `is_peaks` and kept out of the localization engines
(see `remove_d`), unless a deuterium-aware EAD model is added and validated.

## Candidate selection and `s3_score`

The recommended path is posterior selection:

```yaml
PARAM:
  s3_selection: posterior
  s3_post_temperature_ead1: 0.03
  s3_post_temperature_ead2: 0.003
  s3_post_temperature_ead3: 0.03
  s3_post_credible_level: 0.95
  s3_post_odds_floor: 0.125
  s3_post_min_mass: 0.5
  s3_output_max: 100
  s3_output_extra: 2
```

For a closed candidate set, the posterior is calculated from normalized raw scores:

```text
p_i = softmax(((raw_i - raw_max) / abs(raw_max)) / temperature)
```

- The smallest score-ranked set reaching `s3_post_credible_level` is retained.
- `s3_post_odds_floor` removes a candidate once its posterior drops below the configured fraction of the top candidate.
- A position appears in the level-4 name only if its marginal posterior mass reaches `s3_post_min_mass`.
- `s3_output_max` caps written level-3 rows but not the evidence set used for level-4 aggregation. `s3_output_extra` adds a few non-kept rows for context.

With `posterior`, `s3_score` is candidate posterior probability over the complete generated candidate set. Exported rows need not sum to 1 because low-probability unreported candidates remain absent. `s3_score_raw` retains the underlying unnormalized score.

`legacy` selection retains candidates within `s3_legacy_cutoff` of the top score. In that mode `s3_score` is a rescaled or raw score, not a probability. Use it only when reproducing a legacy protocol.

## Resolvability and confidence language

Stage-3 `s3_resolvability` asks whether a candidate is separated from its best disagreeing rival by observed **exclusive** fragments. It is neither a posterior probability nor a universal gate. EAD2 exposes `s3_ead2_gate_db_on_resolvability`, but it is experimental and off by default because its recall cost is large.

The interpretation is deliberately conservative:

- A credible level-3 candidate is a hypothesis supported well enough to report.
- A level-4 positional name is an aggregate assertion that passed the engine's naming rule.
- A level-4 result without a localized position is not a failure. It is the correct outcome when the spectrum does not separate valid isomers.

Inspect `diag/annotation_stage3.csv`, `diag/annotation_stage4.csv`, `diag/s3_resolvability.csv`, `s3_score_raw`, `s3_score`, `s3_kept`, and the dashboard spectrum view before interpreting biology from a localization call.

For oxidation-specific chemistry, constraints, and cautions, read [Oxidation analysis](oxidation.md).
