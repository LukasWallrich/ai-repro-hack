#!/usr/bin/env Rscript
# ==============================================================================
# Clean-Start Computational Reproduction & Pre-Specified Robustness Analysis
# Study: Borjas & Breznau (2026), "Ideological bias in the production of
#        research findings", Science Advances 12(1), eadz7173.
# Working directory: scratch_ideology_multimodel/ (relative paths only)
# Outputs:
#   - table1_reproduction.csv
#   - robustness_results.csv
#   - loto_results.csv
#   - robustness.png
# ==============================================================================

rm(list = ls())
options(scipen = 999, width = 140)
set.seed(20260101)

suppressPackageStartupMessages({
  library(haven)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(purrr)
  library(stringr)
  library(sandwich)
  library(lmtest)
  library(clubSandwich)
  library(readxl)
  library(ggplot2)
  library(scales)
  library(patchwork)
})

# ==============================================================================
# 0. LOAD DATA & RUN INTEGRITY ASSERTIONS
# ==============================================================================
df_raw <- read_dta("data/df.dta")
stopifnot(nrow(df_raw) == 1254)
stopifnot(sum(is.na(df_raw$ame)) == 1)

df <- df_raw %>%
  filter(!is.na(ame)) %>%
  mutate(
    teamid     = as.numeric(teamid),
    mdegree    = as.numeric(mdegree),
    mdegree_f  = factor(mdegree),
    ame        = as.numeric(ame),
    ame_z      = as.numeric(ame_z),
    z          = as.numeric(z),
    nmodel     = as.numeric(nmodel),
    w_inv      = 1 / nmodel,
    iv_type    = case_when(
      stock == 1      ~ "stock",
      flow == 1       ~ "flow",
      changeflow == 1 ~ "changeflow",
      TRUE            ~ "other"
    ),
    # Non-singleton discipline shares (S2a): observed members with degree codes 1..7
    n_deg_obs  = as.numeric(d1 > 0) + as.numeric(d2 > 0) + as.numeric(d3 > 0),
    sh_soc     = (as.numeric(d1 == 3) + as.numeric(d2 == 3) + as.numeric(d3 == 3)) / n_deg_obs,
    sh_polsci  = (as.numeric(d1 == 4) + as.numeric(d2 == 4) + as.numeric(d3 == 4)) / n_deg_obs,
    # Rule-based collapsed discipline cells (S2b): 4 non-singleton categories
    mdegree_coll = factor(case_when(
      mdegree == 3                           ~ "all_code3",
      mdegree == 4                           ~ "all_code4",
      mdegree %in% c(20, 33, 34, 35, 36, 40) ~ "mixed_3_or_4",
      TRUE                                   ~ "other_or_missing"
    ), levels = c("all_code3", "all_code4", "mixed_3_or_4", "other_or_missing")),
    # Team 33 recoded to observed member discipline 5 (S2c)
    mdegree_t33 = factor(ifelse(teamid == 33, 5, mdegree)),
    # Singleton indicator in original i.mdegree (Teams 33, 46, 47, 59)
    is_singleton = teamid %in% c(33, 46, 47, 59)
  )

stopifnot(nrow(df) == 1253)
stopifnot(n_distinct(df$teamid) == 71)
stopifnot(all(df$n_deg_obs >= 1))
stopifnot(all(!is.na(df$ame_z)))

# Verify raw cri.csv exact match on AME
cri_raw <- read_csv("data/cri.csv", show_col_types = FALSE) %>%
  filter(!is.na(u_teamid), u_teamid != 0, !is.na(AME))
stopifnot(nrow(cri_raw) == 1253)
stopifnot(max(abs(sort(cri_raw$AME) - sort(df$ame))) < 1e-12)

# Within-IV SDs and 5%/95% Winsorization cutoffs
iv_sds <- df %>%
  group_by(iv_type) %>%
  summarise(
    iv_sd  = sd(ame),
    iv_p05 = as.numeric(quantile(ame, 0.05)),
    iv_p95 = as.numeric(quantile(ame, 0.95)),
    .groups = "drop"
  )

# Weighted quantile helper (first sorted value where cumulative weight >= prob)
w_quantile_first <- function(x, w, prob) {
  ord <- order(x)
  xs  <- x[ord]
  ws  <- w[ord] / sum(w[ord])
  cw  <- cumsum(ws)
  xs[which(cw >= prob)[1]]
}

# Properly grouped equal-team-weighted within-IV 10th/90th cutoffs (S10c primary, fixed)
# AND model-weighted within-IV 10th/90th cutoffs (sensitivity, since changeflow has only 8 teams)
iv_cuts <- df %>%
  group_by(iv_type, teamid) %>%
  mutate(n_in_iv_team = n(), w_iv_team = 1 / n_in_iv_team) %>%
  ungroup() %>%
  group_by(iv_type) %>%
  summarise(
    w_p10_team = w_quantile_first(ame, w_iv_team, 0.10),
    w_p90_team = w_quantile_first(ame, w_iv_team, 0.90),
    w_p10_mod  = w_quantile_first(ame, rep(1, n()), 0.10),
    w_p90_mod  = w_quantile_first(ame, rep(1, n()), 0.90),
    .groups = "drop"
  )

# Assert corrected equal-team-weighted within-IV cutoffs
stopifnot(abs(iv_cuts$w_p10_team[iv_cuts$iv_type == "stock"]      - (-0.026))   < 1e-5)
stopifnot(abs(iv_cuts$w_p90_team[iv_cuts$iv_type == "stock"]      -   0.01041)  < 1e-5)
stopifnot(abs(iv_cuts$w_p10_team[iv_cuts$iv_type == "flow"]       - (-0.17891)) < 1e-5)
stopifnot(abs(iv_cuts$w_p90_team[iv_cuts$iv_type == "flow"]       -   0.163)    < 1e-5)
stopifnot(abs(iv_cuts$w_p10_team[iv_cuts$iv_type == "changeflow"] - (-0.37979)) < 1e-5)
stopifnot(abs(iv_cuts$w_p90_team[iv_cuts$iv_type == "changeflow"] -   0.05)     < 1e-5)

df <- df %>%
  left_join(iv_sds, by = "iv_type") %>%
  left_join(iv_cuts, by = "iv_type") %>%
  group_by(iv_type) %>%
  mutate(
    ame_iv_sd    = ame / iv_sd,  # divide by within-IV SD WITHOUT centering (S4b)
    ame_win_iv   = pmin(pmax(ame, iv_p05), iv_p95),  # within-IV 5%/95% winsor (S6b)
    ame_rank_pct = (rank(ame, ties.method = "average") - 0.5) / n()  # within-IV midrank pct (S6c)
  ) %>%
  ungroup() %>%
  mutate(
    # Tail definitions (S10)
    neg10s_fix1645_na   = ifelse(is.na(z), NA_real_, as.numeric(ame < -0.071 & z > 1.645)),
    neg10s_fix1645_zero = ifelse(is.na(z), 0,        as.numeric(ame < -0.071 & z > 1.645)),
    neg10s_196          = ifelse(is.na(z), NA_real_, as.numeric(ame < -0.071 & z > 1.96)),
    pos10s_196          = ifelse(is.na(z), NA_real_, as.numeric(ame >  0.052 & z > 1.96)),
    # Primary pre-specified within-IV team-weighted 10th/90th cutoffs + |z| > 1.96
    neg10s_iv_196       = ifelse(is.na(z), NA_real_, as.numeric(ame <  w_p10_team & z > 1.96)),
    pos10s_iv_196       = ifelse(is.na(z), NA_real_, as.numeric(ame >  w_p90_team & z > 1.96)),
    # Sensitivity: within-IV model-weighted 10th/90th cutoffs + |z| > 1.96
    neg10s_ivmod_196    = ifelse(is.na(z), NA_real_, as.numeric(ame <  w_p10_mod & z > 1.96)),
    pos10s_ivmod_196    = ifelse(is.na(z), NA_real_, as.numeric(ame >  w_p90_mod & z > 1.96)),
    # All signed significant (no magnitude cutoff)
    negsig_196          = ifelse(is.na(z), NA_real_, as.numeric(ame <  0     & z > 1.96)),
    possig_196          = ifelse(is.na(z), NA_real_, as.numeric(ame >  0     & z > 1.96)),
    # Alternative group codings (S8)
    g_sym_mean_anti     = as.numeric(proindex <= 3.0),
    g_sym_mean_pro      = as.numeric(proindex >= 5.0),
    g_sym_maj_anti      = as.numeric(p12 > 0.5),
    g_sym_maj_pro       = as.numeric(p56 > 0.5)
  )

# Confirm exact group counts verified in Step 2
tm_check <- df %>% group_by(teamid) %>% slice(1) %>% ungroup()
stopifnot(sum(tm_check$g_sym_mean_anti) == 9, sum(tm_check$g_sym_mean_pro) == 26)
stopifnot(sum(tm_check$g_sym_maj_anti)  == 5, sum(tm_check$g_sym_maj_pro)  == 31)
stopifnot(sum(tm_check$group1) == 9, sum(tm_check$group2) == 31, sum(tm_check$group3) == 31)

# ==============================================================================
# 1. TEAM COLLAPSE & FIXED 71-TEAM REFERENCE SDs (FOR COMPARABLE STANDARDIZATION)
# ==============================================================================
make_team_df <- function(data, extra_outcomes = character(0)) {
  base_outs <- intersect(
    c("ame", "ame_z", "ame_iv_sd", "ame_win_iv", "ame_rank_pct",
      "neg10s", "pos10s", "neg10s_fix1645_na", "neg10s_fix1645_zero",
      "neg10s_196", "pos10s_196", "neg10s_iv_196", "pos10s_iv_196",
      "neg10s_ivmod_196", "pos10s_ivmod_196", "negsig_196", "possig_196",
      extra_outcomes),
    names(data)
  )
  data %>%
    group_by(teamid) %>%
    summarise(
      nmodel_sub       = n(),
      ame_median       = median(ame, na.rm = TRUE),
      across(all_of(base_outs), ~ mean(.x, na.rm = TRUE)),
      proindex         = first(proindex),
      p12              = first(p12),
      p56              = first(p56),
      group1           = first(group1),
      group2           = first(group2),
      group3           = first(group3),
      index            = first(index),
      g_sym_mean_anti  = first(g_sym_mean_anti),
      g_sym_mean_pro   = first(g_sym_mean_pro),
      g_sym_maj_anti   = first(g_sym_maj_anti),
      g_sym_maj_pro    = first(g_sym_maj_pro),
      stats_brw        = first(stats_brw),
      topic_brw        = first(topic_brw),
      pbelief          = first(pbelief),
      t2               = first(t2),
      t3               = first(t3),
      mdegree          = first(mdegree),
      mdegree_f        = first(mdegree_f),
      mdegree_coll     = first(mdegree_coll),
      mdegree_t33      = first(mdegree_t33),
      sh_soc           = first(sh_soc),
      sh_polsci        = first(sh_polsci),
      is_singleton     = first(is_singleton),
      .groups          = "drop"
    )
}

team_all <- make_team_df(df)
team_ns  <- droplevels(team_all %>% filter(!is_singleton))
stopifnot(nrow(team_all) == 71, nrow(team_ns) == 67)
stopifnot(abs(team_all$ame[team_all$teamid == 13] - 0.359563) < 1e-4)
stopifnot(abs(team_all$ame_median[team_all$teamid == 13] - 0.006) < 0.002)

df_sf <- df %>%
  filter(iv_type %in% c("stock", "flow")) %>%
  group_by(teamid) %>%
  mutate(nmodel_sf = n(), w_sf = 1 / nmodel_sf) %>%
  ungroup()
stopifnot(nrow(df_sf) == 1210, n_distinct(df_sf$teamid) == 71, abs(sum(df_sf$w_sf) - 71) < 1e-10)
team_sf <- make_team_df(df_sf)

df_stock <- df %>% filter(stock == 1) %>% group_by(teamid) %>% mutate(w_sub = 1 / n()) %>% ungroup()
df_flow  <- df %>% filter(flow == 1)  %>% group_by(teamid) %>% mutate(w_sub = 1 / n()) %>% ungroup()
stopifnot(nrow(df_stock) == 621, n_distinct(df_stock$teamid) == 69)
stopifnot(nrow(df_flow)  == 589, n_distinct(df_flow$teamid)  == 63)

# Fixed full-sample reference SDs per outcome family (eliminates subset denominator drift)
ref_sd_y <- list(
  ame           = sd(team_all$ame),
  ame_z         = sd(team_sf$ame_z),
  ame_iv_sd     = sd(team_all$ame_iv_sd),
  ame_win_iv    = sd(team_all$ame_win_iv),
  ame_median    = sd(team_all$ame_median),
  ame_rank_pct  = sd(team_all$ame_rank_pct),
  ame_stock     = sd(make_team_df(df_stock)$ame),
  ame_flow      = sd(make_team_df(df_flow)$ame)
)
ref_sd_proindex <- sd(team_all$proindex)

# ==============================================================================
# 2. ESTIMATION & INFERENCE HELPERS
# ==============================================================================
calc_std_fixed <- function(est, sd_y_ref, x_sd = NULL) {
  if (!is.finite(sd_y_ref) || sd_y_ref == 0 || is.na(est)) return(NA_real_)
  if (!is.null(x_sd)) return(est * x_sd / sd_y_ref)
  est / sd_y_ref
}

