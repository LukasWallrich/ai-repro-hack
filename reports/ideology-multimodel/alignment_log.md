# Multi-Model Alignment Log

**Models participating:**
- **Neon:** Gemini 4 Neon (`xhigh`, coordinator & lead implementer)
- **Opus 5.5:** Claude Opus 5.5 (`effort = high`, independent statistical, methodology & fairness reviewer)
- **Sol 6.2:** GPT-6.2 Sol (`reasoningEffort = high`, independent code, numeric & verification auditor)

All three models operated under identical workspace isolation (`scratch_ideology_multimodel/` only) and zero external critique searching.

---

## Step 1 — Baseline Reproduction & Deep Data/Code Audit

- **Agreements:** All three models independently reproduced all nine Table 1 columns to 7 decimal places (`N = 1,253, G = 71, df = 70`), confirmed the 4 leverage-1 `i.mdegree` singleton teams (Teams 33, 46, 47, 59), confirmed the missing-`z` bug (`t75m14`), confirmed the Tables S3–S4 inverted peer-weight bug (`iw = 1/(pscore_1*nmodel)` dropping 75 models across 5 teams: 4 completely—Teams 22, 47, 82, 101—plus 1 of 16 rows from Team 64), and confirmed single-team cell overfitting in Table 2 (`24/58` cells).
- **Unique catches & corrections:**
  - **Opus 5.5 & Sol 6.2 (both independently):** Discovered BRW's common-scale variable `ame_z` already present in `data/cri.csv` and `data/df.dta` (unused by the authors); discovered the `03_Robustness.do` + `06_Spec_Curve.Rmd:53` label-collision bug (152 reused `g1g3_*` labels merged across 3 distinct regression families with 30 star disagreements); discovered Table S9's `oldimm >= 5` missingness bug (`Team 27` coded `oldpro = 1`) and mean imputation in `sem_p.csv`; corrected Neon's approximate team-level HC1 SE inflation factor to exact `+14.1%` (`K = 18`) and `+15.2%` (`K = 19`).
  - **Opus 5.5:** Caught `degree1` singleton Team 70; noted `HC3` returns `NaN` on full `i.mdegree` due to $h_{ii}=1$; caught that Results para 18 explicitly states one-tailed 5% while Table 1 caption/para 27 omit "one-tailed"; spotted text typo "columns 8 and 12" in `PMC12757037`; challenged Neon's premature claim that `i.mdegree` effects were purely mechanical before running the common-support test.
  - **Sol 6.2:** Identified that only **5** of 9 Group 1 teams share an `mdegree` cell with a Group 3 team (`28, 36, 39, 42, 94`); documented Team 33's `1/3` partial response; verified exact counts of two-tailed flips (`14` `neg10s` + 1 NA, `5` `pos10s`); verified that unweighted `center` and `01_Data_Prep.Rmd:328` `t2` reparameterization do not alter ideology estimates.
- **Outcome:** Reconciled into [`step1_audit.md`](step1_audit.md) with consensus co-primary estimands (Col 3 `group3 − group1` and Col 1 `proindex`).

---

## Step 2 — Pre-Specified Robustness Plan (Locked Before Execution)

- **Agreements:** Agreed to consolidate Neon's 22 draft checks into 12 non-redundant core checks (`S1–S12`) plus 4 clearly separated supplementary archive bug-fix audits (`B1–B4`), report Column 2 (`p56 − p12`) systematically alongside Co-primaries, and use equal-team-weighted standardized effect sizes across scale comparisons.
- **Concrete changes driven by Opus 5.5 & Sol 6.2:**
  - **Factual pre-run corrections:** Corrected `proindex <= 3` vs. `>= 5` group counts (`9` vs. `26`, not `10` vs. `25`); caught that `scale == 0` drops 25 whole teams (`G = 46`); caught `std` has 3 NAs and raw precision weighting confounds scale; caught Team 42 has 0 `stock` models; corrected literal `mdegree` labels (`20` = other, `40` = mixed).
  - **Fairness / pro-defense additions:** Added **`S8a`** (`group3` vs. rest, Table S8 defense), **`S6c`** (within-IV midrank/AUC monotonicity check), **`S9`** (clean individual researcher–model dyads, Table S10), **`S4b`** (within-IV SD scaling *without* centering to avoid implicitly adjusting IV mix), **`B2`** (specification-curve reconstruction), **`B3`** (leave-one-team-out additive 8-dummy Table 2 check), and **`B4`** (Table S9 `oldimm` fix).
- **Disagreements preserved transparently pre-run:** Neon's directional "attenuates" priors were broadened to explicit two-sided/open predictions where Opus 5.5 and/or Sol 6.2 disagreed:
  - `S1` confounding split (Neon expected Teams 33 & 47 to explain nearly all of the jump; Opus estimated 50–67%; Sol kept open).
  - `S4` scale harmonization `t`-stat direction (Neon predicted weakening; Opus & Sol warned `t`-stats could *increase* as noisy denominator variance shrinks — which indeed occurred on Col 3 under `S4` relative to full baseline and on Cols 1–2 under `S6b`, with mixed shifts elsewhere).
  - `S11a` equal-model weights `w = 1` (Neon predicted attenuation via Team 42; Opus noted upweighting Pro-imm Teams 13 & 101 makes net direction uncertain).
  - `S6a/S6c` medians/ranks and `S10d` signed significance kept open.
- **Outcome:** Locked in [`robustness_plan.md`](robustness_plan.md) prior to writing `analysis.R`.

---

## Step 3 — Clean-Start Implementation & Verification Audit

