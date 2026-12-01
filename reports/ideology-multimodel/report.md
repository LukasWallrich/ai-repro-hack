# Computational Reproduction & Pre-Specified Robustness Audit: Borjas & Breznau (2026)

**Target study:** Borjas, G. J., & Breznau, N. (2026). Ideological bias in the production of research findings. *Science Advances*, 12(1), eadz7173. [https://doi.org/10.1126/sciadv.adz7173](https://doi.org/10.1126/sciadv.adz7173) (Europe PMC full text: `PMC12757037`).  
**Replication package audited:** Archived Stata/R materials and data (`data/df.dta`, `data/cri.csv`, `data/newmodel_d.dta`, `code/Stata Main Results/`, `code/Log Files/`, `code/R Robustness Results and Figures/`).  
**Clean-start reproduction script:** [`analysis.R`](analysis.R) (regenerates [`table1_reproduction.csv`](table1_reproduction.csv), [`robustness_results.csv`](robustness_results.csv), [`loto_results.csv`](loto_results.csv), and [`robustness.png`](robustness.png) from scratch using relative paths only). To rerun standalone, unpack the archived Borjas & Breznau v1.0 replication package ([Zenodo](https://zenodo.org/records/17083885) / [GitHub archive](https://github.com/nbreznau/ideology_specification/archive/b72b1b05ee7447d838cb8fcee60afb1268d49559.zip)), place `analysis.R` at its root beside `data/` and `code/`, and run `Rscript --vanilla analysis.R`.

---

## Executive Summary & Verdict

### Verdict (3 Sentences)
All nine models in Table 1 of Borjas & Breznau (2026) **reproduce computationally to seven decimal places** from the archived analysis data (`N = 1,253` models across `G = 71` teams), and point estimates run in the hypothesized direction across most specifications. **However, the published precision and robustness of the headline ideological-bias claim are substantially overstated:** 72%–77% of the baseline jump in mean-AME estimates when adding discipline fixed effects comes mechanically from absorbing four leverage-1 singleton teams—chiefly extreme pro-immigration Team 33 (`mean AME = -0.268`) and anti-immigration Team 47 (`+0.044`)—and replacing singleton fixed effects with non-singleton discipline shares plus team-level CR2 inference halves the headline Pro–Anti gap (`+0.085 → +0.041`, `p = 0.254`, 95% CI `[-0.033, +0.116]`) while sending the continuous attitude slope to zero (`-0.0006`, `p = 0.960`). At the same time, the data are fragile in *both* directions and **inconclusive rather than cleanly null**: excluding partial-response Team 33 alone brings the non-singleton Pro–Anti gap back to `+0.060` (`CR2 p = 0.060`), pro-immigration teams' lower rate of extreme negative findings holds under the authors' pooled `neg10s` metric (`group3` vs. rest `-15.3 pp`, `CR2 p = 0.003`), and while all nine pre-specified joint clean-benchmark tests (`S12`) have `p = 0.183–0.976` (with `S12` `group3` vs. rest `neg10s` at `-4.1 pp, p = 0.205`), the `S12` Pro–Anti point estimate stays positive (`std +0.625`) with a wide interval that still spans zero through effects larger than published.

### Headline Numbers at a Glance

| Specification / Benchmark | Co-Primary Col 3 (`group3 − group1` on AME) | Co-Primary Col 1 (`proindex` on AME) | Secondary Col 2 (`p56 − p12` on AME) | Secondary Col 6 (`neg10s` Pro − Anti) | Secondary Col 9 (`pos10s` Pro − Anti) |
|---|---|---|---|---|---|
| **Published Table 1 (`i.mdegree`, CR1, `G = 71`)** | **`+0.0845` (SE `0.0310`, `p = 0.0081`)** | `+0.0109` (SE `0.0057`, `p = 0.0605`) | `+0.0739` (SE `0.0243`, `p = 0.0033`) | `-0.2739` (`p = 0.0320`) | `+0.0868` (`p = 0.0146`) |
| **S1a: Unadjusted bivariate (`G = 71`, CR1)** | `+0.0504` (`p = 0.123`) | `+0.0034` (`p = 0.652`) | `+0.0304` (`p = 0.323`) | `-0.1922` (`p = 0.078`) | `+0.0252` (`p = 0.537`) |
| **S1b: Non-discipline controls only (`G = 71`, CR1)** | `+0.0407` (`p = 0.164`) | `-0.0000` (`p = 0.997`) | `+0.0183` (`p = 0.557`) | `-0.1798` (`p = 0.090`) | `+0.0270` (`p = 0.434`) |
| **S1c: Non-disc. controls, drop 4 singletons (`G = 67`)** | `+0.0723` (`p = 0.0184`, **72.0%** of jump) | `+0.0083` (`p = 0.141`, **76.4%** of jump) | `+0.0608` (`p = 0.0256`, **76.5%** of jump) | `-0.2355` (`p = 0.059`, 59.2%) | `+0.0584` (`p = 0.021`, 52.5%) |
| **S3b: Baseline `G = 67` + team CR2 (Satterthwaite)** | `+0.0845` (`SE 0.0354`, `df = 9.6`, `p = 0.039`) | `+0.0109` (`SE 0.0062`, `df = 13.1`, `p = 0.105`) | `+0.0739` (`SE 0.0278`, `df = 6.9`, `p = 0.033`) | `-0.2739` (`p = 0.087`) | `+0.0868` (`p = 0.059`) |
| **S2a + S3b: Discipline shares (`G = 71`, team CR2)** | **`+0.0412` (`SE 0.0345`, `df = 13.0`, `p = 0.254`)** | **`-0.0006` (`SE 0.0108`, `df = 16.4`, `p = 0.960`)** | `+0.0186` (`SE 0.0392`, `df = 9.7`, `p = 0.646`) | `-0.2048` (`p = 0.090`) | `+0.0407` (`p = 0.266`) |
| **S2a + CR2 excl. Team 33 only (`G = 70`)** *(fairness check)* | `+0.0598` (`SE 0.0290`, `df = 13.1`, `p = 0.0598`) | `+0.0092` (`SE 0.0056`, `df = 14.9`, `p = 0.121`) | `+0.0421` (`SE 0.0266`, `df = 9.4`, `p = 0.147`) | — | — |
| **S12: Pre-specified joint clean benchmark (`G = 71`, CR2)** | **`+0.256 IV-SD` (`std +0.625`, `p = 0.183`)** | **`+0.013 IV-SD` (`std +0.035`, `p = 0.809`)** | `+0.124 IV-SD` (`std +0.304`, `p = 0.532`) | **`-0.0318` (`p = 0.382`)** | **`+0.0028` (`p = 0.935`)** |

*Note: All p-values are two-tailed. Published Table 1 uses `* p < 0.10` and `** p < 0.05`. Full 393-row results appear in [`robustness_results.csv`](robustness_results.csv).*

---

## 1. Published vs. Reproduced Table 1

Using `data/df.dta` (`1,253` valid models across `71` research teams; verified identical to raw `data/cri.csv` `AME` with max absolute difference `< 1e-12`), clean-start R estimation (`lm(..., weights = 1/nmodel)` with Stata-equivalent `sandwich::vcovCL(type = "HC1", cadjust = TRUE)` and `df = G - 1 = 70`) matches the archived Stata log (`code/Log Files/02_Main_Regs.log`, lines 339–1816) to **7 decimal places** across every coefficient, contrast, and standard error (`max |coef diff| = 4.87e-08`, `max |SE diff| = 4.97e-08`).

| Col | Outcome | Regressor / Contrast | Published Table 1 (`PMC12757037`) | Stata Log (`02_Main_Regs.log`) | Clean R Reproduction (exact) | Exact `t` (`df = 70`) | Exact `p` | `R²` (Pub / Log) | Printing / Star Discrepancy? |
|---:|---|---|---|---|---|---:|---:|---|---|
| **(1)** | `ame` | `proindex` (1–6 mean) | `0.011* (0.006)` | `0.0108737 (0.0056998)` | `0.0108737 (0.0056998)` | `1.908` | `0.0605` | `0.062` / `0.0617` | Exact (`*` = `p < 0.10`; NS at `0.05`) |
| **(2)** | `ame` | `p12` (% anti-imm) | `-0.050** (0.025)` | `-0.0503799 (0.0252584)` | `-0.0503799 (0.0252584)` | `-1.995` | `0.0500` | `0.065` / `0.0648` | Exact (`p = 0.04998`, razor-thin `< 0.05`) |
| **(2)** | `ame` | `p56` (% pro-imm) | `0.023 (0.019)` | `0.0234775 (0.0193443)` | `0.0234775 (0.0193443)` | `1.214` | `0.2290` | — | Exact |
| **(2)** | `ame` | **Diff: `p56 − p12`** | `0.074** (0.024)` | `0.0738574 (0.0242554)` | `0.0738574 (0.0242554)` | `3.045` | `0.0033` | — | Exact |
| **(3)** | `ame` | `group1` (anti-imm) | `-0.057* (0.031)` | `-0.0572476 (0.0306365)` | `-0.0572476 (0.0306365)` | `-1.869` | `0.0659` | `0.071` / `0.0710` | Exact (`*` = `p < 0.10`) |
| **(3)** | `ame` | `group3` (pro-imm) | `0.027* (0.015)` | `0.0272754 (0.0147459)` | `0.0272754 (0.0147459)` | `1.850` | `0.0686` | — | Exact (`*` = `p < 0.10`) |
| **(3)** | `ame` | **Diff: `group3 − group1`** | `0.085** (0.031)` | `0.0845230 (0.0310270)` | `0.0845230 (0.0310270)` | `2.724` | `0.0081` | — | Exact (**Headline contrast in text**) |
| **(4)** | `neg10s` | `proindex` | `-0.051** (0.021)` | `-0.0514097 (0.0206502)` | `-0.0514097 (0.0206502)` | `-2.490` | `0.0152` | `0.096` / `0.0957` | Exact |
| **(5)** | `neg10s` | `p12` | `0.081 (0.103)` | `0.0809324 (0.1028085)` | `0.0809324 (0.1028085)` | `0.787` | `0.4338` | `0.115` / `0.1151` | Exact |
| **(5)** | `neg10s` | `p56` | `-0.161** (0.064)` | `-0.1606565 (0.0642693)` | `-0.1606565 (0.0642693)` | `-2.500` | `0.0148` | — | Exact |
| **(5)** | `neg10s` | **Diff: `p56 − p12`** | `-0.242* (0.107)` | `-0.2415889 (0.1074294)` | `-0.2415889 (0.1074294)` | `-2.249` | `0.0277` | — | **Star under-marked** (`*` printed; `p = 0.028 < 0.05`) |
| **(6)** | `neg10s` | `group1` | `0.150 (0.123)` | `0.1499767 (0.1231782)` | `0.1499767 (0.1231782)` | `1.218` | `0.2275` | `0.133` / `0.1331` | Exact |
| **(6)** | `neg10s` | `group3` | `-0.124** (0.044)` | `-0.1238967 (0.0439937)` | `-0.1238967 (0.0439937)` | `-2.816` | `0.0063` | — | Exact |
| **(6)** | `neg10s` | **Diff: `group3 − group1`** | `-0.274* (0.125)` | `-0.2738734 (0.1252005)` | `-0.2738734 (0.1252005)` | `-2.187` | `0.0320` | — | **Star under-marked** (`*` printed; `p = 0.032 < 0.05`) |
| **(7)** | `pos10s` | `proindex` | `0.019* (0.012)` | `0.0192455 (0.0115145)` | `0.0192455 (0.0115145)` | `1.671` | `0.0991` | `0.087` / `0.0869` | Exact (`*` = `p < 0.10`; NS at `0.05`) |
| **(8)** | `pos10s` | `p12` | `-0.130* (0.057)` | `-0.1303656 (0.0568758)` | `-0.1303656 (0.0568758)` | `-2.292` | `0.0249` | `0.090` / `0.0909` | **Star under-marked** (`p = 0.025`); `R²` rounds to `0.091` |
| **(8)** | `pos10s` | `p56` | `-0.016 (0.041)` | `-0.0161202 (0.0412526)` | `-0.0161202 (0.0412526)` | `-0.391` | `0.6972` | — | Exact |
| **(8)** | `pos10s` | **Diff: `p56 − p12`** | `0.114* (0.045)` | `0.1142454 (0.0458145)` | `0.1142454 (0.0458145)` | `2.494` | `0.0150` | — | **Star under-marked** (`p = 0.015`); SE `0.0458` printed `0.045` |
| **(9)** | `pos10s` | `group1` | `-0.070* (0.037)` | `-0.0695299 (0.0377740)` | `-0.0695299 (0.0377740)` | `-1.841` | `0.0699` | `0.089` / `0.0893` | SE `0.0378` printed `0.037` |
| **(9)** | `pos10s` | `group3` | `0.017 (0.034)` | `0.0173149 (0.0339734)` | `0.0173149 (0.0339734)` | `0.510` | `0.6119` | — | Exact |
| **(9)** | `pos10s` | **Diff: `group3 − group1`** | `0.087* (0.035)` | `0.0868448 (0.0346823)` | `0.0868448 (0.0346823)` | `2.504` | `0.0146` | — | **Star under-marked** (`p = 0.015`) |

**Minor published printing discrepancies (`PMC12757037`):** Five published `*` entries in columns 5, 6, 8, and 9 actually have archived `p < 0.05` (conservative star typos); two SEs (`0.0458 → 0.045`, `0.0378 → 0.037`) and one `R²` (`0.0909 → 0.090`) are truncated rather than rounded; the Table 1 caption refers to "columns 2, 5, and 9" (meant 2, 5, and 8); Results text paragraph 27 cites nonexistent "columns 8 and 12" (meant 6 and 9); and Table 2 Col 1 prints `*` despite archived `p = 0.1061` (`code/Log Files/05_Expected_AME.log`). Full machine-readable verification is in [`table1_reproduction.csv`](table1_reproduction.csv).

---

## 2. Key Data & Code Audit Findings (Step 1)

Full reconciled details and source-code line anchors appear in [`step1_audit.md`](step1_audit.md). Six core issues drove the pre-specified robustness plan:

1. **Finding A — Singleton discipline fixed effects (`i.mdegree`) and sparse cross-group overlap:**  
   `i.mdegree` (13 levels in `code/Stata Main Results/01_Data_Prep.do:119–144`) includes **four leverage-1 single-team cells** that fit perfectly and contribute zero identifying variation to the ideology slopes:
   - **Team 33** (`mdegree = 0`, 20 models): Pro-immigration (`proindex = 6`, `group3 = 1`), `mean_ame = -0.268` — the **most negative team in the entire study**. It received `mdegree = 0` solely because `backgr_degree1` and `backgr_degree2` are missing (its third member has observed degree `5`, and only 1 of its 3 members reported an attitude, degree, or hypothesis belief).
   - **Team 47** (`mdegree = 1`, 12 models): Anti-immigration (`proindex = 2`, `group1 = 1`), `mean_ame = +0.0436`, `pos10s = 0.333` — the **most positive Anti-immigration team**.
   - **Team 46** (`mdegree = 36`, 24 models): Anti-immigration (`proindex = 3.67`, `group1 = 1`), `mean_ame = +0.0028`, `neg10s = 0`.
   - **Team 59** (`mdegree = 2`, 24 models): Moderate (`proindex = 3`, `group2 = 1`), `mean_ame = -0.0038`.  
   Only 7 of 9 Group 1 teams sit in non-singleton `mdegree` cells, and **only 5** (`teamid ∈ {28, 36, 39, 42, 94}`) share a cell with a Group 3 team. Crucially, *every* discipline FE used across the paper's robustness checks absorbs or excludes Teams 33 and 47 (`i.degree1` drops Team 33 as `NA` and absorbs Teams 47 & 70; `i.counter2` has 15/27 singleton cells; `04_Dyads.do:196` explicitly sets Team 33 `stats_i = .`).

2. **Finding B — Model-level WLS (`N = 1,253`) vs. team-level (`N = 71`) finite-sample SE understatement:**  
   Every Table 1 regressor is constant within team, so `1/nmodel` WLS yields point estimates and cluster-score sums algebraically identical to 71-observation team-level OLS. However, Stata's `cluster(teamid)` CR1 factor $\sqrt{\frac{G}{G-1}\frac{N-1}{N-K}}$ evaluates $\frac{N-1}{N-K}$ at $N = 1{,}253$ rather than $N = 71$. Team-level HC1 SEs are **14.1% larger** (`K = 18`, Cols 1, 4, 7) and **15.2% larger** (`K = 19`, Cols 2, 3, 5, 6, 8, 9), Stata reports `F = .` (rank-deficient VCE), and HC3 is undefined (`NaN`) due to $h_{ii} = 1$ singletons.

3. **Finding C — Scale incompatibility across immigration IVs, unused `AME_Z`, and extreme team leverage:**  
   Raw `ame` pools three incompatible scales: `stock` (`n = 621`, 69 teams, SD = `0.0445`, `neg10s = 0.8%`), `flow` (`n = 589`, 63 teams, SD = `0.254` — **5.7× larger**, `neg10s = 12.2%`), and `changeflow` (`n = 43`, 8 teams, SD = `0.320` — **7.2× larger**). Both `cri.csv` and `df.dta` already include BRW's common-scale variable `ame_z` (rescaling `flow` by `0.175169` to match `stock`'s SD `0.0445`, though leaving `changeflow` unscaled), which Borjas & Breznau did not use while describing all AMEs as effects of a "one percentage point increase in the immigrant population share." Two extreme teams carry high leverage: **Team 13** (Pro-imm, `n = 24`, `mean_ame = +0.360` vs. `median = +0.006`, driven by 6 noisy flow/changeflow models `+1.21` to `+2.47`) and **Team 42** (Anti-imm, only `n = 2` models, both composite-scale, `mean_ame = -0.258`, `neg10s = 1.00`, receiving 56× the per-model weight of a 112-model team).

4. **Finding D — Asymmetric ideology classification:**  
   `group1 = (p12 > 0 & p56 <= 0.5)` (`9` teams) vs. `group3 = (p56 > 0.5)` (`31` teams) places 3-person teams with moderate mean attitudes (`proindex = 3.33–3.67`: Teams 42, 75, 46) into Anti-immigration, while overriding two mixed pro-leaning teams (61, 64) into Group 3. Under symmetric majority (`p12 > 0.5`), only 5 teams are Anti-immigration.

5. **Finding E — Tail outcome definitions (`neg10s`, `pos10s`) and Stata missing-`z` bug:**  
   Main text paragraph 18 notes a one-tailed 5% test (`|t| > 1.645`), whereas Table 1's caption and paragraph 27 write `P < 0.05` without noting one-tailedness (14 `neg10s` and 5 `pos10s` models fail two-tailed `|z| > 1.96`). In `01_Data_Prep.do:420, 427`, Stata's `. > 1.645 == TRUE` miscodes missing-`z` row `t75m14` (Anti Team 75) as `neg10s = 1` and `negsig = 1`. Pooled cutoffs (`-0.071` / `+0.052`) make tail indicators almost exclusively flag `flow` models.

6. **Finding F — Supplementary pipeline bugs (`B1–B4`):**  
   (i) Tables S3–S4 (`02_Main_Regs.do:186–214`) use `iw = 1/(pscore_1*nmodel)`, dropping 75 models across 5 teams (4 teams dropped completely—Teams 22, 47, 82, 101—plus 1 of 16 rows from Team 64, leaving `N = 1,178, G = 67`) and *inverting* peer quality weighting; (ii) the specification curve (`03_Robustness.do` + `06_Spec_Curve.Rmd:53`) reuses 152 `g1g3_*` labels across 3 distinct regression families (30 significance disagreements), averages `abs(coef)`/`se`, drops signs, uses normal `1.64/1.96` cutoffs, and produces 823 merged labels (vs. "883" printed) where 18 of 19 control sets absorb Teams 33 & 47; (iii) Table 2 (`05_Expected_AME.do`) computes in-sample 58-cell means where 24 cells (129 models, including Teams 42 & 13) contain only a single team; (iv) Table S9 (`03_Robustness.do:108–122`) silently codes Team 27's missing `oldimm` as `oldpro = 1` via `. >= 5`.

---

## 3. Pre-Run Robustness Plan vs. Actual Results (Steps 2 & 3)

All 12 core robustness checks (`S1–S12`) and 4 supplementary bug-fix audits (`B1–B4`) were locked in [`robustness_plan.md`](robustness_plan.md) **before running any robustness code**. Two post-lock fairness additions suggested during the Step 3 multi-model review are explicitly marked below (`S2a` excl. Team 33 / complete-68 CR2 rows and the full `group3` vs. rest negative-tail ladder).

![Robustness of Ideological Bias Estimates in Borjas & Breznau (2026)](robustness.png)

### 3.1 Core Mean-AME Robustness Results (`S1–S9`, `S11–S12`; Co-Primaries Col 3 & Col 1 + Secondary Col 2)

*Standardized effects (`std`) divide raw/scale-harmonized estimates by one fixed 71-team outcome SD per outcome family (`0.0807` for raw `ame`, `0.0178` for `ame_z`, `0.410` for `ame_iv_sd`, `0.0445` for `ame_median`, `0.0498` for `ame_win_iv`, `0.171` for `ame_rank_pct`; Col 1 is additionally multiplied by 71-team `SD(proindex) = 1.114`).*

| Check | Specification (Unit, Inference, Teams) | Col 3: `group3 − group1` (`est [95% CI]`, `std`, `p`) | Col 1: `proindex` (`est [95% CI]`, `std`, `p`) | Col 2: `p56 − p12` (`est`, `p`) |
|---|---|---|---|---|
| **B0** | **Published Table 1 baseline (`i.mdegree`, CR1, `G = 71`)** | **`+0.0845 [+0.023, +0.146]`, `std +1.05`, `p = 0.0081`** | `+0.0109 [-0.0005, +0.022]`, `std +0.15`, `p = 0.0605` | `+0.0739`, `p = 0.0033` |
| **S1a** | Unadjusted bivariate (`G = 71`, CR1) | `+0.0504 [-0.014, +0.115]`, `std +0.63`, `p = 0.123` | `+0.0034 [-0.012, +0.019]`, `std +0.05`, `p = 0.652` | `+0.0304`, `p = 0.323` |
| **S1b** | Non-discipline controls only (`G = 71`, CR1) | `+0.0407 [-0.017, +0.099]`, `std +0.51`, `p = 0.164` | `-0.0000 [-0.015, +0.015]`, `std -0.00`, `p = 0.997` | `+0.0183`, `p = 0.557` |
| **S1c** | Non-disc. controls, drop 4 singletons (`G = 67`, CR1) | `+0.0723 [+0.013, +0.132]`, `std +0.90`, `p = 0.0184` | `+0.0083 [-0.003, +0.019]`, `std +0.11`, `p = 0.141` | `+0.0608`, `p = 0.0256` |
| **S1c-diag** | Non-disc. controls, drop Teams 33 & 47 (`G = 69`, CR1) | `+0.0648 [+0.010, +0.119]`, `std +0.80`, `p = 0.0201` | `+0.0085 [-0.002, +0.019]`, `std +0.12`, `p = 0.121` | `+0.0588`, `p = 0.0273` |
| **S1d** | Full `i.mdegree` on common support (`G = 67`, CR1) | `+0.0845 [+0.023, +0.146]`, `std +1.05`, `p = 0.0082` | `+0.0109 [-0.0005, +0.022]`, `std +0.15`, `p = 0.0606` | `+0.0739`, `p = 0.0033` |
| **S2a** | Discipline shares (Soc & PoliSci, `G = 71`, CR1) | `+0.0412 [-0.022, +0.104]`, `std +0.51`, `p = 0.198` | `-0.0006 [-0.020, +0.019]`, `std -0.01`, `p = 0.955` | `+0.0186`, `p = 0.591` |
| **S2b** | Rule-based 4-cell collapsed disc. FEs (`G = 71`, CR1) | `+0.0411 [-0.022, +0.104]`, `std +0.51`, `p = 0.199` | `-0.0008 [-0.020, +0.018]`, `std -0.01`, `p = 0.931` | `+0.0178`, `p = 0.608` |
| **S2c** | Recode Team 33 `mdegree 0 → 5` (`G = 71`, CR1) | `+0.0649 [-0.004, +0.134]`, `std +0.80`, `p = 0.065` | `+0.0008 [-0.018, +0.020]`, `std +0.01`, `p = 0.932` | `+0.0507`, `p = 0.140` |
| **S3a** | Baseline team-level OLS, HC1 (`N = 71, df = 52/53`) | `+0.0845 [+0.013, +0.156]`, `std +1.05`, `p = 0.0218` | `+0.0109 [-0.002, +0.024]`, `std +0.15`, `p = 0.1005` | `+0.0739`, `p = 0.0108` |
| **S3b-base** | Baseline `G = 67` team CR2 (Satterthwaite `df = 9.6/13.1/6.9`) | `+0.0845 [+0.005, +0.164]`, `std +1.05`, `p = 0.0392` | `+0.0109 [-0.003, +0.024]`, `std +0.15`, `p = 0.1047` | `+0.0739`, `p = 0.0330` |
| **S3b-S2a** | **Discipline shares `G = 71` team CR2 (`df = 13.0/16.4/9.7`)** | **`+0.0412 [-0.033, +0.116]`, `std +0.51`, `p = 0.254`** | **`-0.0006 [-0.024, +0.022]`, `std -0.01`, `p = 0.960`** | `+0.0186`, `p = 0.646` |
| **S3c** | Webb wild bootstrap (`B = 9,999`, 0 failed draws): Base / S2a | Base `p = 0.0076` / S2a `p = 0.270` | Base `p = 0.0882` / S2a `p = 0.972` | Base `p = 0.0030` / S2a `p = 0.631` |
| **S2a-T33*** | *Post-lock fairness:* S2a CR2 excl. Team 33 (`G = 70`) | `+0.0598 [-0.003, +0.122]`, `std +0.74`, `p = 0.0598` | `+0.0092 [-0.003, +0.021]`, `std +0.13`, `p = 0.121` | `+0.0421`, `p = 0.147` |
| **S2a-C68*** | *Post-lock fairness:* S2a CR2 complete-68 excl. 33/86/95 | `+0.0601 [-0.002, +0.123]`, `std +0.75`, `p = 0.0584` | `+0.0092 [-0.003, +0.021]`, `std +0.13`, `p = 0.118` | `+0.0427`, `p = 0.141` |
| **S2a-3342*** | *Post-lock fairness:* S2a CR2 excl. Teams 33 & 42 (`G = 69`) | `+0.0341 [-0.006, +0.074]`, `std +0.42`, `p = 0.0866` | `+0.0064 [-0.005, +0.017]`, `std +0.09`, `p = 0.231` | `+0.0274`, `p = 0.270` |
| **S4a** | BRW `AME_Z` stock+flow (`n = 1,210`): `i.mdegree` / `S2a` | `i.md +0.0180` (`std +1.01, p = 0.003`) / `S2a +0.0096` (`p = 0.175`) | `i.md +0.0029` (`p = 0.079`) / `S2a +0.0004` (`p = 0.849`) | `i.md p = 0.018` / `S2a p = 0.547` |
| **S4b** | Within-IV SD AME (`n = 1,253`): `i.mdegree` / `S2a` | `i.md +0.458` (`std +1.12, p = 0.003`) / `S2a +0.256` (`p = 0.133`) | `i.md +0.070` (`p = 0.066`) / `S2a +0.013` (`p = 0.792`) | `i.md p = 0.016` / `S2a p = 0.481` |
| **S5a** | **Stock models only (`n = 621, G = 69`)**: `i.mdegree` / `S2a` | `i.md +0.0159` (`p = 0.159`) / `S2a +0.0097` (`p = 0.300`) | `i.md +0.0031` (`p = 0.287`) / `S2a +0.0016` (`p = 0.495`) | `i.md p = 0.557` / `S2a p = 0.617` |
| **S5b** | **Flow models only (`n = 589, G = 63`)**: `i.mdegree` / `S2a` | `i.md +0.1064` (`p = 0.0004`) / `S2a +0.0174` (`p = 0.739`) | `i.md +0.0163` (`p = 0.133`) / `S2a -0.0136` (`p = 0.565`) | `i.md p = 0.003` / `S2a p = 0.792` |
| **S6a** | Team **median** AME (`CR2`): Base `G = 67` / `S2a G = 71` | `Base +0.0585` (`p = 0.144`) / `S2a +0.0403` (`p = 0.175`) | `Base +0.0072` (`p = 0.128`) / `S2a +0.0051` (`p = 0.216`) | `Base p = 0.119` / `S2a p = 0.257` |
| **S6b** | Within-IV 5%/95% Winsorized AME: `i.mdegree` / `S2a` | `i.md +0.0639` (`p = 0.013`) / `S2a +0.0357` (`p = 0.123`) | `i.md +0.0098` (`p = 0.013`) / `S2a +0.0038` (`p = 0.472`) | `i.md p = 0.002` / `S2a p = 0.282` |
| **S6c** | **Within-IV rank / monotonicity**: Unadj. & Rank OLS (`CR2`) | `AUC(G3>G1) = 0.538` (`p = 0.746`); OLS Base `p = 0.179`, S2a `p = 0.583` | `Spearman ρ = 0.055` (`p = 0.648`); OLS Base `p = 0.364`, S2a `p = 0.862` | OLS Base `p = 0.605`, S2a `p = 0.648` |
| **S7** | Drop Team 42 (`n = 2` Anti): `i.mdegree` / `S2a` | `i.md +0.0517` (`p = 0.0011`) / `S2a +0.0152` (`p = 0.530`) | `i.md +0.0075` (`p = 0.142`) / `S2a -0.0034` (`p = 0.729`) | `i.md p = 0.001` / `S2a p = 0.904` |
| **S7** | Drop Team 13 (`+0.360` Pro): `i.mdegree` / `S2a` | `i.md +0.0810` (`p = 0.0102`) / `S2a +0.0368` (`p = 0.240`) | `i.md +0.0138` (`p = 0.0101`) / `S2a +0.0015` (`p = 0.872`) | `i.md p = 0.003` / `S2a p = 0.521` |
| **S8a** | *Pro-defense:* Group 3 vs. Rest (`31 vs 40`): `i.mdegree` / `S2a CR2` | `i.md +0.0400` (`p = 0.0136`) / `S2a +0.0224` (`p = 0.359`) | *(distinct binary estimand)* | — |
| **S8b** | Symmetric mean cutoffs (`<=3` vs `>=5`, `9 vs 26`): `i.mdegree` / `S2a CR2` | `i.md +0.0064` (`p = 0.766`) / `S2a -0.0241` (`p = 0.498`) | *(distinct group definition)* | — |
| **S8c** | Symmetric majority (`p12>0.5` vs `p56>0.5`, `5 vs 31`, `S2a CR2`) | `+0.0068 [-0.075, +0.088]`, `std +0.08`, `p = 0.849` | *(distinct group definition)* | — |
| **S9** | **Individual dyads (`indiv3−indiv1` / `indiv_att`, CR1)**: Arch. `G=69` / Clean all-71 (`S9b`) / Obs-cov `G=70` (`S9c`) / Complete `G=68` (`S9e`) | Arch `+0.0499 (p = 0.0047)` / All-71 `+0.0365 (p = 0.135)` / Obs-70 `+0.0453 (p = 0.089)` / C68 `+0.0441 (p = 0.0062)` | Arch `+0.0082 (p = 0.037)` / All-71 `+0.0032 (p = 0.611)` / Obs-70 `+0.0043 (p = 0.520)` / C68 `+0.0066 (p = 0.074)` | *(2,680 / 2,712 / 2,502 / 2,568 dyads)* |
| **S11a** | Equal-model weighting `w = 1` *(distinct estimand)*: `i.mdegree` / `S2a` | `i.md +0.0542` (`p = 0.024`) / `S2a +0.0063` (`p = 0.840`) | `i.md +0.0045` (`p = 0.574`) / `S2a -0.0092` (`p = 0.454`) | `i.md p = 0.088` / `S2a p = 0.695` |
| **S11b** | `+ pbelief` (mediator) / Drop Team 27 (`i.mdegree`, CR1) | `+pbelief +0.0837 (p = 0.010)` / `No-27 +0.0861 (p = 0.007)` | `+pbelief +0.0114 (p = 0.043)` / `No-27 +0.0117 (p = 0.052)` | `p = 0.0033` / `p = 0.0031` |
| **S12** | **Joint clean benchmark: within-IV SD AME + S2a + CR2 (`G = 71`)** | **`+0.256 [-0.138, +0.650]`, `std +0.625`, `p = 0.183`** | **`+0.013 [-0.100, +0.126]`, `std +0.035`, `p = 0.809`** | `+0.124`, `p = 0.532` |
| **S12-verif** | **Joint clean benchmark: BRW `AME_Z` stock+flow + S2a + CR2 (`G = 71`)** | **`+0.0096 [-0.007, +0.026]`, `std +0.540`, `p = 0.226`** | **`+0.0004 [-0.005, +0.005]`, `std +0.026`, `p = 0.862`** | `+0.0046`, `p = 0.592` |

### 3.2 Tail Outcomes (`S10`, `S12`) & Pro-Defense Group 3 vs. Rest Ladder

Pro-immigration teams' lower rate of reporting large negative estimates is the single most persistent feature of the dataset under the authors' original pooled `neg10s` indicator, especially in the `group3` vs. rest comparison (`31` vs. `40` teams, bypassing sparse Group 1). However, the stepwise tail ladder reveals that this signal depends critically on how "extreme negative" is defined:

| Tail Specification (Team Base Rate Neg / Pos) | Negative Tail: Col 6 `group3 − group1` | Negative Tail: Col 4 `proindex` | Negative Tail: `group3` vs. Rest (`S2a CR2`) | Positive Tail: Col 9 `group3 − group1` | Positive Tail: Col 7 `proindex` |
|---|---|---|---|---|---|
| **Baseline `neg10s`/`pos10s` (`|z|>1.645`, `i.mdegree`, CR1)** `[10.3% / 7.0%]` | `-0.2739` (`p = 0.032`) | `-0.0514` (`p = 0.015`) | `-0.1573` (`p = 0.0028`, `i.md`) | `+0.0868` (`p = 0.015`) | `+0.0192` (`p = 0.099`) |
| **S3b: Baseline `G = 67` team CR2** `[10.3% / 7.0%]` | `-0.2739` (`p = 0.087`) | `-0.0514` (`p = 0.047`) | — | `+0.0868` (`p = 0.059`) | `+0.0192` (`p = 0.168`) |
| **S2a + CR2: Disc. shares on orig. `neg10s`/`pos10s`** `[10.3% / 7.0%]` | `-0.2048` (`p = 0.090`) | `-0.0466` (`p = 0.040`) | **`-0.1526` (`p = 0.0034`)** | `+0.0407` (`p = 0.266`) | `+0.0061` (`p = 0.616`) |
| **S10a: Fix `t75m14` missing-`z` bug only (`NA`, `i.mdegree`)** | `-0.2694` (`p = 0.034`) | `-0.0512` (`p = 0.015`) | — | *(unaffected)* | *(unaffected)* |
| **S10b: Two-tailed `|z|>1.96`, pooled cuts (`i.mdegree` / `S2a CR2`)** `[8.9% / 6.7%]` | `-0.2333` (`p = 0.095`, `i.md`) | `-0.0449` (`p = 0.045`, `i.md`) | **`-0.1384` (`p = 0.0082`)** | `+0.0836` (`p = 0.019`, `i.md`) | `+0.0187` (`p = 0.111`, `i.md`) |
| **S10c-sens: Within-IV model-wt 10%/90% + `|z|>1.96` (`S2a`)** `[9.7% / 7.1%]` | `-0.1561` (`p = 0.141`, CR1) | `-0.0260` (`p = 0.124`, CR1) | **`-0.1029` (`p = 0.0387`, CR2)** | `+0.0185` (`p = 0.608`, CR1) | `+0.0032` (`p = 0.796`, CR1) |
| **S10c / S12: Pre-spec. within-IV team-wt 10%/90% + `|z|>1.96`** `[5.8% / 6.1%]` | `i.md -0.039 (p = 0.167)` / **`S12 -0.032 (p = 0.382)`** | `i.md -0.012 (p = 0.196)` / **`S12 -0.009 (p = 0.386)`** | **`-0.0410` (`p = 0.205`, CR2)** | `i.md +0.051 (p = 0.118)` / **`S12 +0.003 (p = 0.935)`** | `i.md +0.011 (p = 0.329)` / **`S12 -0.002 (p = 0.889)`** |
| **S10d: All signed significant `|z|>1.96`, no 10% cut (`S2a`)** `[25.4% / 16.9%]` | `-0.0430` (`p = 0.732`, CR1) | `-0.0057` (`p = 0.843`, CR1) | `-0.0958` (`p = 0.142`, CR2) | `+0.0347` (`p = 0.654`, CR1) | `+0.0075` (`p = 0.681`, CR1) |

**Why the `neg10s` result shifts across definitions:** Equal-team-weighted within-IV 10th/90th cutoffs (`stock -0.026 / +0.0104`, `flow -0.1789 / +0.163`, `changeflow -0.3798 / +0.050`) tighten the `flow` threshold from `-0.071` to `-0.179` while admitting extreme `stock` estimates, reducing the equal-team negative-tail base rate from `10.3%` to `5.8%`. Thus, while `group3` vs. rest remains nominally significant under both pooled cutoffs (`-15.3 pp` / `-13.8 pp`) and the pooled set of model-weighted within-IV indicators (`-10.3 pp, p = 0.039`), pro-immigration teams show no statistically reliable gap in either the pre-specified equal-team-weighted within-IV 10% tails (`-4.1 pp, p = 0.205`) or overall signed-significant negative findings (`negsig_196`: `-9.6 pp, p = 0.142`; Pro–Anti `-4.3 pp, p = 0.732`). Positive tails (`pos10s`) attenuate sharply under non-singleton discipline controls across every definition (`p = 0.21–0.98`).

### 3.3 Leave-One-Team-Out (LOTO) & All 9 Anti-Immigration Teams (`S7`)

Full 71-team LOTO results across Cols 1–9 are saved in [`loto_results.csv`](loto_results.csv) (`1,278` rows). Under `Baseline i.mdegree` (CR1), Col 3 remains `p < 0.02` across all 71 drops (`+0.0517` to `+0.1006`; max `p = 0.0199`); even the largest point-estimate shift—dropping Team 42—still lowers `p` to `0.0011` because Group 1's SE halves. Under `S2a` discipline shares (CR1), only `1/71` drops reaches `p < 0.05` (dropping singleton Pro-imm Team 33: `+0.0598, CR1 p = 0.0288, CR2 p = 0.0598`), and `0/71` reaches `p < 0.05` on Col 1.

| Anti Team (`group1 = 1`) | `mdegree` (Singleton?) | Models `n` | `proindex` | Team Mean AME | Baseline Col 3 without team (`est`, `SE`, `p`) | S2a Col 3 without team (`est`, `SE`, `p`) |
|---:|---|---:|---:|---:|---|---|
| **Team 28** | `33` (No) | 24 | `2.67` | `-0.0009` | `+0.1006` (`0.0331`, `p = 0.0034`) | `+0.0494` (`0.0330`, `p = 0.139`) |
| **Team 36** | `3` (No) | 6 | `1.00` | `+0.0016` | `+0.0904` (`0.0364`, `p = 0.0155`) | `+0.0370` (`0.0368`, `p = 0.318`) |
| **Team 39** | `3` (No) | 12 | `2.33` | `-0.0719` | `+0.0899` (`0.0377`, `p = 0.0199`) | `+0.0403` (`0.0360`, `p = 0.267`) |
| **Team 42** | `3` (No) | **2** | `3.33` | **`-0.2580`** | **`+0.0517` (`0.0152`, `p = 0.0011`)** | **`+0.0152` (`0.0241`, `p = 0.530`)** |
| **Team 46** | `36` (**Yes**) | 24 | `3.67` | `+0.0028` | `+0.0845` (`0.0310`, `p = 0.0081`, *0 change*) | `+0.0483` (`0.0342`, `p = 0.162`) |
| **Team 47** | `1` (**Yes**) | 12 | `2.00` | **`+0.0436`** | `+0.0845` (`0.0310`, `p = 0.0081`, *0 change*) | `+0.0531` (`0.0306`, `p = 0.087`) |
| **Team 60** | `5` (No; no G3 overlap) | 24 | `1.00` | `+0.0054` | `+0.0897` (`0.0342`, `p = 0.0106`) | `+0.0449` (`0.0330`, `p = 0.178`) |
| **Team 75** | `40` (No; no G3 overlap) | 18 | `3.33` | `-0.0630` | `+0.0795` (`0.0333`, `p = 0.0198`) | `+0.0362` (`0.0338`, `p = 0.289`) |
| **Team 94** | `4` (No) | 12 | `2.00` | `-0.0602` | `+0.0917` (`0.0358`, `p = 0.0127`) | `+0.0395` (`0.0358`, `p = 0.273`) |

*Most influential Pro-immigration team under `S2a`: **Team 33** (`mdegree = 0` singleton, `n = 20`, `mean_ame = -0.268`, 1/3 members observed) — dropping Team 33 moves `S2a` Col 3 from `+0.0412` (`CR2 p = 0.254`) to `+0.0598` (`CR1 p = 0.0288`, `CR2 p = 0.0598`) and Col 1 from `-0.0006` to `+0.0092` (`CR2 p = 0.121`).*

### 3.4 Supplementary Archive Bug-Fix Audits (`B1–B4`)

| Audit | Archived Bug / Design Flaw | Archived Result | Corrected / Out-of-Sample Result | Takeaway |
|---|---|---|---|---|
| **B1** | Tables S3–S4 peer weights: `iw = 1/(pscore_1*nmodel)` drops 75 models across 5 teams (4 completely + 1 row of Team 64; `N = 1,178, G = 67`) and inverts quality weights (`02_Main_Regs.do:186–214`) | `pos10s proindex`: `+0.0352 (p = 0.031)`; `neg10s proindex`: `-0.0465 (p = 0.031)` | Correct `aw = pscore/nmodel` (`N = 1,253, G = 71`): `pos10s proindex` drops to **`+0.0170 (p = 0.133)`** (`N = 1,178`: `+0.0159, p = 0.172`); `neg10s proindex` strengthens slightly to **`-0.0561 (p = 0.011)`** | Weight inversion artificially made continuous `pos10s` significant at `p < 0.05`; fixing it aligns Tables S3–S4 with Table 1. |
| **B2** | Spec curve (`03_Robustness.do` & `06_Spec_Curve.Rmd:53`): 152 reused `g1g3_*` labels merged across 3 families (30 star disagreements), unsigned `abs()`, z-cutoffs, "883" text mismatch, `03_Robustness.do:1085` malformed conditional | Archived merged: `726/823 (88.2%)`; With-FE `715/774 (92.4%)`. Unmerged workbook (`1,127` posted rows, `z > 1.64`): `985/1,127 (87.4%)`, split **`15/65 (23.1%)` No-FE** vs. **`970/1,062 (91.3%)` With-FE** | Clean exact-`t`, signed 570 Table 1-DV specs: at `p < 0.05`, **`4/30 (13.3%)` No-FE** vs. **`464/540 (85.9%)` With-FE** (at `p < 0.10`: `26.7%` No-FE vs. `96.7%` With-FE) | The "92% significant" specification curve overwhelmingly repeats singleton-removing discipline FEs across 18/19 control sets. |
| **B3** | Table 2 expected AME (`05_Expected_AME.do`): in-sample 58-cell `mame` includes 24 single-team cells (129 models, incl. Teams 42 & 13) | Archived in-sample `mame` (`n = 1,253`): Col 3 **`+0.0582 (p = 0.025; 69% of 0.0845)`**; Col 1 `+0.0071 (p = 0.106, printed *)` | **LOTO additive 8-dummy model (`n = 1,253`):** Col 3 **`-0.0039 (p = 0.714)`**, Col 1 `+0.0027 (p = 0.341)`. **Peer-supported cells (`n = 1,124, G = 67`):** observed `ame = +0.0575 (p = 0.006)`, in-sample `mame = +0.0216 (p = 0.015)`, **LOTO 58-cell `mame = +0.0111 (p = 0.274; 19% of observed)`** | Held-out prediction sharply attenuates Table 2's expected-AME contrast, showing strong in-sample overfitting (though the two designs do not isolate the exact share from single-team cells alone). |
| **B4** | Table S9 seniority (`03_Robustness.do:108–122`): `oldimm >= 5` silently codes missing Team 27 as `oldpro = 1` | Archived (`G = 71`, `i.mdegree`): `oldpro − oldanti = +0.0610 (p = 0.0001)` | Propagating `NA` (`G = 70`): `i.mdegree` = `+0.0632 (p = 0.0001)`; **`S2a` discipline shares = `+0.0205 (p = 0.415)`** | The `NA` bug barely affects Table S9, but like Table 1, Table S9 depends on singleton-removing `i.mdegree`. |

### 3.5 Where Pre-Run Predictions Held vs. Failed

Evaluating actual outcomes honestly against our pre-run predictions in [`robustness_plan.md`](robustness_plan.md):

| Check | Pre-Run Prediction (`robustness_plan.md`) | Actual Result | Assessment |
|---|---|---|---|
| **S1** | Neon expected Teams 33 & 47 to explain most of the jump; Opus estimated 50–67%, leaving room for common-support adjustment. | Teams 33 & 47 explain **54.9%** (Col 3), **72.9%** (Col 2), **77.8%** (Col 1); all 4 singletons explain **72.0% / 76.5% / 76.4%**. | **Held (Opus's split spot-on for Col 3):** Singletons drive ~3/4 of the jump, while ~1/4 (`+0.012` on Col 3) reflects within-discipline adjustment on `G = 67`. |
| **S2 + Team 33** | Neon predicted sharp attenuation below `p < 0.05`; Opus expected Col 3 around `p = 0.05–0.15`. | All-71 `S2a CR2` Col 3 = `+0.041 (p = 0.254)`, Col 1 = `-0.0006 (p = 0.960)` — *stronger attenuation than Opus predicted*, **but** dropping Team 33 alone restores Col 3 to `+0.060 (p = 0.060)`. | **Partially held / key update:** Attenuation is sharp on all 71 teams, yet highly sensitive in the opposite direction to Team 33 alone. |
| **S3** | Expected CR2/Webb bootstrap to push borderline `p < 0.05` Baseline contrasts closer to or above `0.05`. | On Baseline `G = 67`, CR2 `p` rises to `0.039` (Col 3) and `0.033` (Col 2) — **still `< 0.05`** (Webb `p = 0.008 / 0.003`); Col 1 rises to `0.105`; continuous `neg10s` Col 4 remains `p = 0.047`, while the four tail contrasts (Cols 5, 6, 8, 9) cross above `0.05` (`0.059–0.098`). | **Failed on Baseline Cols 2–3 AME & Col 4; held on Col 1 & tail contrasts:** Inference correction *alone* does not overturn Baseline Cols 2–3. |
| **S4 & S6b** | Neon predicted scale harmonization (`S4`) and Winsorizing (`S6b`) would weaken `t`-stats; Opus & Sol warned `t`-stats could rise because denominator noise also shrinks. | Under `i.mdegree`, `S4a` & `S4b` strengthen Col 3 vs. full Baseline (`p = 0.008 → 0.003`, though `S4a` weakens Col 3 vs. its same-sample stock+flow raw comparator `p = 0.00053 → 0.00312`) while weakening Col 1 (`0.061 → 0.079 / 0.066`) and Col 2 (`0.003 → 0.018 / 0.016`); `S6b` strengthens Cols 1–2 (`p = 0.013` and `0.002`) while slightly weakening Col 3 (`0.008 → 0.013`). Under `S2a`, all remain NS (`p = 0.12–0.85`). | **Mixed (Opus & Sol's two-sided warning vindicated):** Scale/outlier trimming reduces residual variance alongside numerator shifts, producing mixed `t`-stat changes under `i.mdegree`. |
| **S5, S6a, S6c** | Consensus `stock` would be small/NS; medians & within-IV ranks framed as open two-sided checks. | `stock` alone is NS even with `i.mdegree` (`p = 0.16–0.56`); team medians (`CR2`) are NS even on Baseline `G = 67` (`p = 0.12–0.14`); all rank/AUC checks are null (`ρ = 0.055`, `AUC = 0.538`, rank OLS `p = 0.18 / 0.58`). | **Held (`stock`); Informative (open checks):** No broadly distributed monotonic shift across teams; the pattern lives in `flow` tails rather than typical team estimates. |
| **S7 (Drop 13 & 42)** | Predicted dropping Team 13 or Team 42 individually would weaken Baseline Cols 1–3. | Dropping Team 13 **strengthened** Baseline Col 1 (`0.0109 → 0.0138, p = 0.010`); dropping Team 42 cut Baseline Col 3 by 39% (`0.0845 → 0.0517`) yet **lowered** `p` (`0.008 → 0.0011`) via SE halving (while collapsing `S2a` Col 3 to `+0.015, p = 0.530`). | **Failed on `i.mdegree` p-values:** Extreme teams inflate cluster variance as well as shifting point estimates. |
| **S8a–c & S9** | Expected `S8a` (`group3` vs. rest) might hold, `S8b` (`<=3` vs `>=5`) would collapse; `S9` dyads framed as open. | `S8a` holds on orig. `neg10s` (`S2a CR2 p = 0.0034`) but not `ame` (`p = 0.359`); `S8b` collapses completely even with `i.mdegree` (`+0.006, p = 0.766`); `S9` dyads are NS on all 71 teams (`p = 0.135 / 0.180`) and `p = 0.0062` on complete-68 teams (excluding Team 33). | **Held (`S8`); Informative (open prediction, `S9`):** Confirms both the fragility of asymmetric Group 1 coding and the two-way pivot role of Team 33. |
| **S10 & S12** | Expected `S10a` tiny, `S10b` modest, `S10c` noticeable attenuation; `S12` open on `neg10s`. | `S10a` tiny (`-0.274 → -0.269`); `S10b` modest; **`S12` (and `S10c` under `S2a`)** span `p = 0.183–0.976` (including `S12` `group3` vs. rest `neg10s_iv_196`: `-4.1 pp, p = 0.205`), while `S10c` under `i.mdegree` is NS at `0.05` (`p = 0.076–0.621`, Col 8 `p = 0.0759`) and model-weighted within-IV `group3` vs. rest stays `-10.3 pp (p = 0.039)`. | **Held (stronger attenuation on team-wt tails):** Negative-tail avoidance holds under pooled/model-weighted definitions, not equal-team-weighted within-IV 10% tails. |

---

## 4. Transparent Role-Based AI Disclosure & Multi-Model Alignment

This reproduction and robustness audit was executed using a **three-model adversarial alignment protocol** under strict blinding (zero inspection of external critiques, commentaries, or files outside the isolated analysis workspace):

- **Gemini 4 Neon (`xhigh`, Coordinator & Lead Implementer):** Conducted initial codebase/data inspection and Europe PMC article verification, drafted the pre-run robustness plan, authored and debugged the clean-start reproduction script [`analysis.R`](analysis.R), generated all tables and [`robustness.png`](robustness.png), and drafted this report and [`report.html`](report.html).
- **Claude Opus 5.5 (`high`, Independent Statistical & Fairness Reviewer):** Independently reproduced Table 1 in R, audited data/code claims in Step 1 (identifying unused `ame_z`, `degree1` singleton Team 70, `HC3` singularity, text/caption discrepancies), reshaped Step 2 to add pro-defense checks (`S8a`, `S6c`, `S9`) and two-sided predictions, audited Step 3 statistical interpretation and fairness (catching the two-way Team 33 fragility under `S2a CR2`, the `iv_w_cuts` weighting bug, subset SD drift, and figure clarity), and reviewed this final report.
- **GPT-6.2 Sol (`high`, Independent Code & Numeric Verifier):** Independently verified Table 1 against `02_Main_Regs.log` and `PMC12757037`, audited overlap counts (`5` overlapping Group 1 teams), specification-curve `g1g3_*` label collisions (`B2`), and Table S9 `oldimm` bugs (`B4`), pruned and sharpened Step 2 estimands (`S1` common-support decomposition, `S4b` uncentered IV-SD, `B3` additive LOTO), executed independent clean-start `analysis.R` verification in Steps 3 and 4 (catching the `iv_w_cuts` grouping bug, `S9c` post-imputation covariate mismatch, `S9e` dyad count typo, `03_Robustness.do:1085` malformed conditional, and final rounding checks), and reviewed this final report.

### Final Sign-Off & Recorded Nuance
All three models aligned on and signed off on the final substantive verdict after incorporating the Step 4 edits above. Two explicit interpretative nuances from the independent reviewers are recorded verbatim:

> **Claude Opus 5.5:** *"The joint clean benchmark (S12) is inconclusive rather than null. Its Col 3 point estimate (`std +0.63`) keeps the hypothesized sign at about 60% of the published magnitude, and its 95% CI includes effects as large as the published one. The audit therefore shows that the published precision and robustness are overstated. It does not show that ideological bias is absent."*

> **GPT-6.2 Sol:** *"The nine Table 1 models reproduce, and the evidence supports an association whose size and precision depend on the specification. All nine S12 tests had `p = 0.183–0.976`, and the Pro–Anti interval still allows a sizable positive association."*

A complete step-by-step record of agreements, disagreements, bugs caught, and refinements across all three models is documented in [`alignment_log.md`](alignment_log.md).