# Stata-exact model-level WLS with CR1 cluster SEs (df = G - 1)
fit_model_cr1 <- function(formula, data, w_vec, cluster_col = "teamid", contrast_vec) {
  d <- data
  d$.w_fit <- w_vec
  vars_needed <- all.vars(formula)
  keep <- complete.cases(d[, c(vars_needed, ".w_fit", cluster_col)]) & d$.w_fit > 0
  d <- d[keep, , drop = FALSE]
  m <- lm(formula, data = d, weights = .w_fit)
  V <- vcovCL(m, cluster = d[[cluster_col]], type = "HC1", cadjust = TRUE)
  G <- n_distinct(d[[cluster_col]])
  b <- coef(m)
  nms <- names(contrast_vec)
  if (!all(nms %in% names(b)) || any(is.na(b[nms]))) {
    return(list(est = NA_real_, se = NA_real_, t = NA_real_, df = G - 1, p = NA_real_,
                ci_low = NA_real_, ci_high = NA_real_, r2 = summary(m)$r.squared,
                n_obs = nrow(d), n_models_contrib = nrow(d), n_teams = G))
  }
  est <- sum(contrast_vec * b[nms])
  se  <- sqrt(as.numeric(t(contrast_vec) %*% V[nms, nms, drop = FALSE] %*% contrast_vec))
  df_t <- G - 1
  tval <- est / se
  pval <- 2 * pt(-abs(tval), df = df_t)
  crit <- qt(0.975, df = df_t)
  n_mod_c <- if ("id" %in% names(d)) n_distinct(d$id) else nrow(d)
  list(est = est, se = se, t = tval, df = df_t, p = pval,
       ci_low = est - crit * se, ci_high = est + crit * se,
       r2 = summary(m)$r.squared, n_obs = nrow(d), n_models_contrib = n_mod_c, n_teams = G)
}

# Team-level OLS with HC1 (df = N - K) OR Bell-McCaffrey CR2 (contrast-specific Satterthwaite df)
fit_team_ols <- function(formula, team_df, contrast_vec, se_type = c("HC1", "CR2")) {
  se_type <- match.arg(se_type)
  vars_needed <- all.vars(formula)
  d <- droplevels(team_df[complete.cases(team_df[, vars_needed]), , drop = FALSE])
  m <- lm(formula, data = d)
  b <- coef(m)
  nms <- names(contrast_vec)
  stopifnot(all(nms %in% names(b)), all(!is.na(b)))
  est <- sum(contrast_vec * b[nms])
  n_mod_c <- sum(d$nmodel_sub)
  if (se_type == "HC1") {
    V <- vcovHC(m, type = "HC1")
    se <- sqrt(as.numeric(t(contrast_vec) %*% V[nms, nms, drop = FALSE] %*% contrast_vec))
    df_t <- df.residual(m)
    tval <- est / se
    pval <- 2 * pt(-abs(tval), df = df_t)
    crit <- qt(0.975, df = df_t)
    ci_l <- est - crit * se
    ci_u <- est + crit * se
  } else {
    V <- vcovCR(m, cluster = d$teamid, type = "CR2")
    C_vec <- rep(0, length(b))
    names(C_vec) <- names(b)
    C_vec[nms] <- contrast_vec
    lc <- linear_contrast(m, vcov = V, contrasts = matrix(C_vec, nrow = 1),
                          test = "Satterthwaite", p_values = TRUE)
    est  <- as.numeric(lc$Est[1])
    se   <- as.numeric(lc$SE[1])
    tval <- est / se
    df_t <- as.numeric(lc$df[1])
    pval <- as.numeric(lc$p_val[1])
    ci_l <- as.numeric(lc$CI_L[1])
    ci_u <- as.numeric(lc$CI_U[1])
  }
  stopifnot(length(est) == 1, length(se) == 1, length(tval) == 1,
            length(df_t) == 1, length(pval) == 1)
  list(est = est, se = se, t = tval, df = df_t, p = pval,
       ci_low = ci_l, ci_high = ci_u, r2 = summary(m)$r.squared,
       n_obs = nrow(d), n_models_contrib = n_mod_c, n_teams = nrow(d))
}

# Null-imposed studentized wild bootstrap (Webb 6-point weights) on full-rank team-level design
wild_boot_team <- function(formula, team_df, contrast_vec, B = 9999, seed = 20260101) {
  vars_needed <- all.vars(formula)
  d <- droplevels(team_df[complete.cases(team_df[, vars_needed]), , drop = FALSE])
  m <- lm(formula, data = d)
  X <- model.matrix(m)
  y <- model.response(model.frame(m))
  n <- nrow(X); k <- ncol(X)
  b <- coef(m)
  stopifnot(all(!is.na(b)))
  c_full <- rep(0, k); names(c_full) <- names(b)
  c_full[names(contrast_vec)] <- contrast_vec
  A <- solve(crossprod(X))
  v <- as.numeric(A %*% c_full)
  q <- as.numeric(X %*% v)
  M <- diag(n) - X %*% A %*% t(X)

  e_obs   <- as.numeric(y - X %*% b)
  est_obs <- sum(c_full * b)
  se_obs  <- sqrt((n / (n - k)) * sum((q^2) * (e_obs^2)))
  t_obs   <- est_obs / se_obs

  V_chk <- vcovHC(m, type = "HC1")
  se_chk <- sqrt(as.numeric(t(c_full) %*% V_chk %*% c_full))
  stopifnot(abs(se_obs - se_chk) < 1e-12)

  denom_c <- as.numeric(t(c_full) %*% A %*% c_full)
  b_tilde <- b - v * (est_obs / denom_c)
  e_tilde <- as.numeric(y - X %*% b_tilde)

  webb6 <- c(-sqrt(1.5), -1, -sqrt(0.5), sqrt(0.5), 1, sqrt(1.5))
  set.seed(seed)
  t_star <- numeric(B)
  chunk <- 1000
  idx <- 1
  while (idx <= B) {
    m_cur <- min(chunk, B - idx + 1)
    W <- matrix(sample(webb6, n * m_cur, replace = TRUE), nrow = n, ncol = m_cur)
    E_raw <- W * e_tilde
    num   <- as.numeric(crossprod(q, E_raw))
    E_hat <- M %*% E_raw
    se_s  <- sqrt((n / (n - k)) * colSums((q^2) * (E_hat^2)))
    t_s   <- ifelse(se_s > 1e-12, num / se_s, NA_real_)
    t_star[idx:(idx + m_cur - 1)] <- t_s
    idx <- idx + m_cur
  }
  n_failed <- sum(!is.finite(t_star))
  valid_t  <- t_star[is.finite(t_star)]
  p_boot   <- mean(abs(valid_t) >= abs(t_obs))
  list(est = est_obs, se = se_obs, t = t_obs, p_boot = p_boot,
       n_failed = n_failed, n_valid = length(valid_t),
       n_obs = n, n_models_contrib = sum(d$nmodel_sub), n_teams = n)
}

# Build tidy result row with explicit estimation unit and contributing models
make_row <- function(section, check_id, check_label, table1_col, outcome,
                     ideology_term, est_unit, sample_desc, res, std_eff, se_type, notes = "") {
  out <- tibble(
    section          = section,
    check_id         = check_id,
    check_label      = check_label,
    table1_col       = table1_col,
    outcome          = outcome,
    ideology_term    = ideology_term,
    est_unit         = est_unit,
    sample_desc      = sample_desc,
    n_obs_used       = res$n_obs,
    n_models_contrib = res$n_models_contrib,
    n_teams          = res$n_teams,
    estimate         = res$est,
    se               = res$se,
    t_stat           = res$t,
    df               = res$df,
    p_value          = res$p,
    ci_low           = res$ci_low,
    ci_high          = res$ci_high,
    r2               = ifelse(is.null(res$r2), NA_real_, res$r2),
    std_effect       = std_eff,
    se_type          = se_type,
    sig_05           = !is.na(res$p) & res$p < 0.05,
    sig_10           = !is.na(res$p) & res$p < 0.10,
    notes            = notes
  )
  stopifnot(nrow(out) == 1)
  out
}

# ==============================================================================
# 3. PART 1: EXACT TABLE 1 REPRODUCTION (STATA ARCHIVE & PUBLISHED TABLE 1)
# ==============================================================================
t1_specs <- list(
  list(col=1, dv="ame",    rhs="proindex",        terms=list("proindex"=c(proindex=1))),
  list(col=2, dv="ame",    rhs="p12 + p56",       terms=list("p12"=c(p12=1), "p56"=c(p56=1), "p56-p12"=c(p56=1, p12=-1))),
  list(col=3, dv="ame",    rhs="group1 + group3", terms=list("group1"=c(group1=1), "group3"=c(group3=1), "group3-group1"=c(group3=1, group1=-1))),
  list(col=4, dv="neg10s", rhs="proindex",        terms=list("proindex"=c(proindex=1))),
  list(col=5, dv="neg10s", rhs="p12 + p56",       terms=list("p12"=c(p12=1), "p56"=c(p56=1), "p56-p12"=c(p56=1, p12=-1))),
  list(col=6, dv="neg10s", rhs="group1 + group3", terms=list("group1"=c(group1=1), "group3"=c(group3=1), "group3-group1"=c(group3=1, group1=-1))),
  list(col=7, dv="pos10s", rhs="proindex",        terms=list("proindex"=c(proindex=1))),
  list(col=8, dv="pos10s", rhs="p12 + p56",       terms=list("p12"=c(p12=1), "p56"=c(p56=1), "p56-p12"=c(p56=1, p12=-1))),
  list(col=9, dv="pos10s", rhs="group1 + group3", terms=list("group1"=c(group1=1), "group3"=c(group3=1), "group3-group1"=c(group3=1, group1=-1)))
)

pub_anchors <- tribble(
  ~table1_col, ~term,           ~pub_coef, ~pub_se, ~pub_stars, ~pub_r2, ~stata_coef, ~stata_se, ~stata_r2,
  1,           "proindex",       0.011,     0.006,   "*",        0.062,   0.0108737,   0.0056998, 0.0617,
  2,           "p12",           -0.050,     0.025,   "**",       0.065,  -0.0503799,   0.0252584, 0.0648,
  2,           "p56",            0.023,     0.019,   "",         0.065,   0.0234775,   0.0193443, 0.0648,
  2,           "p56-p12",        0.074,     0.024,   "**",       0.065,   0.0738574,   0.0242554, 0.0648,
  3,           "group1",        -0.057,     0.031,   "*",        0.071,  -0.0572476,   0.0306365, 0.0710,
  3,           "group3",         0.027,     0.015,   "*",        0.071,   0.0272754,   0.0147459, 0.0710,
  3,           "group3-group1",  0.085,     0.031,   "**",       0.071,   0.0845230,   0.0310270, 0.0710,
  4,           "proindex",      -0.051,     0.021,   "**",       0.096,  -0.0514097,   0.0206502, 0.0957,
  5,           "p12",            0.081,     0.103,   "",         0.115,   0.0809324,   0.1028085, 0.1151,
  5,           "p56",           -0.161,     0.064,   "**",       0.115,  -0.1606565,   0.0642693, 0.1151,
  5,           "p56-p12",       -0.242,     0.107,   "*",        0.115,  -0.2415889,   0.1074294, 0.1151,
  6,           "group1",         0.150,     0.123,   "",         0.133,   0.1499767,   0.1231782, 0.1331,
  6,           "group3",        -0.124,     0.044,   "**",       0.133,  -0.1238967,   0.0439937, 0.1331,
  6,           "group3-group1", -0.274,     0.125,   "*",        0.133,  -0.2738734,   0.1252005, 0.1331,
  7,           "proindex",       0.019,     0.012,   "*",        0.087,   0.0192455,   0.0115145, 0.0869,
  8,           "p12",           -0.130,     0.057,   "*",        0.090,  -0.1303656,   0.0568758, 0.0909,
  8,           "p56",           -0.016,     0.041,   "",         0.090,  -0.0161202,   0.0412526, 0.0909,
  8,           "p56-p12",        0.114,     0.045,   "*",        0.090,   0.1142454,   0.0458145, 0.0909,
  9,           "group1",        -0.070,     0.037,   "*",        0.089,  -0.0695299,   0.0377740, 0.0893,
  9,           "group3",         0.017,     0.034,   "",         0.089,   0.0173149,   0.0339734, 0.0893,
  9,           "group3-group1",  0.087,     0.035,   "*",        0.089,   0.0868448,   0.0346823, 0.0893
)

t1_rows <- list()
for (s in t1_specs) {
  f <- as.formula(paste0(s$dv, " ~ ", s$rhs, " + stats_brw + topic_brw + t2 + t3 + mdegree_f"))
  for (tnm in names(s$terms)) {
    res <- fit_model_cr1(f, df, df$w_inv, "teamid", s$terms[[tnm]])
    t1_rows[[length(t1_rows) + 1]] <- tibble(
      table1_col = s$col,
      outcome    = s$dv,
      term       = tnm,
      n_models   = res$n_obs,
      n_teams    = res$n_teams,
      r_coef     = res$est,
      r_se       = res$se,
      r_t        = res$t,
      r_df       = res$df,
      r_p        = res$p,
      r_ci_low   = res$ci_low,
      r_ci_high  = res$ci_high,
      r_r2       = res$r2
    )
  }
}

table1_repro <- bind_rows(t1_rows) %>%
  left_join(pub_anchors, by = c("table1_col", "term")) %>%
  mutate(
    diff_vs_stata_coef = abs(r_coef - stata_coef),
    diff_vs_stata_se   = abs(r_se - stata_se),
    diff_vs_stata_r2   = abs(r_r2 - stata_r2),
    repro_stars        = case_when(r_p < 0.05 ~ "**", r_p < 0.10 ~ "*", TRUE ~ ""),
    star_match_pub     = (repro_stars == pub_stars),
    se_round_match_pub = (abs(round(r_se, 3) - pub_se) < 1e-6),
    r2_round_match_pub = (abs(round(r_r2, 3) - pub_r2) < 1e-6)
  )

stopifnot(max(table1_repro$diff_vs_stata_coef) < 1e-6)
stopifnot(max(table1_repro$diff_vs_stata_se)   < 1e-6)
stopifnot(max(table1_repro$diff_vs_stata_r2)   < 1e-4)

write_csv(table1_repro, "table1_reproduction.csv")
cat("✓ Table 1 archive reproduction verified (max coef diff =",
    format(max(table1_repro$diff_vs_stata_coef), scientific = TRUE),
    ", max SE diff =", format(max(table1_repro$diff_vs_stata_se), scientific = TRUE), ")\n")

# ==============================================================================
# 4. PART 2: PRE-SPECIFIED CORE ROBUSTNESS SUITE (S1 - S12)
# ==============================================================================
rob_list <- list()
add_rob <- function(row) {
  rob_list[[length(rob_list) + 1]] <<- row
}

