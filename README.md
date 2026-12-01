# Working with AI — ReproHack Münster

Materials for the **Working with AI** session at [ReproHack Münster](https://indico.uni-muenster.de/e/reprohack) (Wednesday 2 December 2026, 11:30–12:30 CET), focused on analytical robustness, multi-model coding workflows, disclosures, and taking responsibility.

- **Live page:** https://lukaswallrich.github.io/ai-repro-hack/
- **Slides:** https://lukaswallrich.github.io/ai-repro-hack/slides/
- **Worked agent reports (compared):** https://lukaswallrich.github.io/ai-repro-hack/reports/ — includes the September 2026 single-agent runs (Cases A–C) and the December 2026 multi-model aligned run on Case C ([report](reports/ideology-multimodel/report.html) and [alignment log](reports/ideology-multimodel/alignment_log.html)).

## Event and tools

- [ReproHack Münster schedule](https://indico.uni-muenster.de/e/reprohack) and [*Replication Research*](https://www.replicationresearch.org).
- [FORRT Replication Handbook](https://forrt.org/replication-handbook/): [choosing a study](https://forrt.org/replication-handbook/choosing_study.html) and [executing reproductions](https://forrt.org/replication-handbook/execution_reproductions.html).
- **ReproAI (Münster event workflow):** Luke Röseler's local Claude Code + uniGPT (`DeepSeek-V4-Flash`, `REPRO_STANDARDS.md v1`) workflow used to generate the event's computational starting reports and final report-to-results checks. Separate from Xu & Yang's public author-facing package-prep plugin, [ReproAI Prep](https://reproai.org) ([GitHub](https://github.com/reproai/reproai)).
- [T3 Code](https://t3.codes) — open-source desktop/web workspace for running multiple coding agents and models side by side.
- [uniGPT](https://gpt.uni-muenster.de/docs/faq/) — University of Münster institutional AI service (including DeepSeek V4 Flash).
- [Self-paced AI email course for researchers](https://lukaswallrich.github.io/llm_email_course/all_emails/) (Lukas Wallrich).

## Substantive reading

- **Xu & Yang (2026).** *Scaling Reproducibility: An AI-Assisted Workflow for Large-Scale Replication and Reanalysis.* [arXiv:2602.16733](https://arxiv.org/abs/2602.16733)
- **Inbar & Tannenbaum (2026).** *Automating Reproducibility Checks Using Large Language Models.* PsyArXiv, [doi:10.31234/osf.io/wf5bv_v1](https://doi.org/10.31234/osf.io/wf5bv_v1)
- **Kohler, Zollikofer, Einsiedler, Hoyle, & Ash (2026).** *Read the Paper, Write the Code: Agentic Reproduction of Social-Science Results.* [arXiv:2604.21965](https://arxiv.org/abs/2604.21965)
- **Brodeur et al. (2026).** *AI-assisted teams outperform AI-led teams but not human-only teams in assessing research reproducibility in quantitative social science.* *PNAS*, 123(22), [doi:10.1073/pnas.2524747123](https://doi.org/10.1073/pnas.2524747123)
- **Bertran, Fogliato, & Wu (2026).** *Many AI analysts, one dataset: Navigating the agentic data science multiverse.* *PNAS*, 123(29), e2606495123, [doi:10.1073/pnas.2606495123](https://doi.org/10.1073/pnas.2606495123)
- **Nguyen et al. (2026).** *ReplicatorBench: Benchmarking LLM Agents for Replicability in Social and Behavioral Sciences.* [arXiv:2602.11354](https://arxiv.org/abs/2602.11354) ([code](https://github.com/CenterForOpenScience/llm-benchmarking))
- **Litvak (2026).** *AI Peer Review Benchmark* (100 planted errors; single-model vs. pooled review). [GitHub](https://github.com/Dawes-Institute/ai-peer-review-benchmark)
- **Epskamp (2026).** *The Quantitative Psychologist Is Dead, Long Live the Quantitative Psychologist.* PsyArXiv, [osf.io/preprints/psyarxiv/8yxwb_v1](https://osf.io/preprints/psyarxiv/8yxwb_v1)
- **Case C debate:** Borjas & Breznau (2026, *Science Advances*, [doi:10.1126/sciadv.adz7173](https://doi.org/10.1126/sciadv.adz7173)), Auspurg & Brüderl ([MetaArXiv](https://doi.org/10.31222/osf.io/4sepa_v1) / [I4R DP 303](https://www.econstor.eu/bitstream/10419/341575/1/I4R-DP303.pdf)), and Borjas & Breznau's reply ([MetaArXiv](https://doi.org/10.31222/osf.io/rhvqk_v2) / [I4R DP 304](https://www.econstor.eu/bitstream/10419/341576/1/I4R-DP304.pdf)).
- **PaperRobust (Ma et al., 2026) & Multiverse Analysis in the Age of LLMs (Kropff, van Beek, & Verheyen, 2026):** Abstracts listed in the [FORRT AI in Metascience programme](https://forrt.org/ai-metascience/).

## Background

Adapted from the September 2026 FORRT AI in Metascience hands-on session (`lukaswallrich.github.io/ai-metascience-hands-on/`). The teaching cases in `cases/` are illustrative examples, not ReproHack target studies.
