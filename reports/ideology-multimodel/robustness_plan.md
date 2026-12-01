# Step 2 Robustness Plan (FINALIZED — Multi-Model Aligned Prior to Execution)

**Status:** Finalized and locked **before running any robustness regressions** (Step 3). Jointly aligned across **Gemini 4 Neon** (coordinator), **Claude Opus 5.5**, and **GPT-6.2 Sol**.

---

## 1. Fixed Research Question, Primary Estimands & Evaluation Standard

- **Fixed research question:** Do research teams' pre-analysis immigration policy attitudes predict the direction, magnitude, or extremity of the immigration–welfare Average Marginal Effects (AMEs) they report in the BRW (2022) crowdsourced replication experiment?
- **Target estimand:** The descriptive team-level association between pre-analysis researcher immigration attitudes and reported AMEs (with equal total weight `1` per team, except where explicitly testing equal-model weighting in S11a).
- **Estimand hierarchy tracked systematically:**
  1. **Co-primary A (Paper headline):** Table 1 Col (3) `group3 − group1` contrast on `ame` (baseline: `+0.0845`, SE `0.0310`, `p = 0.0081`).
  2. **Co-primary B (Continuous sentiment):** Table 1 Col (1) `proindex` slope on `ame` (baseline: `+0.0109`, SE `0.0057`, `p = 0.0605`).
  3. **Secondary main-outcome contrast (reported alongside Co-primaries across core checks):** Table 1 Col (2) `p56 − p12` fitted all-pro vs. all-anti contrast on `ame` (baseline: `+0.0739`, SE `0.0243`, `p = 0.0033`).
  4. **Secondary tail outcomes:** Table 1 Cols (4)–(6) `neg10s` and Cols (7)–(9) `pos10s`.