run_trio_model <- function(section, check_id, check_label, dv, col_offset,
                           ctrl_rhs, data, w_vec, sample_desc,
                           sd_y_ref = NULL, se_label = "CR1_model_dfG1", notes = "") {
  ideol_list <- list(
    list(col = col_offset + 1, rhs = "proindex",        term = "proindex",      cv = c(proindex = 1),       x_sd = ref_sd_proindex),
    list(col = col_offset + 2, rhs = "p12 + p56",       term = "p56-p12",       cv = c(p56 = 1, p12 = -1),  x_sd = NULL),
    list(col = col_offset + 3, rhs = "group1 + group3", term = "group3-group1", cv = c(group3 = 1, group1 = -1), x_sd = NULL)
  )
  for (id in ideol_list) {
    rhs_full <- if (nzchar(ctrl_rhs)) paste(id$rhs, "+", ctrl_rhs) else id$rhs
    f <- as.formula(paste(dv, "~", rhs_full))
    res <- fit_model_cr1(f, data, w_vec, "teamid", id$cv)
    seff <- if (!is.null(sd_y_ref)) calc_std_fixed(res$est, sd_y_ref, id$x_sd) else NA_real_
    add_rob(make_row(section, check_id, check_label, id$col, dv, id$term, "model",
                     sample_desc, res, seff, se_label, notes))
  }
}

run_trio_team <- function(section, check_id, check_label, dv, col_offset,
                          ctrl_rhs, team_df, sample_desc,
                          sd_y_ref = NULL, se_type = "CR2", notes = "") {
  ideol_list <- list(
    list(col = col_offset + 1, rhs = "proindex",        term = "proindex",      cv = c(proindex = 1),       x_sd = ref_sd_proindex),
    list(col = col_offset + 2, rhs = "p12 + p56",       term = "p56-p12",       cv = c(p56 = 1, p12 = -1),  x_sd = NULL),
    list(col = col_offset + 3, rhs = "group1 + group3", term = "group3-group1", cv = c(group3 = 1, group1 = -1), x_sd = NULL)
  )
  for (id in ideol_list) {
    rhs_full <- if (nzchar(ctrl_rhs)) paste(id$rhs, "+", ctrl_rhs) else id$rhs
    f <- as.formula(paste(dv, "~", rhs_full))
    res <- fit_team_ols(f, team_df, id$cv, se_type = se_type)
    seff <- if (!is.null(sd_y_ref)) calc_std_fixed(res$est, sd_y_ref, id$x_sd) else NA_real_
    se_lbl <- if (se_type == "HC1") "HC1_team_dfNK" else "CR2_team_Satt"
    add_rob(make_row(section, check_id, check_label, id$col, dv, id$term, "team",
                     sample_desc, res, seff, se_lbl, notes))
  }
}

# --- BASELINE REFERENCE ROWS (Cols 1-9) ---
for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  run_trio_model("Baseline", "B0", "Baseline Table 1 (Stata-exact CR1, i.mdegree)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
                 df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr,
                 se_label = "CR1_model_dfG1", notes = "Exact Table 1 archive specification")
}

# --- S1: 4-STEP COMMON-SUPPORT DISCIPLINE DECOMPOSITION (Cols 1-9) ---
df_ns    <- df %>% filter(!is_singleton)
df_n3347 <- df %>% filter(!(teamid %in% c(33, 47)))

for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  run_trio_model("S1_Discipline_Decomp", "S1a", "S1a: Unadjusted bivariate (G=71)",
                 dv_info$dv, dv_info$off, "", df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr)
  run_trio_model("S1_Discipline_Decomp", "S1b", "S1b: Non-discipline controls only (G=71)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3",
                 df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr)
  run_trio_model("S1_Discipline_Decomp", "S1c_4sing", "S1c: Non-discipline controls, drop 4 singletons (G=67)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3",
                 df_ns, df_ns$w_inv, "67 non-singleton teams (1,173 models)", sd_y_ref = dv_info$sdr,
                 notes = "Drops mdegree singletons: Teams 33, 46, 47, 59")
  run_trio_model("S1_Discipline_Decomp", "S1c_3347", "S1c-diag: Non-discipline controls, drop Teams 33 & 47 (G=69)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3",
                 df_n3347, df_n3347$w_inv, "69 teams excl. Teams 33 & 47 (1,221 models)", sd_y_ref = dv_info$sdr)
  run_trio_model("S1_Discipline_Decomp", "S1d", "S1d: Full i.mdegree on common support (G=67)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
                 df_ns, df_ns$w_inv, "67 non-singleton teams (1,173 models)", sd_y_ref = dv_info$sdr,
                 notes = "Point estimates identical to B0 (G=71)")
}

# Assert exact point-estimate identity between B0 (G=71) and S1d (G=67) & compute jump shares
tmp_all <- bind_rows(rob_list)
tmp_b0   <- tmp_all %>% filter(check_id == "B0")        %>% arrange(table1_col)
tmp_s1b  <- tmp_all %>% filter(check_id == "S1b")       %>% arrange(table1_col)
tmp_s1c  <- tmp_all %>% filter(check_id == "S1c_4sing") %>% arrange(table1_col)
tmp_s133 <- tmp_all %>% filter(check_id == "S1c_3347")  %>% arrange(table1_col)
tmp_s1d  <- tmp_all %>% filter(check_id == "S1d")       %>% arrange(table1_col)
stopifnot(max(abs(tmp_b0$estimate - tmp_s1d$estimate)) < 1e-12)
jump_share_4sing <- 100 * (tmp_s1c$estimate - tmp_s1b$estimate) / (tmp_s1d$estimate - tmp_s1b$estimate)
jump_share_3347  <- 100 * (tmp_s133$estimate - tmp_s1b$estimate) / (tmp_s1d$estimate - tmp_s1b$estimate)
cat("✓ Verified B0 == S1d point estimates (max diff =",
    format(max(abs(tmp_b0$estimate - tmp_s1d$estimate)), scientific = TRUE), ")\n")
cat("  S1 4-singleton share of (S1d - S1b) jump, Cols 1-9 (%):", paste(round(jump_share_4sing, 1), collapse = ", "), "\n")
cat("  S1 Teams 33&47 share of (S1d - S1b) jump, Cols 1-3 (%):", paste(round(jump_share_3347[1:3], 1), collapse = ", "), "\n")

# --- S2: NON-SINGLETON DISCIPLINE ADJUSTMENTS & TEAM-33 SENSITIVITY (Cols 1-9) ---
team_no33   <- team_all %>% filter(teamid != 33)
team_comp68 <- team_all %>% filter(!(teamid %in% c(33, 86, 95)))
team_no3342 <- team_all %>% filter(!(teamid %in% c(33, 42)))

for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  run_trio_model("S2_NonSingleton_Disc", "S2a", "S2a: Discipline shares (Soc & PoliSci shares, G=71)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
                 df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr,
                 notes = "Primary non-singleton discipline control; zero singletons")
  run_trio_model("S2_NonSingleton_Disc", "S2b", "S2b: Rule-based 4-cell collapsed discipline FEs (G=71)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_coll",
                 df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr,
                 notes = "all_code3 (29), all_code4 (14), mixed_3_or_4 (19), other_or_missing (9; Team 33 sole Group 3)")
  run_trio_model("S2_NonSingleton_Disc", "S2c", "S2c: Recode Team 33 mdegree 0 -> 5 (G=71)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_t33",
                 df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = dv_info$sdr,
                 notes = "Assigns Team 33 to observed member code 5 instead of missing singleton 0")
}

# Explicit Team-33 & complete-responder CR2 diagnostics under S2a (added per Opus Step 3 fairness audit)
run_trio_team("S2_NonSingleton_Disc", "S2a_drop33_CR2", "S2a: Disc. shares excl. Team 33 only (G=70, CR2)",
              "ame", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_no33, "70 teams excl. Team 33 (1,233 models)", sd_y_ref = ref_sd_y$ame, se_type = "CR2",
              notes = "Tests fragility to Team 33 (1/3 members observed, mean AME -0.268)")
run_trio_team("S2_NonSingleton_Disc", "S2a_comp68_CR2", "S2a: Disc. shares, complete-responder teams only (G=68, CR2)",
              "ame", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_comp68, sprintf("68 complete-response teams excl. 33, 86, 95 (%s models)", format(sum(team_comp68$nmodel_sub), big.mark = ",")),
              sd_y_ref = ref_sd_y$ame, se_type = "CR2",
              notes = "Like-for-like team-level CR2 check on complete-responder teams")
run_trio_team("S2_NonSingleton_Disc", "S2a_drop3342_CR2", "S2a: Disc. shares excl. Teams 33 & 42 (G=69, CR2)",
              "ame", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_no3342, "69 teams excl. Teams 33 & 42 (1,231 models)", sd_y_ref = ref_sd_y$ame, se_type = "CR2",
              notes = "Jointly drops both counter-directional partial-info/2-model extremes")

# --- S3: TEAM-LEVEL & SMALL-SAMPLE INFERENCE (Cols 1-9) ---
for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  run_trio_team("S3_Inference", "S3a_HC1_base", "S3a: Baseline team-level OLS with HC1 SEs (N=71, df=N-K)",
                dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
                team_all, "All 71 teams (team-level means)", sd_y_ref = dv_info$sdr, se_type = "HC1",
                notes = "Corrects +14.1% (K=18) / +15.2% (K=19) finite-sample SE penalty")
  run_trio_team("S3_Inference", "S3b_CR2_base67", "S3b: Baseline full-rank team-level CR2 (Satterthwaite df, G=67)",
                dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
                team_ns, "67 non-singleton teams (identical coefs to B0)", sd_y_ref = dv_info$sdr, se_type = "CR2",
                notes = "Bell-McCaffrey CR2 with contrast-specific Satterthwaite df")
  run_trio_team("S3_Inference", "S3b_CR2_S2a", "S3b: Discipline shares (S2a) team-level CR2 (Satterthwaite df, G=71)",
                dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
                team_all, "All 71 teams (team-level means)", sd_y_ref = dv_info$sdr, se_type = "CR2",
                notes = "Discipline shares + Bell-McCaffrey CR2 Satterthwaite df")
}

tmp_s3a <- bind_rows(rob_list) %>% filter(check_id == "S3a_HC1_base") %>% arrange(table1_col)
se_ratios <- tmp_s3a$se / tmp_b0$se
stopifnot(all(abs(se_ratios[c(1,4,7)] - sqrt((70/53)/(1252/1235))) < 1e-6))
stopifnot(all(abs(se_ratios[c(2,3,5,6,8,9)] - sqrt((70/52)/(1252/1234))) < 1e-6))
cat("✓ Verified exact team-level HC1 SE inflation ratios: K=18 ->",
    round(se_ratios[1], 4), ", K=19 ->", round(se_ratios[3], 4), "\n")

# S3c: Null-imposed studentized wild bootstrap (Webb 6-point, B = 9999)
for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  ideol_list <- list(
    list(col = dv_info$off + 1, rhs = "proindex",        term = "proindex",      cv = c(proindex = 1),       x_sd = ref_sd_proindex),
    list(col = dv_info$off + 2, rhs = "p12 + p56",       term = "p56-p12",       cv = c(p56 = 1, p12 = -1),  x_sd = NULL),
    list(col = dv_info$off + 3, rhs = "group1 + group3", term = "group3-group1", cv = c(group3 = 1, group1 = -1), x_sd = NULL)
  )
  for (id in ideol_list) {
    f_b67 <- as.formula(paste(dv_info$dv, "~", id$rhs, "+ stats_brw + topic_brw + t2 + t3 + mdegree_f"))
    wb_b  <- wild_boot_team(f_b67, team_ns, id$cv, B = 9999, seed = 20260100 + id$col)
    seff_b <- if (!is.null(dv_info$sdr)) calc_std_fixed(wb_b$est, dv_info$sdr, id$x_sd) else NA_real_
    add_rob(make_row("S3_Inference", "S3c_WBoot_base67", "S3c: Baseline G=67 null-imposed Webb wild bootstrap (B=9,999)",
                     id$col, dv_info$dv, id$term, "team", "67 non-singleton teams",
                     list(est=wb_b$est, se=wb_b$se, t=wb_b$t, df=NA_real_, p=wb_b$p_boot,
                          ci_low=NA_real_, ci_high=NA_real_, r2=NA_real_,
                          n_obs=wb_b$n_obs, n_models_contrib=wb_b$n_models_contrib, n_teams=wb_b$n_teams),
                     seff_b, "WildBoot_Webb6_HC1",
                     sprintf("P-value only (no inverted boot CI); failed draws: %d/9999", wb_b$n_failed)))

    f_s2a <- as.formula(paste(dv_info$dv, "~", id$rhs, "+ stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci"))
    wb_s  <- wild_boot_team(f_s2a, team_all, id$cv, B = 9999, seed = 20260200 + id$col)
    seff_s <- if (!is.null(dv_info$sdr)) calc_std_fixed(wb_s$est, dv_info$sdr, id$x_sd) else NA_real_
    add_rob(make_row("S3_Inference", "S3c_WBoot_S2a", "S3c: Discipline shares (S2a) G=71 Webb wild bootstrap (B=9,999)",
                     id$col, dv_info$dv, id$term, "team", "All 71 teams",
                     list(est=wb_s$est, se=wb_s$se, t=wb_s$t, df=NA_real_, p=wb_s$p_boot,
                          ci_low=NA_real_, ci_high=NA_real_, r2=NA_real_,
                          n_obs=wb_s$n_obs, n_models_contrib=wb_s$n_models_contrib, n_teams=wb_s$n_teams),
                     seff_s, "WildBoot_Webb6_HC1",
                     sprintf("P-value only (no inverted boot CI); failed draws: %d/9999", wb_s$n_failed)))
  }
}

# --- S4: OUTCOME SCALE HARMONIZATION (Cols 1-3) ---
run_trio_model("S4_Scale", "S4a_raw_sf", "S4a-bench: Raw AME on stock+flow rows (n=1,210, i.mdegree)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_sf, df_sf$w_sf, "71 teams, stock+flow only (1,210 models)",
               sd_y_ref = sd(team_sf$ame), notes = "Identical rows to S4a_amez; Team 42 retains 1 flow model")