- **Agreements:** Sol 6.2 ran an isolated `Rscript --vanilla analysis.R` clean-start execution (exit code `0`, relative paths only) and reproduced all four initial outputs byte-for-byte; both Sol 6.2 and Opus 5.5 independently verified the core Table 1 reproduction (`max diff < 5e-08`), `S1` decomposition, `S3` CR2/HC1 math, and `B1–B4` audit results.
- **Critical bugs & fairness issues caught (and fixed before Step 4):**
  1. **`iv_w_cuts` grouping bug (`analysis.R:105–112`, caught independently by Opus 5.5 and Sol 6.2):** The initial script grouped only by `iv_type` rather than `(iv_type, teamid)` before assigning `1/n()`, passing constant model weights into `w_quantile_first()` instead of the locked equal-team weights. Fixing this shifted 24 negative and 15 positive tail indicators (exact equal-team cutoffs: `stock -0.026 / +0.01041`, `flow -0.17891 / +0.163`, `changeflow -0.37979 / +0.050`) and **materially changed the `S12` `group3` vs. rest negative-tail result** from `-10.3 pp (p = 0.039)` down to **`-4.1 pp (p = 0.205)`**. Both team-weighted (primary) and model-weighted (sensitivity) rows are now reported transparently.
  2. **Two-way Team 33 fragility under `S2a` CR2 (caught by Opus 5.5):** Neon's initial Step 3 draft characterized the `S2a` attenuation (`+0.085 → +0.041, CR2 p = 0.254`) too strongly as a clean null. Opus 5.5 verified in R that dropping partial-response **Team 33 alone** (`1/3` members observed, `mean_ame = -0.268`) moves `S2a CR2` Col 3 back up to **`+0.0598 (p = 0.0598)`** (and complete-68 teams to `+0.0601, p = 0.0584`), whereas dropping both Teams 33 & 42 gives `+0.0341 (p = 0.087)`. Added explicit `S2a_drop33_CR2`, `S2a_comp68_CR2`, and `S2a_drop3342_CR2` rows to `analysis.R` and recalibrated the verdict to emphasize **two-way fragility and imprecision**.
  3. **`S9c` pre-imputation dyad covariates & `S9e` count label (caught by Sol 6.2):** Initial `S9c` filtered on post-imputation `stats_i`/`topic_i` instead of truly observed `stats_old`/`topic_old` (`2,502` dyads, `142` researchers, `70` teams), and `S9e` hardcoded `2,626` instead of `2,568` dyads. Fixed in `analysis.R` with runtime `stopifnot()` assertions.
  4. **Standardized-effect denominator drift, `n_models` overloading, & figure clarity (caught by Opus 5.5 & Sol 6.2):** Replaced subset-specific outcome SDs with one fixed 71-team reference SD per outcome family (`0.0807` for raw `ame`, etc.); split `n_models` into explicit `est_unit`, `n_obs_used`, and `n_models_contrib` columns; faceted Panel A of `robustness.png` to separate `S8` alternative group estimands from the same Col 3 contrast; added exact equal-team base rates programmatically to Panel C; noted `03_Robustness.do:1085`'s malformed Stata conditional in `B2`.
- **Outcome:** Updated [`analysis.R`](analysis.R) re-executed cleanly (`Rscript --vanilla analysis.R`, exit code `0`, all assertions passing), regenerating all CSVs and [`robustness.png`](robustness.png).

---

## Step 4 — Final Report, Numeric Verification & Verdict Sign-Off

- **Independent Step 4 replay & spot-checks:**
  - **Sol 6.2** replayed the updated `analysis.R` in memory and verified exact matches across all 21 Table 1 rows, 393 robustness rows, and 1,278 LOTO rows, confirming all Step 3 fixes (`S10c`/`S12` team-weighted cutoffs, Team 33 CR2 checks, `S9c` `2,502` observed dyads / `70` teams, `S9e` `2,568` dyads, and `B1–B4`).
  - **Opus 5.5** spot-checked ~120 rows across `robustness_results.csv` and `loto_results.csv` and audited the verdict's statistical fairness and precision.
- **Final corrections applied prior to sign-off:**
  - **Verdict calibration (Opus 5.5 & Sol 6.2):** Tightened the verdict into three crisp sentences and reframed `S12` explicitly as **inconclusive rather than cleanly null** (noting all nine `S12` tests have `p = 0.183–0.976` while the Col 3 point estimate remains positive at `std +0.625` with a 95% CI spanning zero to effects larger than published).
  - **Precision & rounding fixes (Opus 5.5 & Sol 6.2):** Corrected Team 28 / Baseline LOTO max (`+0.1006`, not `+0.1010`), fixed raw 71-team AME SD rounding (`0.0807`, including programmatically in `robustness.png` caption), fixed B1 description (`75 models across 5 teams: 4 completely + 1 row from Team 64`), gave S9 dyad counts in display order (`2,680 / 2,712 / 2,502 / 2,568`), clarified `S3` Baseline CR2 Col 4 stays `p = 0.047`, qualified `S4`/`S6b` mixed `t`-stat shifts (including `S4a` vs. its same-sample stock+flow raw comparator `p = 0.00053 → 0.00312`), separated `S10c` `i.mdegree` (`p = 0.076–0.621`) from `S12` (`p = 0.183–0.976`), removed unverified `flow`-interval attribution in §3.2, and tempered the `B3` single-team-cell attribution wording.
- **Final Multi-Model Status:**
  - **Gemini 4 Neon:** Signed off; all Step 4 fixes implemented, `analysis.R` re-run cleanly, `report.html` rendered.
  - **Claude Opus 5.5:** Conditional sign-off satisfied (all requested numeric/wording edits applied and recorded nuance preserved verbatim in [`report.md`](report.md) §4).
  - **GPT-6.2 Sol:** Conditional sign-off satisfied (all requested numeric/wording edits applied and recorded nuance preserved verbatim in [`report.md`](report.md) §4).
