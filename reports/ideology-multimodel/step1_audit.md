# Step 1 Audit: Baseline Reproduction & Deep Data/Code Audit

**Target study:** Borjas, G. J., & Breznau, N. (2026). Ideological bias in the production of research findings. *Science Advances*, 12(1), eadz7173. [https://doi.org/10.1126/sciadv.adz7173](https://doi.org/10.1126/sciadv.adz7173) (Europe PMC full text: `PMC12757037`).

**Multi-model reconciliation:** Reconciled across Gemini 4 Neon (coordinator), Claude Opus 5.5, and GPT-6.2 Sol. All models worked strictly inside `scratch_ideology_multimodel/` with no external critique searches and no pre-Step-2 robustness regressions run (aside from Opus 5.5 flagging a descriptive bivariate check confirming the authors' own `ideology_results.dta` row `00`, and team-level HC1 SE verification on Col 1).

---

## 1. Computational Reproduction of Table 1

All nine columns of Table 1 reproduce **identically to 7 decimal places** against the archived Stata log (`code/Log Files/02_Main_Regs.log`, lines 339–1816) from `data/df.dta` (1,253 valid model observations across 71 teams; raw `data/cri.csv` matches `df.dta` `ame` with max absolute difference = `0`) using R `lm(..., weights = 1/nmodel)` with Stata-equivalent cluster-robust variance `sandwich::vcovCL(..., cluster = ~teamid, type = "HC1", cadjust = TRUE)` and `df = G - 1 = 70`.

| Table 1 Col | Outcome | Ideology Regressor / Contrast | Published Table 1 (`PMC12757037`) | Stata Log (`02_Main_Regs.log`) | R Reproduction (exact) | Exact `t` | Exact `p` (`df = 70`) | `R²` (Pub / Log) | Printing / Star Discrepancy? |
|---:|---|---|---|---|---|---:|---:|---|---|
| (1) | `ame` | `proindex` (mean sentiment, 1–6) | `0.011* (0.006)` | `0.0108737 (0.0056998)` | `0.0108737 (0.0056998)` | `1.908` | `0.0605` | `0.062` / `0.0617` | Exact (`*` = `p < 0.10`; NS at `0.05`) |
| (2) | `ame` | `p12` (% anti-imm) | `-0.050** (0.025)` | `-0.0503799 (0.0252584)` | `-0.0503799 (0.0252584)` | `-1.995` | `0.0500` | `0.065` / `0.0648` | Exact (`p = 0.04998`, razor-thin `< 0.05`) |
| (2) | `ame` | `p56` (% pro-imm) | `0.023 (0.019)` | `0.0234775 (0.0193443)` | `0.0234775 (0.0193443)` | `1.214` | `0.2290` | — | Exact |
| (2) | `ame` | **Diff: `p56 - p12`** | `0.074** (0.024)` | `0.0738574 (0.0242554)` | `0.0738574 (0.0242554)` | `3.045` | `0.0033` | — | Exact |
| (3) | `ame` | `group1` (anti-imm team) | `-0.057* (0.031)` | `-0.0572476 (0.0306365)` | `-0.0572476 (0.0306365)` | `-1.869` | `0.0659` | `0.071` / `0.0710` | Exact (`*` = `p < 0.10`) |
| (3) | `ame` | `group3` (pro-imm team) | `0.027* (0.015)` | `0.0272754 (0.0147459)` | `0.0272754 (0.0147459)` | `1.850` | `0.0686` | — | Exact (`*` = `p < 0.10`) |
| (3) | `ame` | **Diff: `group3 - group1`** | `0.085** (0.031)` | `0.0845230 (0.0310270)` | `0.0845230 (0.0310270)` | `2.724` | `0.0081` | — | Exact (Headline contrast in text) |
| (4) | `neg10s` | `proindex` | `-0.051** (0.021)` | `-0.0514097 (0.0206502)` | `-0.0514097 (0.0206502)` | `-2.490` | `0.0152` | `0.096` / `0.0957` | Exact |
| (5) | `neg10s` | `p12` | `0.081 (0.103)` | `0.0809324 (0.1028085)` | `0.0809324 (0.1028085)` | `0.787` | `0.4338` | `0.115` / `0.1151` | Exact |
| (5) | `neg10s` | `p56` | `-0.161** (0.064)` | `-0.1606565 (0.0642693)` | `-0.1606565 (0.0642693)` | `-2.500` | `0.0148` | — | Exact |
| (5) | `neg10s` | **Diff: `p56 - p12`** | `-0.242* (0.107)` | `-0.2415889 (0.1074294)` | `-0.2415889 (0.1074294)` | `-2.249` | `0.0277` | — | Star mismatch (`*` printed; `p = 0.028 < 0.05`) |
| (6) | `neg10s` | `group1` | `0.150 (0.123)` | `0.1499767 (0.1231782)` | `0.1499767 (0.1231782)` | `1.218` | `0.2275` | `0.133` / `0.1331` | Exact |
| (6) | `neg10s` | `group3` | `-0.124** (0.044)` | `-0.1238967 (0.0439937)` | `-0.1238967 (0.0439937)` | `-2.816` | `0.0063` | — | Exact |
| (6) | `neg10s` | **Diff: `group3 - group1`** | `-0.274* (0.125)` | `-0.2738734 (0.1252005)` | `-0.2738734 (0.1252005)` | `-2.187` | `0.0320` | — | Star mismatch (`*` printed; `p = 0.032 < 0.05`) |
| (7) | `pos10s` | `proindex` | `0.019* (0.012)` | `0.0192455 (0.0115145)` | `0.0192455 (0.0115145)` | `1.671` | `0.0991` | `0.087` / `0.0869` | Exact (`*` = `p < 0.10`; NS at `0.05`) |
| (8) | `pos10s` | `p12` | `-0.130* (0.057)` | `-0.1303656 (0.0568758)` | `-0.1303656 (0.0568758)` | `-2.292` | `0.0249` | `0.090` / `0.0909` | Star mismatch (`*` vs `p=0.025`); `R²` rounds to `0.091` |
| (8) | `pos10s` | `p56` | `-0.016 (0.041)` | `-0.0161202 (0.0412526)` | `-0.0161202 (0.0412526)` | `-0.391` | `0.6972` | — | Exact |
| (8) | `pos10s` | **Diff: `p56 - p12`** | `0.114* (0.045)` | `0.1142454 (0.0458145)` | `0.1142454 (0.0458145)` | `2.494` | `0.0150` | — | Star mismatch (`*` vs `p=0.015`); SE `0.0458` printed `0.045` |
| (9) | `pos10s` | `group1` | `-0.070* (0.037)` | `-0.0695299 (0.0377740)` | `-0.0695299 (0.0377740)` | `-1.841` | `0.0699` | `0.089` / `0.0893` | SE `0.0378` printed `0.037` |
| (9) | `pos10s` | `group3` | `0.017 (0.034)` | `0.0173149 (0.0339734)` | `0.0173149 (0.0339734)` | `0.510` | `0.6119` | — | Exact |
| (9) | `pos10s` | **Diff: `group3 - group1`** | `0.087* (0.035)` | `0.0868448 (0.0346823)` | `0.0868448 (0.0346823)` | `2.504` | `0.0146` | — | Star mismatch (`*` vs `p=0.015`) |

Additional published-text typos verified against `PMC12757037`: Table 1 caption refers to "columns 2, 5, and 9" (meant 2, 5, and 8), and Results text paragraph 27 cites "columns 8 and 12 in Table 1" (Table 1 has 9 columns; meant 6 and 9).

---

## 2. Reconciled Data, Coding, and Specification Audit Findings

### Finding A — Singleton Discipline Fixed Effects & Sparse Cross-Group Overlap (High Priority)
- **`i.mdegree` (13 levels) contains 4 single-team cells** with exact leverage $h_{ii}=1$, which fit perfectly and contribute zero identifying information to the ideology coefficients:
  - **Team 33** (`mdegree = 0`, reference category, 20 models): `proindex = 6`, Group 3 (Pro-imm), `mean_ame = -0.268` — the **most negative mean AME in the entire dataset**. Its `mdegree = 0` code exists solely because `backgr_degree1` and `backgr_degree2` are missing (its third member has `backgr_degree3 = 5`, yet `01_Data_Prep.do:138` assigns `mdegree = 0`). Note also (Opus 5.5 + Sol 6.2): Team 33 has only 1 of 3 members observed for attitude (`att3 = 6`), degree (`d3 = 5`), and hypothesis belief.
  - **Team 47** (`mdegree = 1`, 12 models): `proindex = 2`, Group 1 (Anti-imm), `mean_ame = +0.0436`, `pos10s = 0.333` — the **most positive Anti-immigration team** and highest `pos10s` rate in Group 1.
  - **Team 46** (`mdegree = 36`, 24 models): `proindex = 3.67`, Group 1 (Anti-imm), `mean_ame = +0.00282`, `neg10s = 0`.
  - **Team 59** (`mdegree = 2`, 24 models): `proindex = 3`, Group 2 (Moderate), `mean_ame = -0.00379`.
- **Every alternative discipline FE in the paper shares the exact same absorption/exclusion of Teams 33 and 47**: `i.degree1` listwise-drops Team 33 (`degree1 = NA`) and absorbs Team 47 (`degree1 = 1`) plus Team 70 (`degree1 = 7`, Opus 5.5); `i.counter2` has 15/27 singleton cells (absorbing 15 of 71 teams); and `04_Dyads.do:196` explicitly sets Team 33's `stats_i = .`.
- **Sparse overlap (Sol 6.2):** Only 7 of 9 Group 1 teams sit in non-singleton `mdegree` cells, and **only 5** (`teamid ∈ {28, 36, 39, 42, 94}`) sit in `mdegree` cells that also contain a Group 3 team (Teams 60 [`mdegree = 5`] and 75 [`mdegree = 40`] overlap only with Moderate teams).
- **Hypothesis for Step 2/3 (epistemic discipline note from Opus 5.5):** The paper emphasizes (Results, para 29) that unadjusted differences are small (`0.00` for `proindex`, `0.05` NS for `group3 - group1` in `ideology_results.dta`) and attributes the jump upon adding `i.mdegree` to substantive disciplinary confounding. Whether that jump reflects genuine disciplinary confounding or the mechanical removal of counter-directional singletons (Teams 33 & 47) is a key hypothesis to test directly in Step 3.

### Finding B — Model-Level WLS (`N = 1,253`) vs. Team-Level (`N = 71`) Finite-Sample SE Distortion (High Priority)
- All Table 1 RHS covariates (`proindex`, `p12`, `p56`, `group1`, `group3`, `stats_brw`, `topic_brw`, `t2`, `t3`, `mdegree`) are 100% invariant within each team. Under `1/nmodel` weights, point estimates and cluster-summed score vectors are algebraically identical to team-level OLS (`N = 71`).
- However, Stata's `cluster(teamid)` CR1 prefactor $\frac{G}{G-1}\frac{N-1}{N-K}$ uses $N = 1{,}253$ rather than $N = 71$. Exact reconciliation (Sol 6.2 + Opus 5.5): team-level HC1 SEs are **14.1% larger** for Cols 1, 4, 7 ($K = 18$: $\sqrt{(70/53)/(1252/1235)} = 1.1415$) and **15.2% larger** for Cols 2, 3, 5, 6, 8, 9 ($K = 19$: $\sqrt{(70/52)/(1252/1234)} = 1.1520$) — equivalently, the published SEs are **12.4%–13.2% smaller** than team-level HC1.
- Furthermore, Stata reports `F = .` (rank-deficient clustered VCE due to singleton dummies), and leverage-adjusted HC3 returns `NaN` on the full `i.mdegree` specification because singleton teams have $h_{ii} = 1$ (Opus 5.5). Proper small-cluster inference (HC2/CR2/HC3, wild cluster bootstrap, randomization inference) must be evaluated with singletons handled explicitly.

### Finding C — Outcome Scale Mixing, Unused `AME_Z`, and Extreme Leverage Outliers (High Priority)
- **Scale incompatibility:** Raw `ame` pools three immigration IV types with vastly different variances:
  - `stock` (621 models, 69 teams): SD = `0.0445`, range `[-0.409, +0.422]`, `neg10s = 0.8%`, `pos10s = 1.1%`.
  - `flow` (589 models, 63 teams): SD = `0.254` (**5.7× larger**), range `[-1.354, +2.470]`, `neg10s = 12.2%`, `pos10s = 10.0%`.
  - `changeflow` (43 models, 8 teams): SD = `0.320` (**7.2× larger**), range `[-0.570, +1.300]`.
- **Unused common-scale variable `ame_z` (caught independently by Sol 6.2 & Opus 5.5):** Both `cri.csv` and `df.dta` (as string `ame_z`) already include BRW's `AME_Z`, which rescales `flow` AMEs by `0.175169` so `flow` matches `stock`'s exact SD (`0.0445`), leaving `stock` and `changeflow` unscaled (`changeflow` retains SD `0.320` and still needs separate handling). Borjas & Breznau used raw `ame` and misdescribed all AMEs in the Methods/Results text as effects of a "one percentage point increase in the immigrant population share" (Opus 5.5). Outcomes also pool 6 single-item welfare DVs with 5 composite scales (`scale == 1`, 195 models) and multiple estimators (logit, ologit, OLS, LPM, etc.).
- **Extreme leverage teams:**
  - **Team 13** (Group 3, `n = 24`): `mean_ame = +0.360` (4.3× the headline gap) vs. `median_ame = +0.006`, driven by 6 highly imprecise `flow`/`changeflow` estimates (`+1.21` to `+2.47`, `z = 0.51–1.86`).
  - **Team 42** (Group 1, `n = 2` models only, both `scale == 1`): `mean_ame = -0.258`, `neg10s = 1.00`, receiving weight `0.50` per model (`56×` a 112-model team's per-model weight).
  - Across all 71 teams, group medians of team means are near zero (`-0.00085` Anti, `-0.00196` Moderate, `+0.00022` Pro). Note (Opus 5.5): team-weighted stock shares are balanced across groups (`0.55`, `0.47`, `0.55`), so scale mixing mainly injects variance and extreme single-team leverage rather than linear confounding.

### Finding D — Asymmetric Team Ideology Classification
- `group1 = (p12 > 0 & p56 <= 0.5)` (9 teams total; 7 non-singleton; 5 overlapping with Group 3) vs. `group3 = (p56 > 0.5)` (31 teams), with Teams 61 (`5, 2, 6`, `proindex = 4.33`) and 64 (`5, 2, 5`, `proindex = 4.00`) overridden from Group 1 to Group 3.
- Asymmetry places 3-person teams with `proindex = 3.33` (Team 42: `2, 4, 4`; Team 75: `5, 1, 4`) and `3.67` (Team 46: `5, 4, 2`) into "Anti-immigration" even though their mean attitudes exceed Moderate (`group2`) teams at `3.0`. Under symmetric majority (`p12 > 0.5`), only 5 teams are Anti-immigration (and 1 is singleton Team 47).

### Finding E — Tail Outcomes (`neg10s`, `pos10s`) Thresholds & Missing-`z` Bug
- **One-tailed vs. two-tailed `P < 0.05` (refined by Opus 5.5):** Main text paragraph 18 explicitly specifies a 5% one-tailed threshold (`|t| > 1.645`), whereas Table 1's caption and paragraph 27 omit "one-tailed" and write `P < 0.05`. Relative to two-tailed `|z| > 1.96`, 14 `neg10s` flags (plus 1 missing-`z` row) and 5 `pos10s` flags fail the 0.05 two-tailed cutoff (Sol 6.2).
- **Stata missing-value bug:** `t75m14` (Group 1 Team 75, `ame = -0.0733`, `z = NA`) is coded `neg10s = 1` and `negsig = 1` because Stata evaluates `. > 1.645` as `TRUE` (`01_Data_Prep.do:420, 427`).
- **Pooled unweighted cutoffs:** Cutoffs `<-0.071` and `>0.052` are hardcoded unweighted 10th/90th percentiles pooled across `stock` and `flow`, making `neg10s`/`pos10s` overwhelmingly indicators of large `flow` estimates.

### Finding F — Secondary Pipeline & Supplementary Code Bugs
- **Inverted & dropping quality weights in Tables S3–S4 (`02_Main_Regs.do:186–214`):** `gen pscore_1 = pscore - 3.190467` followed by `[iw = 1/(pscore_1*nmodel)]` produces non-positive weights for 75 models across 5 teams (completely dropping Teams 22, 47, 82, 101 plus 1 of 16 rows of Team 64; `N` drops from 1,253 to 1,178, `G` from 71 to 67) and **inverts** peer quality weighting (giving highest weight to low-quality models just above `3.19`, directly opposite to Table S2's `[aw = pscore/nmodel]`).
- **Specification curve aggregation bug (`03_Robustness.do:497–645` & `06_Spec_Curve.Rmd:53`, caught by Sol 6.2 + Opus 5.5):** `03_Robustness.do` reuses identical `g1g3_*` model labels across 3 distinct regression families (152 reused labels); `06_Spec_Curve.Rmd` averages their absolute coefficients/SEs and takes only the first significance flag (30 groups disagree!), discards signs, uses normal `1.64`/`1.96` critical values, yields 726/823 vs. "883 models" printed in text, and 18/19 control sets absorb Teams 33 & 47.
- **Seniority (`oldimm`, Table S9) issues (Sol 6.2 + Opus 5.5):** Team 27 is absent from `sem_p.csv`, so continuous `oldimm` drops it while Stata's `oldimm >= 5` silently sets `oldpro = 1` (`. >= 5` is TRUE); `sem_p.csv` mean-imputes missing attitudes (`4.296552`, affecting Team 86's "senior" member) and covers fewer members than `team_size` for 11 teams.
- **Table 2 (`05_Expected_AME.do`) in-sample overfitting:** 24 of 58 specification cells (129 models), including the single most negative (`-0.380`, Team 42 alone) and most positive (`+0.453`, Team 13 alone) cells, contain only a single team, so `mame` predicts those teams with their own AMEs.
- **Team 27 broken hot-deck lookup (`01_Data_Prep.do:239–261, 338–340`):** Queries `mdegree == 40 & team_size == 1 & pmale == 0` (impossible by construction; `0 obs`), then hardcodes Team 96's values (`mdegree = 4`).
- **Harmless quirks (confirmed no impact on Table 1 ideology coefficients by Opus 5.5 + Sol 6.2):** Unweighted `center stats_brw topic_brw` (linear control rescaling), `01_Data_Prep.Rmd:328` `t2 = (team_size == 1)` (reparameterization with intercept + `t3`), phantom `u_teamid == 1` NA row in `df.dta` (dropped by `ame` missingness).
- **Qualitative conclusions (`Hrej`/`hresult`) & peer matching (Sol 6.2 + Opus 5.5):** `Hrej` varies within 16 teams and does not cleanly match numeric AME signs; `peer_mean` joins cleanly on truncated 100-char IDs (38 missing models across 3 teams, imputed via OLS into `pscore`), though upstream `001_subjective_voting_prep.R` relaxes text-description matching from 95% down to 80%.

---

## 3. Multi-Model Consensus on Primary Estimands

All three models agree on the estimand hierarchy for Step 2:
1. **Co-primary headline contrast:** **Table 1 Col (3) `group3 − group1` on `ame`** (`+0.0845`, SE `0.0310`, `p = 0.0081`) — the headline result emphasized in the Abstract, Figure 1D, text p-value, and Table 2 mechanism benchmark.
2. **Co-primary continuous slope:** **Table 1 Col (1) `proindex` on `ame`** (`+0.0109`, SE `0.0057`, `p = 0.0605`) — uses all 71 teams without post-hoc asymmetric categorization; already falls short of `p < 0.05` in baseline.
3. **Secondary main-outcome contrast:** **Table 1 Col (2) `p56 − p12` on `ame`** (`+0.0739`, SE `0.0243`, `p = 0.0033`).
4. **Secondary tail outcomes:** **Table 1 Cols (4)–(6) `neg10s`** and **Cols (7)–(9) `pos10s`**.

The target estimand is the **descriptive team-level association between pre-analysis researcher immigration attitudes and reported AMEs** (equal total weight per team), evaluated transparently at both `p < 0.05` and `p < 0.10` with exact p-values and 95% CIs.