run_trio_model("S4_Scale", "S4a_amez_base", "S4a: Archived BRW AME_Z on stock+flow (n=1,210, i.mdegree)",
               "ame_z", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_sf, df_sf$w_sf, "71 teams, stock+flow only (1,210 models)",
               sd_y_ref = ref_sd_y$ame_z, notes = "Flow rescaled by 0.175169 to match Stock SD=0.0445")
run_trio_model("S4_Scale", "S4a_amez_S2a", "S4a: Archived BRW AME_Z on stock+flow (n=1,210, S2a shares)",
               "ame_z", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_sf, df_sf$w_sf, "71 teams, stock+flow only (1,210 models)", sd_y_ref = ref_sd_y$ame_z)
run_trio_model("S4_Scale", "S4b_ivsd_base", "S4b: Within-IV SD-scaled AME, uncentered (all 1,253, i.mdegree)",
               "ame_iv_sd", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = ref_sd_y$ame_iv_sd,
               notes = "ame / SD(ame within IV type), preserving zero and sign")
run_trio_model("S4_Scale", "S4b_ivsd_S2a", "S4b: Within-IV SD-scaled AME, uncentered (all 1,253, S2a shares)",
               "ame_iv_sd", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = ref_sd_y$ame_iv_sd)

# --- S5: STRATIFIED BY IV TYPE: STOCK vs FLOW (Cols 1-3) ---
run_trio_model("S5_IV_Strata", "S5a_stock_base", "S5a: Stock models only (n=621, G=69, i.mdegree)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
               df_stock, df_stock$w_sub, "69 teams with stock models (621 models)",
               sd_y_ref = ref_sd_y$ame_stock, notes = "Team 42 has zero stock models")