- **Standardized reporting & decision rule (locked pre-run):**
  - Report for every check: native-unit coefficient, SE, 95% CI, exact two-tailed `p`-value (flagging both `p < 0.05` and authors' `p < 0.10`), effective team count $G$, and — for all AME scale comparisons — **standardized effect size** $\beta / \text{SD}(\bar{y}_{\text{team}})$ (using the equal-team-weighted SD of team-mean outcomes, additionally multiplied by $\text{SD}(\text{proindex}_{\text{team}})$ for Col 1). Never compare raw coefficients across different outcome scales.
  - Evaluate robustness by sign stability, standardized magnitude, 95% CR2 CI coverage of zero, and sensitivity to singletons/leverage — not by minor threshold crossings alone (especially since Col 1 starts at `p = 0.0605`).

---

## 2. Finalized Core Robustness Suite (12 Core Checks `S1–S12`)

### S1 — 4-Step Common-Support Discipline Decomposition (Cols 1–9)
- **Exact design:** Sequentially estimate (1) unadjusted bivariate (`G = 71`, matching `ideology_results.dta` row `00`), (2) non-discipline controls `stats_brw + topic_brw + t2 + t3` (`G = 71`), (3) same non-discipline controls on **common support dropping all 4 `mdegree` singletons** (Teams 33, 47, 46, 59; `G = 67`) plus a diagnostic row dropping only Teams 33 & 47 (`G = 69`), and (4) full baseline `i.mdegree` on those exact `G = 67` teams (asserting exact equality of ideology coefficients with the `N = 1,253, G = 71` baseline). Report `mdegree × index` overlap (confirming 5 Group 1 teams share cells with Group 3).
- **Defensibility:** Cleanly separates mechanical singleton removal (step 2 → 3) from substantive disciplinary confounding on common support (step 3 → 4).
- **Pre-run predictions:** Neon expected Teams 33 & 47 deletion to explain most of the baseline jump; **Opus 5.5 & Sol 6.2 refined this**: Opus estimated Teams 33 & 47 account for roughly 50–67% of the jump (leaving room for genuine within-discipline adjustment on `G = 67`), and Sol left the exact split open pending the 4-singleton common-support check.

### S2 — Discipline Adjustment Without Singletons (Cols 1–9)
- **S2a (Primary alternative):** **Team discipline shares** — fraction of members with observed degree code 3 (sociology) and code 4 (political science) divided by count of members with observed degree codes 1–7 (reference = other codes `{1,2,5,6,7}`; Team 33 = `0` code 3, `0` code 4, `1` other). Retains all 71 teams with zero singletons.
- **S2b (Secondary rule-based collapsed FEs):** 4 non-singleton categories defined by rule: (i) all members code 3 (`mdegree = 3`, 29 teams), (ii) all members code 4 (`mdegree = 4`, 14 teams), (iii) mixed teams containing code 3 or 4 (`mdegree ∈ {20, 33, 34, 35, 36, 40}`, 19 teams), (iv) other/missing (`mdegree ∈ {0, 1, 2, 5, 6}`, 9 teams — disclosing Team 33 is the sole Pro-imm team in this cell).
- **S2c (Minimal targeted fix):** Original `i.mdegree` except recode Team 33 from missing `0` to observed `5` (`d3 = 5`).
- **Defensibility:** Controls for disciplinary background without giving 4 individual teams leverage-1 own-team dummies.
- **Pre-run predictions:** Neon expected substantial attenuation below `p < 0.05` for both Col 1 and Col 3; **Opus 5.5** predicted Col 3 (`group3 − group1`) remains positive with `p` around `0.05–0.15` (uncertain whether it crosses `0.05`).

### S3 — Team-Level & Small-Sample Inference (Cols 1–9)
- **S3a:** Team-level OLS (`N = 71`) with HC1 SEs (`df = N − K = 53` or `52`), directly correcting the 14.1%–15.2% SE understatement from applying `(N-1)/(N-K)` with `N = 1,253`.
- **S3b (Primary inference check):** **Bell-McCaffrey CR2 with contrast-specific Satterthwaite df** (`clubSandwich`) on: (i) Baseline full-rank `G = 67` (4 singletons and unused factor levels removed; identical point estimates), and (ii) S2a discipline shares (`G = 71`).
- **S3c:** Null-imposed studentized wild bootstrap (Webb 6-point weights, 9,999 reps, fixed seed) on team-level full-rank Baseline (`G = 67`) and S2a (`G = 71`), reporting any degenerate draws.
- **Defensibility:** Proper finite-sample inference for 71 teams and 5–9 treated Group 1 teams where asymptotic CR1 over-rejects and HC3 is undefined due to $h_{ii} = 1$ singletons.
- **Pre-run predictions:** Team-level HC1 leaves Col 2 (`p ≈ 0.011`) and Col 3 (`p ≈ 0.022`) below `0.05` while Col 1 sits at `p ≈ 0.1005` (Opus 5.5 verified exact scaling). CR2 Satterthwaite df and Webb bootstrap will substantially widen CIs for `group1` and `group3 − group1`, pushing borderline `p < 0.05` contrasts closer to or above `0.05`.

### S4 — Outcome Scale Harmonization (Cols 1–3)
- **S4a:** Archived BRW **`ame_z`** vs. raw `ame` on the **exact same `stock + flow` rows** (`n = 1,210`, retaining all `G = 71` teams, re-weighted `1/nmodel_sub`; Team 42 retains its 1 rescaled flow model).
- **S4b:** **Within-IV SD-scaled `ame` without centering** (`ame / sd(ame_iv)` separately within `stock`, `flow`, `changeflow`) on all `n = 1,253` models (`G = 71`), preserving zero and sign without implicitly adjusting for IV mix.
- **Defensibility:** Eliminates the 5.7×–7.2× cross-IV variance distortion (flow SD `0.254`, changeflow SD `0.320` vs. stock SD `0.0445`) using both BRW's own variable and a clean full-sample standardization.
- **Pre-run predictions:** Native coefficients shrink mechanically with SD; **disagreement on `t`-statistics**: Neon expected `t`-stats to weaken once noisy flow outliers shrink, whereas **both Opus 5.5 and Sol 6.2** noted `t`-stats are genuinely two-sided/uncertain (rescaling also reduces denominator residual variance and counter-directional flow noise, so `proindex` `t` could even rise!).

### S5 — Stratified by Immigration Measure: `stock` vs. `flow` (Cols 1–3)
- **Exact design:** Separate regressions on `stock == 1` (`n = 621, G = 69`; noting Team 42 has zero stock models and is absent) and `flow == 1` (`n = 589, G = 63`), re-weighted `1/nmodel_sub` within each stratum, under both Baseline `i.mdegree` and S2a discipline shares.
- **Defensibility:** Stock (% foreign-born) and flow (net migration) are distinct constructs on incompatible scales.
- **Pre-run prediction:** Consensus that `stock` shows a much smaller (likely NS) effect (Team 42 and Team 13's extreme flow models are absent); `flow` carries much larger variance and outlier leverage.

### S6 — Outlier-Resistant & Rank-Based Monotonicity Checks (Cols 1–3)
- **S6a:** Team **median** `ame` (`N = 71`, Baseline `i.mdegree` and S2a; noting Team 13 drops from `+0.360` to `+0.006`, while Team 42's median equals its mean `-0.258` since `n = 2`).
- **S6b:** **Within-IV 5%/95% Winsorized `ame`** (clipping tails separately within `stock`, `flow`, `changeflow` so flow is not exclusively clipped).
- **S6c (Pro-defense non-parametric monotonicity check):** Compute within-IV midranks → percentiles `[0, 1]` → average within each team (`N = 71`). Report (i) unadjusted Spearman's $\rho$ for `proindex`, (ii) probability of superiority (Mann-Whitney AUC, ties = `0.5`) for Group 3 vs. Group 1 and Group 3 vs. Rest, and (iii) team-level OLS of mean within-IV percentile on Baseline & S2a covariates.
- **Defensibility:** Directly separates whether ideological differences reflect a broadly distributed shift across teams (which rank tests detect even if outliers exist) vs. an artifact of a handful of extreme model estimates.
- **Pre-run predictions:** Neon expected team medians and Winsorization to sharply attenuate effects; **Sol 6.2** noted Team 42 retains `-0.258` under medians so direction is non-trivial, and both Sol & Opus framed rank tests as open two-sided tests that could detect a distributed monotonic signal even if raw means are noisy.

### S7 — Leave-One-Team-Out (LOTO) & Anti-Team Influence (Cols 1–3; tails in CSV)
- **Exact design:** Full 71-team LOTO influence sweep on Baseline (`i.mdegree`) and S2a (discipline shares); separate explicit table of all 9 leave-one-anti-team-out estimates; named exclusions of Team 13 alone, Team 42 alone, and Teams 13 + 42 jointly.
- **Defensibility:** Essential finite-sample influence check with `G = 71` and only 5–9 Group 1 teams.
- **Pre-run prediction:** Dropping Team 42 or Team 13 individually (and especially jointly) substantially weakens Cols 1–3 under Baseline; dropping Team 33 or 47 has zero impact in Baseline (singletons) and large impact in S2a.

### S8 — Alternative Group Definitions & Authors' Pro-Defense Check (Cols 3, 6, 9)
- **S8a (Authors' pro-defense check, Table S8 / Discussion):** **`group3` vs. Groups 1 + 2 combined** (`31` vs. `40` teams), bypassing the small Group 1 sample, evaluated on `ame`, `neg10s`, and `pos10s` under BOTH Baseline `i.mdegree` and S2a discipline shares.
- **S8b:** Symmetric mean-score cutoffs (`proindex <= 3.0` [9 teams] vs. `proindex >= 5.0` [26 teams]; noting Team 12 [`+0.131`] enters Anti while Teams 42, 46, 75 move to Moderate) under Baseline and S2a.
- **S8c:** Symmetric majority (`p12 > 0.5` [5 teams: 36, 39, 47, 60, 94] vs. `p56 > 0.5` [31 teams]) evaluated under S2a discipline shares (so all 5 anti teams contribute instead of 4 under `i.mdegree`).
- **Defensibility:** Tests both the authors' strongest defense against sparse Group 1 (S8a) and whether Group 3 − Group 1 relies on asymmetric inclusion of moderate-mean teams (42, 75, 46) in Group 1.
- **Pre-run predictions:** S8a (`group3` vs. rest) is a plausible candidate where a positive/significant effect may hold up (Sol 6.2 & Opus 5.5); S8b is predicted to attenuate sharply (Opus 5.5 noted Team 12's `+0.131` entering Anti reinforces the loss of Team 42); S8c attenuates strongly with wide CIs.

### S9 — Individual-Level Researcher–Model Dyads (Pro-Defense Check, Table S10)
- **Exact design:** (a) Reproduce `04_Dyads.do` headline (`indiv1`, `indiv3`, `stats_i`, `topic_i`, `i.team_size`, `i.degree`, `[aw=pweight]`, `cluster(teamid)`) and continuous individual attitude (`att`); (b) clean dyad specification: verify unique `(u_id, id)` keys, merge singleton `degree == 7` (Team 70) into an "other" category (leaving zero singleton degree dummies!), re-normalize weights so each included team sums to `1`, cluster by `teamid`, show minimally adjusted models on both the full attitude-observed sample (retaining Team 33 by uniform rule) and the observed-covariate complete sample (`stats_i`, `topic_i`), plus complete-responder teams only (`G = 68`).
- **Defensibility:** Tests the authors' individual-level robustness argument while fixing singleton degree absorption and the ad-hoc Team 33 exclusion (`04_Dyads.do:196`).
- **Pre-run prediction:** Two-sided/open — using individual disciplines removes team-composition singletons (and could strengthen or stabilize estimates), while re-including Team 33 (`att = 6, mean_ame = -0.268`) pulls the pro-immigrant mean downward.

### S10 — Tail Outcome Definitions (`neg10s`, `pos10s`, Cols 4–9)
- **Stepwise isolation:**
  - **S10a:** Fix `t75m14` missing-`z` bug ONLY at original `|z| > 1.645` (setting `t75m14` to `NA` and sensitivity `0`).
  - **S10b:** Conventional two-tailed `|z| > 1.96` (with fixed `z`, original `-0.071` / `0.052` cutoffs).
  - **S10c:** Within-IV team-weighted 10th/90th percentile cutoffs (defined as the first sorted value where cumulative `1/nmodel_sub` weight reaches 0.10 / 0.90 within each IV type) + fixed `|z| > 1.96`.
  - **S10d:** Rebuilt signed significance (`ame < 0 & !is.na(z) & z > 1.96`; `ame > 0 & !is.na(z) & z > 1.96`), removing arbitrary 10%/90% cutoffs.
- **Defensibility:** Isolates bug fix, one-tailed vs. two-tailed threshold, stock/flow pooling, and arbitrary magnitude cutoffs one factor at a time.
- **Pre-run predictions:** S10a produces tiny shift; S10b moderately attenuates; S10c tests whether tail avoidance holds across stock & flow equally (expected noticeable attenuation); S10d is two-sided/open (Sol 6.2 noted adding non-extreme significant models could strengthen or weaken association).

### S11 — Model-Weighted Estimand & Covariate Sensitivity (Cols 1–9 / 1–3)
- **S11a:** Equal-model weighting (`w = 1`, `N = 1,253`, clustered by `teamid`) on Baseline `i.mdegree` and S2a — explicitly labeled as a distinct model-weighted target estimand.
- **S11b:** Mediator-adjusted (`+ pbelief`, matching authors' Table S2, explicitly flagged as a potential mediator) and dropping Team 27 (`G = 70`, testing broken hot-deck imputation), on Cols 1–3.
- **Defensibility:** Evaluates sensitivity to extreme per-model weight disparities (`56×` for 2-model vs. 112-model teams) and checks Team 27's hardcoded imputation.
- **Pre-run predictions:** **Disagreement on S11a**: Neon expected attenuation from downweighting Team 42 (`n = 2`), whereas **Opus 5.5** noted `w = 1` simultaneously upweights Team 13 (`n = 24`, pro-imm positive) and Team 101 (`n = 48`, pro-imm positive), making the net direction genuinely uncertain! S11b expected minimal change.

### S12 — Single Pre-Specified Joint "Clean Reasonable Analyst" Benchmark (Cols 1–9)
- **Exact locked specification (no forking paths):**
  - Outcome: **within-IV SD-scaled `ame` without centering** (all `n = 1,253` models, `G = 71` teams) for Cols 1–3 (plus parallel verification using archived `ame_z` on `stock + flow`, `n = 1,210, G = 71`); **fixed-`z`, `|z| > 1.96`, within-IV team-weighted 10th/90th tails** for Cols 4–9.
  - Discipline control: **S2a discipline shares** (Sociology & Political Science shares of observed members; zero singletons; all 71 teams).
  - Inference: **Team-level CR2 with contrast-specific Satterthwaite df** (`G = 71`).
- **Defensibility:** Evaluates whether the headline claim holds up when singleton absorption, scale mixing, tail bug/threshold, and team-level small-sample inference are corrected jointly in one clean pre-specified model.
- **Pre-run prediction:** Neon expected joint attenuation below conventional significance on Cols 1–3; Sol 6.2 & Opus 5.5 kept the `t`-stat direction open on scale harmonization while noting `neg10s` or `group3` vs. rest could retain modest directional signal.

---

## 3. Supplementary Archive Bug-Fix Audits (`B1–B4`, Reported Separately from Table 1 Robustness)

- **B1 — Tables S3–S4 peer-review weight bug (`02_Main_Regs.do:186–214`):** Reproduce archived inverted-weight `iw = 1/(pscore_1*nmodel)` (`N = 1,178, G = 67`) alongside corrected `aw = pscore/nmodel` on BOTH the restricted `N = 1,178` sample and the full `N = 1,253, G = 71` sample for `neg10s` and `pos10s`.
- **B2 — Specification-curve reconstruction (`03_Robustness.do` & `06_Spec_Curve.Rmd`):** Reconstruct the curve cleanly without merging reused `g1g3_*` labels across 3 distinct regression families, keeping signed estimates, using `t`-distribution critical values (`df = G - 1`), reconciling the exact count against the printed "883", and computing the share of significant models with vs. without singleton-removing discipline FEs.
- **B3 — Table 2 out-of-sample expected AME (`05_Expected_AME.do`):** Compare (a) archived in-sample 58-cell `mame` (`n = 1,253`), (b) **leave-one-team-out additive regression on the 8 specification dummies** (`n = 1,253`, retaining all models including Teams 42 & 13), and (c) leave-one-team-out 58-cell means vs. in-sample `mame` vs. observed `ame` on the identical peer-supported subsample (`n = 1,124`, 34 multi-team cells).
- **B4 — Table S9 seniority `oldimm` missingness bug (`03_Robustness.do:108–122`):** Compare archived `oldpro = (oldimm >= 5)` (which codes Team 27's missing `oldimm` as `1`) against properly propagating `NA` (`G = 70`), reporting exact coverage.

---

## 4. Record of Multi-Model Changes in Step 2 Alignment

- **Factual corrections caught before execution (Opus 5.5 & Sol 6.2):** Fixed `proindex <= 3` vs `>= 5` counts (`9` vs `26`, not `10` vs `25`); caught that `scale == 0` drops 25 whole teams (`G = 46`); caught `std` has 3 `NA` rows and raw-scale precision weighting confounds scale; caught Team 42 has 0 `stock` models; corrected `mdegree` cell labels and rule-based grouping.
- **Pruned / consolidated:** Cut `R3.1b` (full-sample `ame_z` leaves `changeflow` unscaled), `R3.6a` (`scale == 0` sample-changing subsample), `R3.6b` (precision weighting with arbitrary $\tau^2$), `R4.2a` (team median attitude), `R5.2b` (pooled team-weighted cutoffs), `R5.3b` (fractional logit), `R6.1b` (`lmer`), `+ pmale`, unrestricted permutation test, and ambiguous "no override" arm; consolidated 22 draft checks into 12 crisp core checks (`S1–S12`) + 4 clearly separated supplementary bug-fix audits (`B1–B4`).
- **Added for fairness & completeness:** Pro-defense **`group3` vs. rest** check (`S8a`, Table S8), **within-IV rank/percentile monotonicity** (`S6c`), **clean individual-level dyads** (`S9`, Table S10), explicit **Column 2 (`p56 − p12`)** coverage across all core checks, **no-centering within-IV SD scaling** (`S4b`), **equal-team-SD standardized effect sizes**, **B2 specification-curve audit**, **B4 Table S9 audit**, and **leave-one-team-out additive regression** for Table 2 (`B3`).
- **Pre-run prediction disagreements preserved transparently:** Neon's one-sided "attenuates" priors were broadened to two-sided/open predictions where Opus 5.5 and/or Sol 6.2 disagreed (`S1` confounding split, `S4` scale-harmonization `t`-stat direction, `S6a/S6c` median/rank checks, `S10d` signed significance, `S11a` unweighted models).