run_trio_model("S5_IV_Strata", "S5a_stock_S2a", "S5a: Stock models only (n=621, G=69, S2a shares)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_stock, df_stock$w_sub, "69 teams with stock models (621 models)", sd_y_ref = ref_sd_y$ame_stock)
run_trio_model("S5_IV_Strata", "S5b_flow_base", "S5b: Flow models only (n=589, G=63, i.mdegree)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
               df_flow, df_flow$w_sub, "63 teams with flow models (589 models)", sd_y_ref = ref_sd_y$ame_flow)
run_trio_model("S5_IV_Strata", "S5b_flow_S2a", "S5b: Flow models only (n=589, G=63, S2a shares)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_flow, df_flow$w_sub, "63 teams with flow models (589 models)", sd_y_ref = ref_sd_y$ame_flow)

# --- S6: OUTLIER-RESISTANT & RANK-BASED MONOTONICITY CHECKS (Cols 1-3) ---
# S6a: Team median AME (HC1 on 71-team baseline + CR2 on full-rank G=67 & S2a G=71)
run_trio_team("S6_Outliers_Ranks", "S6a_med_base71_HC1", "S6a: Team median AME (Baseline G=71, team HC1)",
              "ame_median", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
              team_all, "All 71 teams (team medians)", sd_y_ref = ref_sd_y$ame_median, se_type = "HC1",
              notes = "Team 13 median=+0.006 vs mean=+0.360; standardized by 71-team median SD=0.0445")
run_trio_team("S6_Outliers_Ranks", "S6a_med_base67", "S6a: Team median AME (Baseline G=67, team CR2)",
              "ame_median", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
              team_ns, "67 non-singleton teams (identical coefs to G=71)", sd_y_ref = ref_sd_y$ame_median, se_type = "CR2",
              notes = "Standardized by 71-team median SD=0.0445 (smaller spread than mean SD=0.0806)")
run_trio_team("S6_Outliers_Ranks", "S6a_med_S2a", "S6a: Team median AME (S2a shares G=71, team CR2)",
              "ame_median", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_all, "All 71 teams (team medians)", sd_y_ref = ref_sd_y$ame_median, se_type = "CR2")

# S6b: Within-IV 5%/95% Winsorized AME
run_trio_model("S6_Outliers_Ranks", "S6b_win_base", "S6b: Within-IV 5%/95% Winsorized AME (i.mdegree)",
               "ame_win_iv", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = ref_sd_y$ame_win_iv,
               notes = "Standardized by 71-team winsorized SD=0.0498 (smaller spread than raw SD=0.0806)")
run_trio_model("S6_Outliers_Ranks", "S6b_win_S2a", "S6b: Within-IV 5%/95% Winsorized AME (S2a shares)",
               "ame_win_iv", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = ref_sd_y$ame_win_iv)

# S6c: Within-IV midrank-percentile checks
sp_rank <- suppressWarnings(cor.test(team_all$proindex, team_all$ame_rank_pct, method = "spearman"))
add_rob(make_row("S6_Outliers_Ranks", "S6c_spearman", "S6c: Unadjusted Spearman rho (proindex vs team mean within-IV pct)",
                 1, "ame_rank_pct", "proindex", "team", "All 71 teams",
                 list(est = as.numeric(sp_rank$estimate), se = NA_real_, t = NA_real_, df = 69,
                      p = sp_rank$p.value, ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = 71, n_models_contrib = 1253, n_teams = 71),
                 NA_real_, "Spearman_rank", "Monotonicity metric (rho); not on SD scale"))

prob_sup <- function(x_hi, x_lo) {
  wt <- suppressWarnings(wilcox.test(x_hi, x_lo, exact = FALSE))
  auc <- as.numeric(wt$statistic) / (length(x_hi) * length(x_lo))
  list(auc = auc, p = wt$p.value)
}
ps_31 <- prob_sup(team_all$ame_rank_pct[team_all$group3 == 1], team_all$ame_rank_pct[team_all$group1 == 1])
add_rob(make_row("S6_Outliers_Ranks", "S6c_auc_g3g1", "S6c: Prob. of superiority P(Group3 > Group1) on within-IV pct",
                 3, "ame_rank_pct", "group3-group1", "team", "40 teams (31 Pro vs 9 Anti)",
                 list(est = ps_31$auc, se = NA_real_, t = NA_real_, df = NA_real_,
                      p = ps_31$p, ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = 40, n_models_contrib = sum(team_all$nmodel_sub[team_all$group3 == 1 | team_all$group1 == 1]),
                      n_teams = 40),
                 NA_real_, "MannWhitney_AUC", "Null = 0.50; probability-of-superiority metric (not SD scale)"))
ps_3r <- prob_sup(team_all$ame_rank_pct[team_all$group3 == 1], team_all$ame_rank_pct[team_all$group3 == 0])
add_rob(make_row("S6_Outliers_Ranks", "S6c_auc_g3rest", "S6c: Prob. of superiority P(Group3 > Rest) on within-IV pct",
                 3, "ame_rank_pct", "group3_vs_rest", "team", "All 71 teams (31 Pro vs 40 Rest)",
                 list(est = ps_3r$auc, se = NA_real_, t = NA_real_, df = NA_real_,
                      p = ps_3r$p, ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = 71, n_models_contrib = 1253, n_teams = 71),
                 NA_real_, "MannWhitney_AUC", "Null = 0.50; probability-of-superiority metric (not SD scale)"))

run_trio_team("S6_Outliers_Ranks", "S6c_rankOLS_base67", "S6c: Team mean within-IV percentile OLS (Baseline G=67, CR2)",
              "ame_rank_pct", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
              team_ns, "67 non-singleton teams", sd_y_ref = ref_sd_y$ame_rank_pct, se_type = "CR2")
run_trio_team("S6_Outliers_Ranks", "S6c_rankOLS_S2a", "S6c: Team mean within-IV percentile OLS (S2a shares G=71, CR2)",
              "ame_rank_pct", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_all, "All 71 teams", sd_y_ref = ref_sd_y$ame_rank_pct, se_type = "CR2")

# --- S7: LEAVE-ONE-TEAM-OUT (LOTO) INCLUDING TAILS & ANTI-TEAM INFLUENCE ---
all_team_ids <- sort(unique(df$teamid))
loto_rows <- list()
for (tid in all_team_ids) {
  d_sub <- df %>% filter(teamid != tid)
  g_lbl <- team_all$index[team_all$teamid == tid]
  is_s  <- team_all$is_singleton[team_all$teamid == tid]
  for (spec_info in list(
    list(spec = "Baseline_i.mdegree", ctrl = "stats_brw + topic_brw + t2 + t3 + factor(mdegree)"),
    list(spec = "S2a_disc_shares",    ctrl = "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci")
  )) {
    for (dv_info in list(
      list(dv="ame", off=0), list(dv="neg10s", off=3), list(dv="pos10s", off=6)
    )) {
      for (id in list(
        list(col = dv_info$off + 1, rhs = "proindex",        term = "proindex",      cv = c(proindex = 1)),
        list(col = dv_info$off + 2, rhs = "p12 + p56",       term = "p56-p12",       cv = c(p56 = 1, p12 = -1)),
        list(col = dv_info$off + 3, rhs = "group1 + group3", term = "group3-group1", cv = c(group3 = 1, group1 = -1))
      )) {
        f <- as.formula(paste(dv_info$dv, "~", id$rhs, "+", spec_info$ctrl))
        res <- fit_model_cr1(f, d_sub, d_sub$w_inv, "teamid", id$cv)
        loto_rows[[length(loto_rows) + 1]] <- tibble(
          spec = spec_info$spec, dropped_team = tid, dropped_group = g_lbl,
          dropped_singleton = is_s, table1_col = id$col, outcome = dv_info$dv, term = id$term,
          n_teams = res$n_teams, estimate = res$est, se = res$se,
          t_stat = res$t, p_value = res$p
        )
      }
    }
  }
}
loto_df <- bind_rows(loto_rows)
write_csv(loto_df, "loto_results.csv")

# Named exclusions (Team 13, Team 42, Teams 13 & 42) across Cols 1-9 for BOTH Baseline & S2a
for (excl in list(
  list(id = "S7_drop13",   lbl = "S7: Drop Team 13 only (mean AME +0.360, Pro-imm)",  ids = c(13)),
  list(id = "S7_drop42",   lbl = "S7: Drop Team 42 only (n=2, mean AME -0.258, Anti)", ids = c(42)),
  list(id = "S7_drop1342", lbl = "S7: Drop Teams 13 & 42 jointly",                     ids = c(13, 42))
)) {
  d_ex <- df %>% filter(!(teamid %in% excl$ids))
  for (dv_info in list(
    list(dv="ame", off=0, sdr=ref_sd_y$ame),
    list(dv="neg10s", off=3, sdr=NULL),
    list(dv="pos10s", off=6, sdr=NULL)
  )) {
    run_trio_model("S7_Influence", paste0(excl$id, "_base"), paste(excl$lbl, "[i.mdegree]"),
                   dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
                   d_ex, d_ex$w_inv, sprintf("%d teams (%d models)", n_distinct(d_ex$teamid), nrow(d_ex)),
                   sd_y_ref = dv_info$sdr)
    run_trio_model("S7_Influence", paste0(excl$id, "_S2a"), paste(excl$lbl, "[S2a shares]"),
                   dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
                   d_ex, d_ex$w_inv, sprintf("%d teams (%d models)", n_distinct(d_ex$teamid), nrow(d_ex)),
                   sd_y_ref = dv_info$sdr)
  }
}

# --- S8: ALTERNATIVE GROUP DEFINITIONS & AUTHORS' PRO-DEFENSE CHECK (Cols 3, 6, 9) ---
for (dv_info in list(
  list(dv="ame", col=3, sdr=ref_sd_y$ame),
  list(dv="neg10s", col=6, sdr=NULL),
  list(dv="pos10s", col=9, sdr=NULL)
)) {
  # S8a: Group 3 vs Rest (31 vs 40 teams — Table S8 / Discussion pro-defense)
  for (cinfo in list(
    list(tag="base", lbl="i.mdegree CR1", ctrl="stats_brw + topic_brw + t2 + t3 + mdegree_f", mode="cr1"),
    list(tag="S2a_CR2", lbl="S2a shares team CR2", ctrl="stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci", mode="cr2")
  )) {
    f <- as.formula(paste(dv_info$dv, "~ group3 +", cinfo$ctrl))
    if (cinfo$mode == "cr1") {
      res <- fit_model_cr1(f, df, df$w_inv, "teamid", c(group3 = 1))
      seff <- if (!is.null(dv_info$sdr)) calc_std_fixed(res$est, dv_info$sdr) else NA_real_
      add_rob(make_row("S8_Group_Defs", paste0("S8a_g3rest_", cinfo$tag),
                       paste("S8a: Pro-defense Group 3 vs Rest [", cinfo$lbl, "]"),
                       dv_info$col, dv_info$dv, "group3_vs_rest", "model", "All 71 teams (31 vs 40)",
                       res, seff, "CR1_model_dfG1", "Authors Table S8 defense against sparse Group 1"))
    } else {
      res <- fit_team_ols(f, team_all, c(group3 = 1), se_type = "CR2")
      seff <- if (!is.null(dv_info$sdr)) calc_std_fixed(res$est, dv_info$sdr) else NA_real_
      add_rob(make_row("S8_Group_Defs", paste0("S8a_g3rest_", cinfo$tag),
                       paste("S8a: Pro-defense Group 3 vs Rest [", cinfo$lbl, "]"),
                       dv_info$col, dv_info$dv, "group3_vs_rest", "team", "All 71 teams (31 vs 40)",
                       res, seff, "CR2_team_Satt", "Authors Table S8 defense with non-singleton shares + CR2"))
    }
  }
  # S8b: Symmetric mean cutoffs (proindex <= 3.0 [9 teams] vs >= 5.0 [26 teams])
  for (cinfo in list(
    list(tag="base", lbl="i.mdegree CR1", ctrl="stats_brw + topic_brw + t2 + t3 + mdegree_f", mode="cr1"),
    list(tag="S2a_CR2", lbl="S2a shares team CR2", ctrl="stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci", mode="cr2")
  )) {
    f <- as.formula(paste(dv_info$dv, "~ g_sym_mean_anti + g_sym_mean_pro +", cinfo$ctrl))
    cv <- c(g_sym_mean_pro = 1, g_sym_mean_anti = -1)
    if (cinfo$mode == "cr1") {
      res <- fit_model_cr1(f, df, df$w_inv, "teamid", cv)
      seff <- if (!is.null(dv_info$sdr)) calc_std_fixed(res$est, dv_info$sdr) else NA_real_
      add_rob(make_row("S8_Group_Defs", paste0("S8b_symmean_", cinfo$tag),
                       paste("S8b: Symmetric mean cutoffs (<=3 vs >=5; 9 vs 26 teams) [", cinfo$lbl, "]"),
                       dv_info$col, dv_info$dv, "pro5_minus_anti3", "model", "All 71 teams (26 Pro, 36 Mod, 9 Anti)",
                       res, seff, "CR1_model_dfG1", "Moves Teams 42,46,75 out & Teams 12,59,83 into Anti"))
    } else {
      res <- fit_team_ols(f, team_all, cv, se_type = "CR2")
      seff <- if (!is.null(dv_info$sdr)) calc_std_fixed(res$est, dv_info$sdr) else NA_real_
      add_rob(make_row("S8_Group_Defs", paste0("S8b_symmean_", cinfo$tag),
                       paste("S8b: Symmetric mean cutoffs (<=3 vs >=5; 9 vs 26 teams) [", cinfo$lbl, "]"),
                       dv_info$col, dv_info$dv, "pro5_minus_anti3", "team", "All 71 teams (26 Pro, 36 Mod, 9 Anti)",
                       res, seff, "CR2_team_Satt"))
    }
  }
  # S8c: Symmetric majority (p12 > 0.5 [5 teams] vs p56 > 0.5 [31 teams]) under S2a shares
  f_maj <- as.formula(paste(dv_info$dv, "~ g_sym_maj_anti + g_sym_maj_pro + stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci"))
  res_maj <- fit_team_ols(f_maj, team_all, c(g_sym_maj_pro = 1, g_sym_maj_anti = -1), se_type = "CR2")
  seff_maj <- if (!is.null(dv_info$sdr)) calc_std_fixed(res_maj$est, dv_info$sdr) else NA_real_
  add_rob(make_row("S8_Group_Defs", "S8c_symmaj_S2a",
                   "S8c: Symmetric majority (p12>0.5 vs p56>0.5; 5 vs 31 teams) [S2a shares CR2]",
                   dv_info$col, dv_info$dv, "maj_pro_minus_anti", "team", "All 71 teams (31 Pro, 35 Mod, 5 Anti)",
                   res_maj, seff_maj, "CR2_team_Satt", "All 5 majority-anti teams retained (incl. Team 47)"))
}

# --- S9: INDIVIDUAL-LEVEL RESEARCHER-MODEL DYADS (PRO-DEFENSE, TABLE S10, FIXED) ---
dy <- read_dta("data/newmodel_d.dta") %>%
  mutate(
    teamid       = as.numeric(teamid),
    u_id         = as.character(u_id),
    id           = as.character(id),
    ame          = as.numeric(ame),
    proindex     = as.numeric(proindex),  # individual attitude (1..6) in 04_Dyads.do
    stats_old    = as.numeric(stats_old), # truly observed (pre-imputation) individual scores
    topic_old    = as.numeric(topic_old),
    degree_f     = factor(degree),
    degree_clean = factor(ifelse(degree == 7, 6, degree)),  # merge singleton degree 7 (Team 70)
    team_size_f  = factor(team_size)
  )
stopifnot(nrow(dy) == 2712, nrow(distinct(dy, u_id, id)) == 2712, n_distinct(dy$teamid) == 71)

add_eq_team_w <- function(d) {
  d %>% group_by(teamid) %>% mutate(w_eq_team = 1 / n()) %>% ungroup()
}

dy_arch    <- dy %>% filter(!is.na(stats_i), !is.na(topic_i))
dy_obs_cc  <- dy %>% filter(!is.na(stats_old), !is.na(topic_old)) %>% add_eq_team_w()
dy_all_eq  <- add_eq_team_w(dy)
dy_tmcov   <- dy %>% left_join(team_all %>% select(teamid, stats_brw, topic_brw), by = "teamid") %>% add_eq_team_w()
dy_comp68  <- dy_tmcov %>% filter(!(teamid %in% c(33, 86, 95))) %>% add_eq_team_w()

# Verify exact observed pre-imputation dyad sample (Sol Step 3 audit check)
stopifnot(nrow(dy_obs_cc) == 2502, n_distinct(dy_obs_cc$u_id) == 142, n_distinct(dy_obs_cc$teamid) == 70)
stopifnot(nrow(dy_comp68) == 2568, n_distinct(dy_comp68$teamid) == 68)
stopifnot(abs(sum(dy_all_eq$w_eq_team) - 71) < 1e-10)

sd_indiv_att <- sd(dy %>% distinct(u_id, proindex) %>% pull(proindex))

for (dspec in list(
  list(col=1, rhs="proindex",        term="indiv_att",     cv=c(proindex=1),          x_sd=sd_indiv_att),
  list(col=3, rhs="indiv1 + indiv3", term="indiv3-indiv1", cv=c(indiv3=1, indiv1=-1), x_sd=NULL)
)) {
  # S9a: Archived 04_Dyads.do (post-imputation stats_i/topic_i, drops Teams 27 & 33 -> G=69)
  f_a <- as.formula(paste("ame ~", dspec$rhs, "+ stats_i + topic_i + team_size_f + degree_f"))
  res_a <- fit_model_cr1(f_a, dy_arch, dy_arch$pweight, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9a_dyad_archived", "S9a: Archived Table S10 dyad reproduction (G=69, pweight)",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("%d teams, %d researchers (%d dyads)", n_distinct(dy_arch$teamid), n_distinct(dy_arch$u_id), nrow(dy_arch)),
                   res_a, calc_std_fixed(res_a$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Reproduces 04_Dyads.do; uses imputed stats_i/topic_i & drops Teams 27, 33"))

  # S9b: Clean minimally adjusted dyads on ALL 71 teams (incl. Team 33 & 27)
  f_b <- as.formula(paste("ame ~", dspec$rhs, "+ team_size_f + degree_clean"))
  res_b <- fit_model_cr1(f_b, dy_all_eq, dy_all_eq$w_eq_team, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9b_dyad_min_all71", "S9b: Clean dyads, minimal controls, all 71 teams (eq team wt)",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("All %d teams, %d researchers (%d dyads)", n_distinct(dy_all_eq$teamid), n_distinct(dy_all_eq$u_id), nrow(dy_all_eq)),
                   res_b, calc_std_fixed(res_b$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Retains Teams 33 & 27; merges singleton degree 7; equal team weight=1"))

  # S9c_min: Same minimal formula on truly observed (pre-imputation stats_old/topic_old) dyads (G=70, N=2,502)
  res_cm <- fit_model_cr1(f_b, dy_obs_cc, dy_obs_cc$w_eq_team, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9c_dyad_min_obs70", "S9c-min: Minimal dyads on truly observed-covariate sample (G=70)",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("%d teams, %d researchers (%d dyads)", n_distinct(dy_obs_cc$teamid), n_distinct(dy_obs_cc$u_id), nrow(dy_obs_cc)),
                   res_cm, calc_std_fixed(res_cm$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Same minimal controls as S9b on pre-imputation stats_old/topic_old non-NA rows (incl. Team 33)"))

  # S9c_obs: Observed pre-imputation individual covariates stats_old + topic_old (G=70, N=2,502)
  f_co <- as.formula(paste("ame ~", dspec$rhs, "+ stats_old + topic_old + team_size_f + degree_clean"))
  res_co <- fit_model_cr1(f_co, dy_obs_cc, dy_obs_cc$w_eq_team, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9c_dyad_obs_cov70", "S9c: Clean dyads with truly observed stats_old/topic_old (G=70)",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("%d teams, %d researchers (%d dyads)", n_distinct(dy_obs_cc$teamid), n_distinct(dy_obs_cc$u_id), nrow(dy_obs_cc)),
                   res_co, calc_std_fixed(res_co$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Uses un-imputed sem_p.csv stats_old/topic_old; retains Team 33, drops Team 27"))

  # S9d: Clean dyads on all 71 teams with team-level skill/topic controls
  f_d <- as.formula(paste("ame ~", dspec$rhs, "+ stats_brw + topic_brw + team_size_f + degree_clean"))
  res_d <- fit_model_cr1(f_d, dy_tmcov, dy_tmcov$w_eq_team, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9d_dyad_tmcov_all71", "S9d: Clean dyads, team skill/topic controls, all 71 teams",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("All %d teams, %d researchers (%d dyads)", n_distinct(dy_tmcov$teamid), n_distinct(dy_tmcov$u_id), nrow(dy_tmcov)),
                   res_d, calc_std_fixed(res_d$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Retains Teams 33 & 27 with team-level stats_brw/topic_brw"))

  # S9e: Complete-responder teams only (G=68, dropping Teams 33, 86, 95; exact 2,568 dyads)
  res_e <- fit_model_cr1(f_d, dy_comp68, dy_comp68$w_eq_team, "teamid", dspec$cv)
  add_rob(make_row("S9_Dyads", "S9e_dyad_complete68", "S9e: Complete-responder teams only (G=68, clean dyads)",
                   dspec$col, "ame", dspec$term, "dyad",
                   sprintf("%d complete-response teams, %d researchers (%d dyads)",
                           n_distinct(dy_comp68$teamid), n_distinct(dy_comp68$u_id), nrow(dy_comp68)),
                   res_e, calc_std_fixed(res_e$est, ref_sd_y$ame, dspec$x_sd), "CR1_model_dfG1",
                   "Excludes partial-response Teams 33 (1/3), 86 (2/3), 95 (2/3)"))
}

# --- S10: STEPWISE TAIL OUTCOME DEFINITIONS (Cols 4-9) ---
df_zvalid <- df %>% filter(!is.na(z)) %>% group_by(teamid) %>% mutate(w_zvalid = 1 / n()) %>% ungroup()
stopifnot(nrow(df_zvalid) == 1252, n_distinct(df_zvalid$teamid) == 71, abs(sum(df_zvalid$w_zvalid) - 71) < 1e-10)
team_zvalid <- make_team_df(df_zvalid)

# S10a: Fix t75m14 missing-z bug ONLY (at original |z|>1.645; both NA and 0 sensitivity)
run_trio_model("S10_Tails", "S10a_fixz_na", "S10a: Fix t75m14 missing-z bug (NA, |z|>1.645, i.mdegree)",
               "neg10s_fix1645_na", 3, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10a_fixz_zero", "S10a: Fix t75m14 missing-z bug (0, |z|>1.645, i.mdegree)",
               "neg10s_fix1645_zero", 3, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df, df$w_inv, "71 teams (1,253 models)")

# S10b: Conventional two-tailed |z| > 1.96 (original pooled cutoffs -0.071 / 0.052)
run_trio_model("S10_Tails", "S10b_z196_base", "S10b: Two-tailed |z|>1.96, original cutoffs (i.mdegree)",
               "neg10s_196", 3, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10b_z196_base", "S10b: Two-tailed |z|>1.96, original cutoffs (i.mdegree)",
               "pos10s_196", 6, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")

# S10c: Primary pre-specified within-IV TEAM-weighted 10th/90th cutoffs + |z| > 1.96
run_trio_model("S10_Tails", "S10c_ivcut_base", "S10c: Within-IV team-wt 10%/90% cutoffs + |z|>1.96 (i.mdegree)",
               "neg10s_iv_196", 3, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)",
               notes = "Corrected equal-team-weighted within-IV cutoffs")
run_trio_model("S10_Tails", "S10c_ivcut_base", "S10c: Within-IV team-wt 10%/90% cutoffs + |z|>1.96 (i.mdegree)",
               "pos10s_iv_196", 6, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)",
               notes = "Corrected equal-team-weighted within-IV cutoffs")
run_trio_model("S10_Tails", "S10c_ivcut_S2a", "S10c: Within-IV team-wt 10%/90% cutoffs + |z|>1.96 (S2a shares)",
               "neg10s_iv_196", 3, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10c_ivcut_S2a", "S10c: Within-IV team-wt 10%/90% cutoffs + |z|>1.96 (S2a shares)",
               "pos10s_iv_196", 6, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")

# S10c-modwt sensitivity: within-IV MODEL-weighted 10th/90th cutoffs + |z| > 1.96 (per Opus Step 3 fairness)
run_trio_model("S10_Tails", "S10c_ivmod_S2a", "S10c-sens: Within-IV model-wt 10%/90% cutoffs + |z|>1.96 (S2a)",
               "neg10s_ivmod_196", 3, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)",
               notes = "Model-weighted within-IV cutoffs sensitivity")
run_trio_model("S10_Tails", "S10c_ivmod_S2a", "S10c-sens: Within-IV model-wt 10%/90% cutoffs + |z|>1.96 (S2a)",
               "pos10s_ivmod_196", 6, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")

# S10d: All signed significant (no 10% cutoff, rebuilt at |z| > 1.96)
run_trio_model("S10_Tails", "S10d_signed_base", "S10d: All signed significant |z|>1.96, no 10% cutoff (i.mdegree)",
               "negsig_196", 3, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10d_signed_base", "S10d: All signed significant |z|>1.96, no 10% cutoff (i.mdegree)",
               "possig_196", 6, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10d_signed_S2a", "S10d: All signed significant |z|>1.96, no 10% cutoff (S2a shares)",
               "negsig_196", 3, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")
run_trio_model("S10_Tails", "S10d_signed_S2a", "S10d: All signed significant |z|>1.96, no 10% cutoff (S2a shares)",
               "possig_196", 6, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
               df_zvalid, df_zvalid$w_zvalid, "71 teams (1,252 valid-z models)")

# Complete Group 3 vs Rest negative-tail sensitivity ladder under S2a + CR2 (per Opus Step 3)
for (gt in list(
  list(id="S10_g3rest_orig",     dv="neg10s",           tdf=team_all,    lbl="Group 3 vs Rest: Original neg10s (S2a, CR2)"),
  list(id="S10_g3rest_z196",     dv="neg10s_196",       tdf=team_zvalid, lbl="Group 3 vs Rest: Pooled cutoff |z|>1.96 (S2a, CR2)"),
  list(id="S10_g3rest_ivmod",    dv="neg10s_ivmod_196", tdf=team_zvalid, lbl="Group 3 vs Rest: Within-IV model-wt |z|>1.96 (S2a, CR2)"),
  list(id="S10_g3rest_ivteam",   dv="neg10s_iv_196",    tdf=team_zvalid, lbl="Group 3 vs Rest: Within-IV team-wt |z|>1.96 (S2a, CR2)"),
  list(id="S10_g3rest_negsig",   dv="negsig_196",       tdf=team_zvalid, lbl="Group 3 vs Rest: All signed neg |z|>1.96 (S2a, CR2)")
)) {
  f <- as.formula(paste(gt$dv, "~ group3 + stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci"))
  res <- fit_team_ols(f, gt$tdf, c(group3 = 1), se_type = "CR2")
  add_rob(make_row("S10_Tails", gt$id, gt$lbl, 6, gt$dv, "group3_vs_rest", "team",
                   "All 71 teams (31 Pro vs 40 Rest)", res, NA_real_, "CR2_team_Satt",
                   sprintf("Team-level base rate = %.1f%%", 100 * mean(gt$tdf[[gt$dv]]))))
}

# --- S11: MODEL-WEIGHTED ESTIMAND & COVARIATE SENSITIVITY ---
for (dv_info in list(
  list(dv="ame", off=0, sdr=ref_sd_y$ame),
  list(dv="neg10s", off=3, sdr=NULL),
  list(dv="pos10s", off=6, sdr=NULL)
)) {
  run_trio_model("S11_Weight_Cov", "S11a_unwt_base", "S11a: Equal-model weighting w=1 (distinct estimand, i.mdegree)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
                 df, rep(1, nrow(df)), "All 71 teams (1,253 models, w=1)", sd_y_ref = dv_info$sdr,
                 notes = "Distinct model-weighted target estimand")
  run_trio_model("S11_Weight_Cov", "S11a_unwt_S2a", "S11a: Equal-model weighting w=1 (distinct estimand, S2a shares)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
                 df, rep(1, nrow(df)), "All 71 teams (1,253 models, w=1)", sd_y_ref = dv_info$sdr)
}
run_trio_model("S11_Weight_Cov", "S11b_pbelief_base", "S11b: Mediator-adjusted (+ pbelief, i.mdegree)",
               "ame", 0, "pbelief + stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df, df$w_inv, "All 71 teams (1,253 models)", sd_y_ref = ref_sd_y$ame,
               notes = "Authors Table S2 variant; pbelief is potential post-ideology mediator")
df_no27 <- df %>% filter(teamid != 27)
run_trio_model("S11_Weight_Cov", "S11b_drop27_base", "S11b: Drop Team 27 (broken hot-deck imputation, i.mdegree)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_no27, df_no27$w_inv, "70 teams excl. Team 27 (1,241 models)", sd_y_ref = ref_sd_y$ame)

# --- S12: SINGLE PRE-SPECIFIED JOINT "CLEAN REASONABLE ANALYST" BENCHMARK (Cols 1-9) ---
run_trio_team("S12_Clean_Joint", "S12_clean_ivsd", "S12: Joint clean benchmark (within-IV SD AME + S2a shares + CR2, G=71)",
              "ame_iv_sd", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_all, "All 71 teams (1,253 models, uncentered IV-SD)",
              sd_y_ref = ref_sd_y$ame_iv_sd, se_type = "CR2",
              notes = "Single pre-specified joint clean-analyst benchmark")
run_trio_team("S12_Clean_Joint", "S12_clean_amez", "S12-verif: Joint clean benchmark (BRW AME_Z stock+flow + S2a + CR2, G=71)",
              "ame_z", 0, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_sf, "All 71 teams, stock+flow (1,210 models)",
              sd_y_ref = ref_sd_y$ame_z, se_type = "CR2")
run_trio_team("S12_Clean_Joint", "S12_clean_tails", "S12: Joint clean benchmark tails (within-IV team-wt 10%/90%, |z|>1.96 + S2a + CR2)",
              "neg10s_iv_196", 3, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_zvalid, "All 71 teams (1,252 valid-z models)", se_type = "CR2",
              notes = sprintf("Pre-specified team-weighted within-IV cutoffs; base rate = %.1f%%", 100 * mean(team_zvalid$neg10s_iv_196)))
run_trio_team("S12_Clean_Joint", "S12_clean_tails", "S12: Joint clean benchmark tails (within-IV team-wt 10%/90%, |z|>1.96 + S2a + CR2)",
              "pos10s_iv_196", 6, "stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci",
              team_zvalid, "All 71 teams (1,252 valid-z models)", se_type = "CR2",
              notes = sprintf("Pre-specified team-weighted within-IV cutoffs; base rate = %.1f%%", 100 * mean(team_zvalid$pos10s_iv_196)))

# Added post-lock fairness checks: Group 3 vs Rest under S12 joint clean specification
for (c_info in list(
  list(col=3, dv="ame_iv_sd",     tdf=team_all,    sdr=ref_sd_y$ame_iv_sd, lbl="S12 + Group 3 vs Rest (within-IV SD AME + S2a + CR2) [post-lock]"),
  list(col=3, dv="ame_z",         tdf=team_sf,     sdr=ref_sd_y$ame_z,     lbl="S12 + Group 3 vs Rest (BRW AME_Z stock+flow + S2a + CR2) [post-lock]"),
  list(col=6, dv="neg10s_iv_196", tdf=team_zvalid, sdr=NULL,               lbl="S12 + Group 3 vs Rest (team-wt IV neg10s + S2a + CR2) [post-lock]"),
  list(col=9, dv="pos10s_iv_196", tdf=team_zvalid, sdr=NULL,               lbl="S12 + Group 3 vs Rest (team-wt IV pos10s + S2a + CR2) [post-lock]")
)) {
  f <- as.formula(paste(c_info$dv, "~ group3 + stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci"))
  res <- fit_team_ols(f, c_info$tdf, c(group3 = 1), se_type = "CR2")
  seff <- if (!is.null(c_info$sdr)) calc_std_fixed(res$est, c_info$sdr) else NA_real_
  add_rob(make_row("S12_Clean_Joint", paste0("S12_g3rest_", c_info$dv), c_info$lbl,
                   c_info$col, c_info$dv, "group3_vs_rest", "team", "All 71 teams (31 vs 40)",
                   res, seff, "CR2_team_Satt", "Added post-lock for fairness to authors Table S8 contrast"))
}

# ==============================================================================
# 5. PART 3: SUPPLEMENTARY ARCHIVE BUG-FIX AUDITS (B1 - B4)
# ==============================================================================

# --- B1: TABLES S3-S4 PEER-REVIEW WEIGHT INVERSION BUG ---
# Match Stata float precision for pscore_1 as stored in 02_Main_Regs.do
df_b1 <- df %>%
  mutate(
    pscore_1 = pscore - 3.190467,
    w_bug    = 1 / (pscore_1 * nmodel),
    w_fix    = pscore / nmodel
  )
df_b1_pos <- df_b1 %>% filter(pscore_1 > 0)
stopifnot(nrow(df_b1_pos) == 1178, n_distinct(df_b1_pos$teamid) == 67)

for (dv_info in list(list(dv="neg10s", off=3), list(dv="pos10s", off=6))) {
  run_trio_model("B1_PeerWeight_Bug", "B1_archived_bug", "B1: Archived buggy iw=1/(pscore_1*nmodel) (N=1,178, G=67)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
                 df_b1_pos, df_b1_pos$w_bug, "67 teams (1,178 models; 75 dropped <=0)",
                 notes = "Reproduces 02_Main_Regs.do:193-214 inverted weights (3 main contrasts)")
  run_trio_model("B1_PeerWeight_Bug", "B1_fixed_restr", "B1: Corrected aw=pscore/nmodel on restricted N=1,178 (G=67)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
                 df_b1_pos, df_b1_pos$w_fix, "67 teams (1,178 models, same rows as bug)",
                 notes = "Isolates weight-inversion fix on identical sample")
  run_trio_model("B1_PeerWeight_Bug", "B1_fixed_full", "B1: Corrected aw=pscore/nmodel on full N=1,253 (G=71)",
                 dv_info$dv, dv_info$off, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
                 df_b1, df_b1$w_fix, "All 71 teams (1,253 models)",
                 notes = "Matches Table S2 aw=pscore/nmodel weighting")
}

# --- B2: SPECIFICATION CURVE RECONSTRUCTION AUDIT (03_Robustness.do & 06_Spec_Curve.Rmd) ---
ir_main <- read_xlsx("code/Stata Main Results/ideology_results.xlsx") %>%
  mutate(source_file = "main", pair_id = ceiling(row_number() / 2))
ir_dyad <- read_xlsx("code/Stata Main Results/ideology_resultsd.xlsx") %>%
  mutate(source_file = "dyad", pair_id = ceiling(row_number() / 2))

parse_spec_file <- function(d) {
  d %>%
    group_by(source_file, pair_id) %>%
    summarise(
      model_label = first(model),
      ideology    = first(ideology),
      coef_str    = first(coeff),
      se_str      = last(coeff),
      .groups     = "drop"
    ) %>%
    mutate(
      sig_star    = str_detect(coef_str, "\\*"),
      sig_star05  = str_detect(coef_str, "\\*\\*"),
      no_disc_fe  = str_detect(model_label, "_00_")
    )
}

spec_all <- bind_rows(parse_spec_file(ir_main), parse_spec_file(ir_dyad))
dup_labels <- spec_all %>% count(model_label) %>% filter(n > 1)
n_disagree_dup <- spec_all %>%
  filter(model_label %in% dup_labels$model_label) %>%
  group_by(model_label) %>%
  summarise(disagree = n_distinct(sig_star) > 1, .groups = "drop") %>%
  summarise(n = sum(disagree)) %>% pull(n)

buggy_sc <- bind_rows(
  read_xlsx("code/Stata Main Results/ideology_results.xlsx"),
  read_xlsx("code/Stata Main Results/ideology_resultsd.xlsx")
) %>%
  fill(model, .direction = "down") %>%
  mutate(
    row_type = if_else(str_detect(coeff, "\\("), "se", "coef"),
    sig      = if_else(row_type == "coef" & str_detect(coeff, "\\*"), 1L, 0L)
  ) %>%
  group_by(model) %>%
  summarise(sig = first(na.omit(sig)), .groups = "drop") %>%
  filter(!is.na(model)) %>%
  mutate(no_disc_fe = str_detect(model, "_00_"))

# Re-estimate ALL 570 Table 1-DV non-oldimm main specs with exact t(df=G-1) critical values & signed effects
# (Explicitly noting 03_Robustness.do:1085 has a malformed Stata conditional in peer-weighted pos10s single-group arm)
ctrl_sets <- list(
  "00" = "",
  "01" = "mdegree_f",
  "02" = "mdegree_f + stats_brw + topic_brw",
  "03" = "mdegree_f + stats_brw + topic_brw + t2 + t3",
  "04" = "factor(degree1)",
  "05" = "factor(degree1) + stats_brw + topic_brw",
  "06" = "factor(degree1) + stats_brw + topic_brw + t2 + t3",
  "07" = "factor(counter2)",
  "08" = "factor(counter2) + stats_brw + topic_brw",
  "09" = "factor(counter2) + stats_brw + topic_brw + t2 + t3",
  "10" = "mdegree_f + pbelief",
  "11" = "mdegree_f + stats_brw + topic_brw + pbelief",
  "12" = "mdegree_f + stats_brw + topic_brw + t2 + t3 + pbelief",
  "13" = "factor(degree1) + pbelief",
  "14" = "factor(degree1) + stats_brw + topic_brw + pbelief",
  "15" = "factor(degree1) + stats_brw + topic_brw + t2 + t3 + pbelief",
  "16" = "factor(counter2) + pbelief",
  "17" = "factor(counter2) + stats_brw + topic_brw + pbelief",
  "18" = "factor(counter2) + stats_brw + topic_brw + t2 + t3 + pbelief"
)
sc_exact_rows <- list()
for (dv_cur in c("ame", "neg10s", "pos10s")) {
  exp_sign <- if (dv_cur == "neg10s") -1 else 1
  for (w_cur in c("1/nmodel", "pscore/nmodel")) {
    wv <- if (w_cur == "1/nmodel") df$w_inv else df$pscore / df$nmodel
    for (ci in names(ctrl_sets)) {
      cs <- ctrl_sets[[ci]]
      spec5 <- list(
        list(nm="proindex",      rhs="proindex",        cv=c(proindex=1),          sgn=exp_sign),
        list(nm="p56-p12",       rhs="p12 + p56",       cv=c(p56=1, p12=-1),       sgn=exp_sign),
        list(nm="group3-group1", rhs="group1 + group3", cv=c(group3=1, group1=-1), sgn=exp_sign),
        list(nm=if (dv_cur=="pos10s") "p12" else "p56",
             rhs=if (dv_cur=="pos10s") "p12" else "p56",
             cv=setNames(1, if (dv_cur=="pos10s") "p12" else "p56"),
             sgn=if (dv_cur=="pos10s") -1 else exp_sign),
        list(nm=if (dv_cur=="pos10s") "group1" else "group3",
             rhs=if (dv_cur=="pos10s") "group1" else "group3",
             cv=setNames(1, if (dv_cur=="pos10s") "group1" else "group3"),
             sgn=if (dv_cur=="pos10s") -1 else exp_sign)
      )
      for (sp in spec5) {
        f <- as.formula(paste(dv_cur, "~", sp$rhs, if (nzchar(cs)) paste("+", cs) else ""))
        res <- fit_model_cr1(f, df, wv, "teamid", sp$cv)
        sc_exact_rows[[length(sc_exact_rows) + 1]] <- tibble(
          dv = dv_cur, weight = w_cur, ctrl_id = ci, has_disc_fe = (ci != "00"),
          ideology = sp$nm, estimate = res$est, se = res$se, p_t = res$p,
          expected_sign = (sign(res$est) == sp$sgn),
          sig_10_t = (res$p < 0.10) & (sign(res$est) == sp$sgn),
          sig_05_t = (res$p < 0.05) & (sign(res$est) == sp$sgn)
        )
      }
    }
  }
}
sc_exact <- bind_rows(sc_exact_rows)
sc_nodisc <- sc_exact %>% filter(!has_disc_fe)
sc_wdisc  <- sc_exact %>% filter(has_disc_fe)

add_rob(make_row("B2_SpecCurve_Audit", "B2_archived_buggy", "B2: Archived buggy 06_Spec_Curve.Rmd (823 merged labels, z-stars)",
                 NA_integer_, "spec_curve_share", "all_specs", "spec_curve", "823 merged labels from 1,127 posted rows",
                 list(est = mean(buggy_sc$sig), se = NA_real_, t = NA_real_, df = NA_real_, p = NA_real_,
                      ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = nrow(buggy_sc), n_models_contrib = 1253, n_teams = 71),
                 NA_real_, "Archive_audit",
                 sprintf("All: %d/%d (%.1f%%); With-FE: %d/%d (%.1f%%); %d reused labels (3 specs each), %d flag disagreements; paper states 883",
                         sum(buggy_sc$sig), nrow(buggy_sc), 100 * mean(buggy_sc$sig),
                         sum(buggy_sc$sig[!buggy_sc$no_disc_fe]), sum(!buggy_sc$no_disc_fe),
                         100 * mean(buggy_sc$sig[!buggy_sc$no_disc_fe]),
                         nrow(dup_labels), n_disagree_dup)))

add_rob(make_row("B2_SpecCurve_Audit", "B2_unmerged_all", "B2: Unmerged archived workbook (all 1,127 posted rows, z-stars 1.64/1.96)",
                 NA_integer_, "spec_curve_share", "all_specs", "spec_curve", "All 1,127 posted regressions (no label merging)",
                 list(est = mean(spec_all$sig_star), se = NA_real_, t = NA_real_, df = NA_real_, p = NA_real_,
                      ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = nrow(spec_all), n_models_contrib = 1253, n_teams = 71),
                 NA_real_, "Archive_audit",
                 sprintf("z>1.64: All %d/%d (%.1f%%), No-FE %d/%d (%.1f%%), With-FE %d/%d (%.1f%%) | z>1.96: All %d/%d (%.1f%%)",
                         sum(spec_all$sig_star), nrow(spec_all), 100 * mean(spec_all$sig_star),
                         sum(spec_all$sig_star[spec_all$no_disc_fe]), sum(spec_all$no_disc_fe),
                         100 * mean(spec_all$sig_star[spec_all$no_disc_fe]),
                         sum(spec_all$sig_star[!spec_all$no_disc_fe]), sum(!spec_all$no_disc_fe),
                         100 * mean(spec_all$sig_star[!spec_all$no_disc_fe]),
                         sum(spec_all$sig_star05), nrow(spec_all), 100 * mean(spec_all$sig_star05))))

add_rob(make_row("B2_SpecCurve_Audit", "B2_exact_t_main", "B2: Cleanly reconstructed Table 1 DVs spec curve (exact t-test, signed, 570 specs)",
                 NA_integer_, "spec_curve_share", "all_specs", "spec_curve", "570 Table 1-DV specs (corrected 03_Robustness.do:1085)",
                 list(est = mean(sc_exact$sig_05_t), se = NA_real_, t = NA_real_, df = NA_real_, p = NA_real_,
                      ci_low = NA_real_, ci_high = NA_real_, r2 = NA_real_,
                      n_obs = nrow(sc_exact), n_models_contrib = 1253, n_teams = 71),
                 NA_real_, "Exact_t_CR1",
                 sprintf("p<0.05 signed: All %.1f%% (%d/%d), No-FE %.1f%% (%d/%d), With-FE %.1f%% (%d/%d) | p<0.10 signed: All %.1f%%, No-FE %.1f%%, With-FE %.1f%%",
                         100 * mean(sc_exact$sig_05_t), sum(sc_exact$sig_05_t), nrow(sc_exact),
                         100 * mean(sc_nodisc$sig_05_t), sum(sc_nodisc$sig_05_t), nrow(sc_nodisc),
                         100 * mean(sc_wdisc$sig_05_t), sum(sc_wdisc$sig_05_t), nrow(sc_wdisc),
                         100 * mean(sc_exact$sig_10_t), 100 * mean(sc_nodisc$sig_10_t), 100 * mean(sc_wdisc$sig_10_t))))

# --- B3: TABLE 2 OUT-OF-SAMPLE EXPECTED AME (05_Expected_AME.do) ---
df_t2 <- df %>%
  mutate(spec_key = paste(scale, stock, flow, level_cyear, allavailable, w1996, w2006, w2016, sep = "_"))

cell_stats <- df_t2 %>%
  group_by(spec_key) %>%
  summarise(mame_insample = mean(ame), cell_n = n(), cell_sum = sum(ame), cell_teams = n_distinct(teamid), .groups = "drop")
team_cell <- df_t2 %>%
  group_by(spec_key, teamid) %>%
  summarise(tc_n = n(), tc_sum = sum(ame), .groups = "drop")

df_t2 <- df_t2 %>%
  left_join(cell_stats, by = "spec_key") %>%
  left_join(team_cell, by = c("spec_key", "teamid")) %>%
  mutate(mame_loto_cell = ifelse(cell_n > tc_n, (cell_sum - tc_sum) / (cell_n - tc_n), NA_real_))

df_t2$mame_loto_add <- NA_real_
for (tid in unique(df_t2$teamid)) {
  tr <- df_t2 %>% filter(teamid != tid)
  te_idx <- which(df_t2$teamid == tid)
  m_add <- lm(ame ~ scale + stock + flow + level_cyear + allavailable + w1996 + w2006 + w2016, data = tr)
  df_t2$mame_loto_add[te_idx] <- predict(m_add, newdata = df_t2[te_idx, , drop = FALSE])
}

df_t2_peer <- df_t2 %>%
  filter(!is.na(mame_loto_cell)) %>%
  group_by(teamid) %>%
  mutate(w_peer = 1 / n()) %>%
  ungroup()
stopifnot(nrow(df_t2_peer) == 1124, n_distinct(df_t2_peer$teamid) == 67)

sd_mame_in  <- sd(make_team_df(df_t2, "mame_insample")$mame_insample)
sd_mame_add <- sd(make_team_df(df_t2, "mame_loto_add")$mame_loto_add)
sd_mame_lc  <- sd(make_team_df(df_t2_peer, "mame_loto_cell")$mame_loto_cell)

run_trio_model("B3_Table2_OOS", "B3_insample_all", "B3: Archived Table 2 in-sample 58-cell mame (n=1,253)",
               "mame_insample", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_t2, df_t2$w_inv, "All 71 teams (1,253 models; 24 single-team cells)",
               sd_y_ref = sd_mame_in, notes = "Pub Table 2 prints Col 1 * despite archived p=0.1061")
run_trio_model("B3_Table2_OOS", "B3_loto_add_all", "B3: Leave-one-team-out additive 8-dummy expected AME (n=1,253)",
               "mame_loto_add", 0, "stats_brw + topic_brw + t2 + t3 + mdegree_f",
               df_t2, df_t2$w_inv, "All 71 teams (1,253 models, fully out-of-sample)", sd_y_ref = sd_mame_add)
run_trio_model("B3_Table2_OOS", "B3_obs_peersub", "B3: Observed AME on peer-supported cells (n=1,124, same rows)",
               "ame", 0, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
               df_t2_peer, df_t2_peer$w_peer, "67 teams (1,124 peer-supported models)", sd_y_ref = ref_sd_y$ame)
run_trio_model("B3_Table2_OOS", "B3_insample_peersub", "B3: In-sample 58-cell mame on peer-supported cells (n=1,124)",
               "mame_insample", 0, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
               df_t2_peer, df_t2_peer$w_peer, "67 teams (1,124 peer-supported models)", sd_y_ref = sd_mame_in)
run_trio_model("B3_Table2_OOS", "B3_loto_cell_peersub", "B3: Leave-one-team-out 58-cell mame on peer-supported cells (n=1,124)",
               "mame_loto_cell", 0, "stats_brw + topic_brw + t2 + t3 + factor(mdegree)",
               df_t2_peer, df_t2_peer$w_peer, "67 teams (1,124 peer-supported models)", sd_y_ref = sd_mame_lc)

# --- B4: TABLE S9 SENIORITY (oldimm) MISSINGNESS BUG ---
df_s9 <- df %>%
  mutate(
    oldimm_num  = as.numeric(oldimm),
    oldanti_bug = ifelse(is.na(oldimm_num), 0, as.numeric(oldimm_num <= 2)),
    oldpro_bug  = ifelse(is.na(oldimm_num), 1, as.numeric(oldimm_num >= 5)),
    oldanti_fix = ifelse(is.na(oldimm_num), NA_real_, as.numeric(oldimm_num <= 2)),
    oldpro_fix  = ifelse(is.na(oldimm_num), NA_real_, as.numeric(oldimm_num >= 5))
  )

res_s9_bug <- fit_model_cr1(ame ~ oldanti_bug + oldpro_bug + stats_brw + topic_brw + t2 + t3 + mdegree_f,
                            df_s9, df_s9$w_inv, "teamid", c(oldpro_bug = 1, oldanti_bug = -1))
add_rob(make_row("B4_Seniority_Bug", "B4_oldimm_bug", "B4: Archived Table S9 (oldpro - oldanti; Stata NA>=5 bug keeps Team 27)",
                 3, "ame", "oldpro-oldanti", "model", "All 71 teams (1,253 models; Team 27 coded oldpro=1)",
                 res_s9_bug, calc_std_fixed(res_s9_bug$est, ref_sd_y$ame), "CR1_model_dfG1",
                 "Flipped sign vs Stata oldanti-oldpro so positive = Pro > Anti"))

df_s9_fix <- df_s9 %>% filter(!is.na(oldimm_num))
res_s9_fix <- fit_model_cr1(ame ~ oldanti_fix + oldpro_fix + stats_brw + topic_brw + t2 + t3 + mdegree_f,
                            df_s9_fix, df_s9_fix$w_inv, "teamid", c(oldpro_fix = 1, oldanti_fix = -1))
add_rob(make_row("B4_Seniority_Bug", "B4_oldimm_fix", "B4: Fixed Table S9 (NA propagated; drops Team 27, G=70)",
                 3, "ame", "oldpro-oldanti", "model", "70 teams (1,241 models; 7 anti, 34 pro, 29 mod)",
                 res_s9_fix, calc_std_fixed(res_s9_fix$est, ref_sd_y$ame), "CR1_model_dfG1"))

res_s9_s2a <- fit_model_cr1(ame ~ oldanti_fix + oldpro_fix + stats_brw + topic_brw + t2 + t3 + sh_soc + sh_polsci,
                            df_s9_fix, df_s9_fix$w_inv, "teamid", c(oldpro_fix = 1, oldanti_fix = -1))
add_rob(make_row("B4_Seniority_Bug", "B4_oldimm_S2a", "B4: Fixed Table S9 with S2a discipline shares (G=70)",
                 3, "ame", "oldpro-oldanti", "model", "70 teams (1,241 models)",
                 res_s9_s2a, calc_std_fixed(res_s9_s2a$est, ref_sd_y$ame), "CR1_model_dfG1"))

rob_df <- bind_rows(rob_list)
write_csv(rob_df, "robustness_results.csv")
cat("✓ Saved robustness_results.csv with", nrow(rob_df), "rows and loto_results.csv with", nrow(loto_df), "rows.\n")

# ==============================================================================
# 6. PART 4: PUBLICATION-GRADE SUMMARY FIGURE (robustness.png)
# ==============================================================================
plot_base <- rob_df %>%
  mutate(
    scale_mult  = ifelse(!is.na(std_effect) & abs(estimate) > 1e-12, abs(std_effect / estimate), NA_real_),
    std_ci_low  = ifelse(!is.na(scale_mult) & !is.na(ci_low),  ci_low  * scale_mult, NA_real_),
    std_ci_high = ifelse(!is.na(scale_mult) & !is.na(ci_high), ci_high * scale_mult, NA_real_),
    sig_cat     = factor(case_when(
      p_value < 0.05 ~ "p < 0.05",
      p_value < 0.10 ~ "0.05 <= p < 0.10",
      TRUE           ~ "p >= 0.10"
    ), levels = c("p < 0.05", "0.05 <= p < 0.10", "p >= 0.10"))
  )

# Panel A: Co-Primary Group Contrast (Col 3), cleanly separating same-estimand vs alternative group contrasts
spec_order_a <- tribble(
  ~check_id,           ~short_label,                                       ~panel_grp,
  "B0",                "Published Table 1 baseline (i.mdegree, CR1)",      "Same Pro − Anti Contrast (Col 3)",
  "S1a",               "S1a: Unadjusted bivariate (G=71, CR1)",            "Same Pro − Anti Contrast (Col 3)",
  "S1b",               "S1b: Non-discipline controls only (G=71, CR1)",    "Same Pro − Anti Contrast (Col 3)",
  "S1c_4sing",         "S1c: Drop 4 singletons, no disc. FEs (G=67, CR1)", "Same Pro − Anti Contrast (Col 3)",
  "S2a",               "S2a: Discipline shares, all 71 teams (CR1)",       "Same Pro − Anti Contrast (Col 3)",
  "S2b",               "S2b: 4-cell collapsed disc. FEs (G=71, CR1)",      "Same Pro − Anti Contrast (Col 3)",
  "S3a_HC1_base",      "S3a: Baseline, team-level HC1 (N=71)",             "Same Pro − Anti Contrast (Col 3)",
  "S3b_CR2_base67",    "S3b: Baseline G=67, team CR2 (Satterthwaite)",     "Same Pro − Anti Contrast (Col 3)",
  "S3b_CR2_S2a",       "S3b: Disc. shares G=71, team CR2 (Satterthwaite)", "Same Pro − Anti Contrast (Col 3)",
  "S2a_drop33_CR2",    "S2a: Disc. shares excl. Team 33 only (G=70, CR2)", "Same Pro − Anti Contrast (Col 3)",
  "S2a_comp68_CR2",    "S2a: Disc. shares, complete-68 teams (CR2)",       "Same Pro − Anti Contrast (Col 3)",
  "S4a_amez_base",     "S4a: BRW AME_Z, stock+flow (i.mdegree, CR1)",      "Same Pro − Anti Contrast (Col 3)",
  "S4b_ivsd_base",     "S4b: Within-IV SD AME, all 1,253 (i.mdegree)",     "Same Pro − Anti Contrast (Col 3)",
  "S5a_stock_base",    "S5a: Stock models only (n=621, G=69, CR1)",        "Same Pro − Anti Contrast (Col 3)",
  "S5b_flow_base",     "S5b: Flow models only (n=589, G=63, CR1)",         "Same Pro − Anti Contrast (Col 3)",
  "S6a_med_base67",    "S6a: Team median AME* (Baseline G=67, CR2)",       "Same Pro − Anti Contrast (Col 3)",
  "S6b_win_base",      "S6b: Within-IV 5%/95% Winsorized AME* (CR1)",      "Same Pro − Anti Contrast (Col 3)",
  "S6c_rankOLS_S2a",   "S6c: Within-IV rank pct (S2a, CR2)",               "Same Pro − Anti Contrast (Col 3)",
  "S7_drop42_base",    "S7: Drop Team 42 only (n=2 Anti, i.mdegree)",      "Same Pro − Anti Contrast (Col 3)",
  "S7_drop13_base",    "S7: Drop Team 13 only (Pro outlier, i.mdegree)",   "Same Pro − Anti Contrast (Col 3)",
  "S11a_unwt_base",    "S11a: Equal-model weighting w=1 (i.mdegree)",      "Same Pro − Anti Contrast (Col 3)",
  "S12_clean_ivsd",    "S12: Joint clean benchmark (IV-SD + S2a + CR2)",   "Same Pro − Anti Contrast (Col 3)",
  "S8a_g3rest_S2a_CR2","S8a: Group 3 vs Rest [31 vs 40] (S2a, CR2)",       "Alt. Group\n(S8)",
  "S8b_symmean_base",  "S8b: Symmetric cutoffs <=3 vs >=5 (i.mdegree)",    "Alt. Group\n(S8)",
  "S8c_symmaj_S2a",    "S8c: Symmetric majority p12>.5 vs p56>.5 (S2a)",   "Alt. Group\n(S8)"
) %>% mutate(
  short_label = factor(short_label, levels = rev(short_label)),
  panel_grp   = factor(panel_grp, levels = c("Same Pro − Anti Contrast (Col 3)", "Alt. Group\n(S8)"))
)

# Panel B: Co-Primary Continuous Sentiment (proindex, Col 1)
spec_order_b <- spec_order_a %>%
  filter(panel_grp == "Same Pro − Anti Contrast (Col 3)") %>%
  mutate(short_label = factor(as.character(short_label), levels = rev(as.character(short_label))))

df_pa <- plot_base %>%
  filter(table1_col == 3, outcome %in% c("ame", "ame_z", "ame_iv_sd", "ame_median", "ame_win_iv", "ame_rank_pct"),
         !(check_id %in% c("S6c_auc_g3g1", "S6c_auc_g3rest"))) %>%
  inner_join(spec_order_a, by = "check_id")

df_pb <- plot_base %>%
  filter(table1_col == 1, outcome %in% c("ame", "ame_z", "ame_iv_sd", "ame_median", "ame_win_iv", "ame_rank_pct"),
         check_id != "S6c_spearman") %>%
  inner_join(spec_order_b, by = "check_id")

# Panel C: Tail Outcomes (Cols 6 & 9, showing team-level base rates & separating Group 3 vs Rest & signed sig)
base_rates <- c(
  neg10s = 100 * mean(team_all$neg10s),
  pos10s = 100 * mean(team_all$pos10s),
  neg10s_196 = 100 * mean(team_zvalid$neg10s_196),
  pos10s_196 = 100 * mean(team_zvalid$pos10s_196),
  neg10s_iv_196 = 100 * mean(team_zvalid$neg10s_iv_196),
  pos10s_iv_196 = 100 * mean(team_zvalid$pos10s_iv_196),
  negsig_196 = 100 * mean(team_zvalid$negsig_196),
  possig_196 = 100 * mean(team_zvalid$possig_196)
)

br_orig <- sprintf("[base %.1f%% / %.1f%%]", base_rates[["neg10s"]], base_rates[["pos10s"]])
br_196  <- sprintf("[base %.1f%% / %.1f%%]", base_rates[["neg10s_196"]], base_rates[["pos10s_196"]])
br_iv   <- sprintf("[base %.1f%% / %.1f%%]", base_rates[["neg10s_iv_196"]], base_rates[["pos10s_iv_196"]])
br_sig  <- sprintf("[base %.1f%% / %.1f%%]", base_rates[["negsig_196"]], base_rates[["possig_196"]])

spec_order_c <- tribble(
  ~check_id,                  ~short_label,
  "B0",                       paste("Baseline Table 1 (|z|>1.645, i.mdegree, CR1)", br_orig),
  "S1a",                      paste("S1a: Unadjusted bivariate (G=71, CR1)", br_orig),
  "S2a",                      paste("S2a: Discipline shares, all 71 teams (CR1)", br_orig),
  "S3b_CR2_base67",           paste("S3b: Baseline G=67, team CR2 (Satterthwaite)", br_orig),
  "S3b_CR2_S2a",              paste("S3b: Disc. shares G=71, team CR2", br_orig),
  "S10b_z196_base",           paste("S10b: Two-tailed |z|>1.96, orig. cuts (CR1)", br_196),
  "S10c_ivcut_base",          paste("S10c: Within-IV team-wt 10%/90% + |z|>1.96 (i.mdegree)", br_iv),
  "S12_clean_tails",          paste("S12: Joint clean (within-IV team-wt + S2a + CR2)", br_iv),
  "S10d_signed_S2a",          paste("S10d: All signed sig. |z|>1.96 (no 10% cut, S2a)", br_sig),
  "S8a_g3rest_S2a_CR2",       paste("S8a: Group 3 vs Rest on orig. neg10s/pos10s (S2a, CR2)", br_orig),
  "S12_g3rest_neg10s_iv_196", paste("S12: Group 3 vs Rest on team-wt IV tails (S2a, CR2)", br_iv),
  "S12_g3rest_pos10s_iv_196", paste("S12: Group 3 vs Rest on team-wt IV tails (S2a, CR2)", br_iv)
)

c_levels <- rev(unique(spec_order_c$short_label))

df_pc <- plot_base %>%
  filter(table1_col %in% c(6, 9)) %>%
  inner_join(spec_order_c, by = "check_id") %>%
  mutate(
    short_label = factor(short_label, levels = c_levels),
    tail_label  = ifelse(table1_col == 6,
                         "Negative-Tail / Negative-Sig. Contrasts (Col 6)",
                         "Positive-Tail / Positive-Sig. Contrasts (Col 9)"),
    est_pp = 100 * estimate,
    lo_pp  = 100 * ci_low,
    hi_pp  = 100 * ci_high
  )

pal_sig <- c("p < 0.05" = "#1B5E7A", "0.05 <= p < 0.10" = "#D97706", "p >= 0.10" = "#7A828E")

base_theme <- theme_minimal(base_size = 9.2) +
  theme(
    plot.background    = element_rect(fill = "#FCFBF8", color = NA),
    panel.background   = element_rect(fill = "#FCFBF8", color = NA),
    panel.grid.major.y = element_line(color = "#EFECE4", linewidth = 0.35),
    panel.grid.major.x = element_line(color = "#E8E4DA", linewidth = 0.35),
    panel.grid.minor   = element_blank(),
    axis.text.y        = element_text(size = 8.0, color = "#2C2A29"),
    axis.text.x        = element_text(size = 8.0, color = "#4A4744"),
    axis.title.x       = element_text(size = 8.6, color = "#2C2A29", margin = margin(t = 5)),
    plot.title         = element_text(size = 10.2, face = "bold", color = "#1F1D1B"),
    plot.subtitle      = element_text(size = 8.1, color = "#5A5550", margin = margin(b = 5)),
    strip.text         = element_text(size = 8.3, face = "bold", color = "#3D3A37"),
    legend.title       = element_text(size = 8.5, face = "bold"),
    legend.text        = element_text(size = 8.2)
  )

pA <- ggplot(df_pa, aes(x = std_effect, y = short_label, color = sig_cat)) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "#3D3A37", linewidth = 0.45) +
  geom_vline(xintercept = df_pa$std_effect[df_pa$check_id == "B0"],
             linetype = "dotted", color = "#1B5E7A", alpha = 0.55, linewidth = 0.45) +
  geom_errorbar(aes(xmin = std_ci_low, xmax = std_ci_high), orientation = "y", width = 0.28, linewidth = 0.55) +
  geom_point(size = 2.1) +
  facet_grid(panel_grp ~ ., scales = "free_y", space = "free_y") +
  scale_color_manual(values = pal_sig, name = "Two-tailed significance:", drop = FALSE) +
  labs(
    title    = "A. Co-Primary Headline: Group Contrasts on AME (Col 3)",
    subtitle = "Effect / 71-team outcome SD & 95% CI (*S6a/S6b have narrower outcome SDs)",
    x        = "Standardized difference (SD of 71-team outcome)",
    y        = NULL
  ) +
  base_theme + theme(legend.position = "none")

pB <- ggplot(df_pb, aes(x = std_effect, y = short_label, color = sig_cat)) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "#3D3A37", linewidth = 0.45) +
  geom_vline(xintercept = df_pb$std_effect[df_pb$check_id == "B0"],
             linetype = "dotted", color = "#D97706", alpha = 0.6, linewidth = 0.45) +
  geom_errorbar(aes(xmin = std_ci_low, xmax = std_ci_high), orientation = "y", width = 0.28, linewidth = 0.55) +
  geom_point(size = 2.1) +
  scale_color_manual(values = pal_sig, name = "Two-tailed significance:", drop = FALSE) +
  labs(
    title    = "B. Co-Primary Continuous: Mean Sentiment (proindex, Col 1)",
    subtitle = "Standardized beta (SD outcome per 1-SD team ideology) & 95% CI",
    x        = "Standardized slope (SD of 71-team outcome per 1-SD ideology)",
    y        = NULL
  ) +
  base_theme + theme(legend.position = "none")

pC <- ggplot(df_pc, aes(x = est_pp, y = short_label, color = sig_cat)) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "#3D3A37", linewidth = 0.45) +
  geom_errorbar(aes(xmin = lo_pp, xmax = hi_pp), orientation = "y", width = 0.28, linewidth = 0.55) +
  geom_point(size = 2.1) +
  facet_wrap(~ tail_label, scales = "free_x") +
  scale_color_manual(values = pal_sig, name = "Two-tailed significance:", drop = FALSE) +
  labs(
    title    = "C. Secondary Tail & Signed-Significance Contrasts in Percentage Points (Cols 6 & 9)",
    subtitle = "Brackets show equal-team base rates [Neg / Pos]; top 9 rows = Pro − Anti, bottom 2 rows = Group 3 vs Rest",
    x        = "Difference in share of qualifying models (percentage points)",
    y        = NULL
  ) +
  base_theme + theme(legend.position = "bottom")

fig_combined <- ((pA | pB) / pC) +
  plot_layout(heights = c(1.95, 1.05)) +
  plot_annotation(
    title    = "Robustness of Ideological Bias Estimates in Borjas & Breznau (2026)",
    subtitle = "Multi-model aligned pre-specified audit (N = 1,253 models, G = 71 teams). Dotted lines = published baseline; CR1 & CR2 CIs labeled per row.",
    caption  = sprintf("Source: Clean-start reproduction of data/df.dta (Borjas & Breznau 2026, Science Advances 12(1), eadz7173). Raw AME rows use one fixed 71-team SD (%.4f); S6a/S6b use their own 71-team SDs.", ref_sd_y$ame),
    theme    = theme(
      plot.background = element_rect(fill = "#FCFBF8", color = NA),
      plot.title      = element_text(size = 13, face = "bold", color = "#1F1D1B"),
      plot.subtitle   = element_text(size = 9.2, color = "#5A5550"),
      plot.caption    = element_text(size = 7.7, color = "#6E6862")
    )
  )

ggsave("robustness.png", fig_combined, width = 15.6, height = 13.0, dpi = 300, bg = "#FCFBF8")
cat("✓ Saved robustness.png\n")

# ==============================================================================
# 7. CONCISE VERIFICATION SUMMARY
# ==============================================================================
cat("\n=== FIXED TEAM-WEIGHTED S10c, S12 TAILS & GROUP 3 VS REST LADDER ===\n")
rob_df %>%
  filter(check_id %in% c("S10c_ivcut_base", "S10c_ivcut_S2a", "S12_clean_tails",
                         "S10_g3rest_orig", "S10_g3rest_z196", "S10_g3rest_ivmod",
                         "S10_g3rest_ivteam", "S10_g3rest_negsig",
                         "S12_g3rest_neg10s_iv_196", "S12_g3rest_pos10s_iv_196")) %>%
  select(check_id, table1_col, outcome, ideology_term, estimate, se, df, p_value, notes) %>%
  mutate(across(c(estimate, se, df, p_value), ~ round(.x, 4))) %>%
  print(n = 30, width = 160)

cat("\n=== TEAM-33 & COMPLETE-68 FAIRNESS CHECKS (S2a CR2) + FIXED S9c DYADS ===\n")
rob_df %>%
  filter(check_id %in% c("S3b_CR2_S2a", "S2a_drop33_CR2", "S2a_comp68_CR2", "S2a_drop3342_CR2",
                         "S9a_dyad_archived", "S9b_dyad_min_all71", "S9c_dyad_min_obs70",
                         "S9c_dyad_obs_cov70", "S9d_dyad_tmcov_all71", "S9e_dyad_complete68")) %>%
  filter(table1_col %in% c(1, 3)) %>%
  select(check_id, table1_col, ideology_term, est_unit, n_obs_used, n_teams, estimate, se, p_value, se_type) %>%
  mutate(across(c(estimate, se, p_value), ~ round(.x, 4))) %>%
  print(n = 30, width = 160)
