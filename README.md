# Predicting Buy Now, Pay Later Usage: A Comparative Statistical Learning Study

**Consumer finance · Customer analytics · Business decision support · Statistical learning**

This project uses the Federal Reserve's 2025 Survey of Household Economics and Decisionmaking (SHED) to understand consumer adoption of Buy Now, Pay Later (BNPL), identify financial-behavior differences across consumer groups, and compare interpretable predictive models.

[Research report](report/final-research-report.pdf) | [Consumer insights](#2-consumer-insights) | [Model results](#4-model-evaluation-and-business-trade-offs) | [Run the analysis](#run-the-analysis)

## 1. Business Problem

BNPL allows consumers to spread purchase payments over time. For consumer-finance providers and e-commerce businesses, understanding how customers use this payment option can inform product research, customer education, payment-experience design and consumer-protection monitoring.

The analysis answers three questions:

| Business question | Analytical approach |
| --- | --- |
| Who reports using BNPL? | Consumer segmentation and descriptive usage rates |
| Which characteristics explain differences in usage? | Association analysis and interpretable regression |
| Which model offers a useful balance of accuracy and simplicity? | Holdout comparison and classification-threshold analysis |

The study estimates associations with **reported past-year usage**, not new purchases, future demand, creditworthiness or an individual consumer's eligibility.

### Dataset and KPI definition

| Data characteristic | Value |
| --- | ---: |
| SHED 2025 public respondents | 12,934 |
| Original survey variables | 815 |
| Training / test records | 10,347 / 2,587 |
| Final original predictors | 143 |
| Overall BNPL usage rate in training | 15.5% |

The response is `BNPL1` (Yes/No). The descriptive KPI is the number of respondents reporting BNPL use divided by the number of respondents in the relevant consumer group. All rates are unweighted survey estimates, not market-wide adoption or checkout conversion.

## 2. Consumer Insights

### Consumer group comparisons

The training sample has an overall usage rate of approximately **15.5%**. Financial behavior and liquidity show substantial differences in observed BNPL usage:

| Consumer characteristic | Group comparison | Usage rate |
| --- | --- | --- |
| Increased borrowing due to rising prices | Yes (n=1,549) vs No (n=8,798) | **37.7%&nbsp;vs&nbsp;11.6%** |
| Emergency expense cash-equivalent payment | No (n=3,606) vs Yes (n=6,741) | **28.0%&nbsp;vs&nbsp;8.8%** |
| Financial well-being | Difficult to get by (n=856) vs Living comfortably (n=3,575) | **28.0%&nbsp;vs&nbsp;6.4%** |
| Payday loan usage | Yes (n=401) vs No (n=9,946) | **56.6%&nbsp;vs&nbsp;13.8%** |

![Observed consumer segment usage rates](results/consumer_segments.png)

The payday-loan subgroup has high reported usage but a relatively small sample. The comparison helps identify possible consumer-support and affordability research questions; these characteristics should not be used to target financially vulnerable individuals.

[Full segment rates and counts](results/consumer_segment_rates.csv)

### Drivers of usage

The strongest marginal categorical associations are increased borrowing (Cramer's V = 0.258), emergency expense payment (0.252), and credit approval confidence (0.247). Younger age is modestly associated with greater reported usage (Pearson correlation approximately -0.16).

Logistic regression further examines conditional relationships, holding the other included predictors constant:

| Financial behavior | Estimated odds ratio |
| --- | ---: |
| Applied for credit in the past 12 months | 1.79 |
| Increased borrowing due to rising prices | 1.60 |
| Reported payday loan use | 1.90 |
| Would pay a $400 emergency expense using a card repaid in full | 0.74 |

These odds ratios are conditional associations, not causal effects or percentage-point increases in probability. Financial pressure and limited liquidity appear relevant to understanding usage, so product research should consider consumer outcomes as well as adoption.

## 3. Analytical Workflow

![Statistical learning workflow](report/workflow.svg)

| Step | Method |
| --- | --- |
| Data preparation | Stratified 80/20 split; training-derived missingness, constant/duplicate and correlation screening |
| Exploratory analysis | Group rates, sample sizes, Pearson correlation and Cramer's V |
| Feature preparation | 143 original predictors; regression one-hot encoding, training-only standardization, QR rank checks (312 columns) |
| Model comparison | Logistic regression, LASSO, classification tree and random forest |
| Model selection | Stratified 10-fold training CV for the regression/tree models; random forest out-of-bag tuning |
| Threshold selection | Youden's index on training out-of-fold or out-of-bag predictions |
| Final evaluation | Same 2,587-record held-out set for all four models |

The statistical models reflect the limitations of the available data. No holdout outcomes are used to choose model thresholds. Full-training preprocessing is not repeated within each CV fold, which is a limitation of the original methodology.

## 4. Model Evaluation and Business Trade-offs

A majority-class prediction would achieve approximately 84.5% accuracy while identifying no BNPL users. ROC-AUC and PR-AUC evaluate ranking ability; precision, recall and balanced accuracy help quantify the trade-off between identifying users and incorrect positive classifications.

### Common held-out comparison

| Model | ROC-AUC | PR-AUC | Precision | Recall | Balanced accuracy |
| --- | ---: | ---: | ---: | ---: | ---: |
| Logistic regression | 0.7780 | 0.4076 | 30.1% | **73.1%** | 0.7100 |
| LASSO logistic | 0.7756 | 0.4000 | 31.8% | 71.1% | **0.7154** |
| Classification tree | 0.6262 | 0.2853 | 35.9% | 35.2% | 0.6182 |
| Random forest | **0.7817** | **0.4209** | 31.2% | 71.1% | 0.7115 |

![ROC curve](results/roc_curve.png)

![Precision-recall curve](results/precision_recall_curve.png)

Random forest has the best recorded ranking performance and lowest log loss (0.3620). Its advantage over LASSO is small; the study does not establish statistically significant superiority.

### Threshold selection and decision cost

There are 401 reported BNPL users and 2,186 non-users in the test set. Using the original training-selected model-specific thresholds gives the following confusion counts:

| Model | Threshold | Classified as users | Correctly identified | False positives | Missed users |
| --- | ---: | ---: | ---: | ---: | ---: |
| Logistic | 0.1274 | 972 | 293 | 679 | 108 |
| LASSO | 0.1547 | 897 | 285 | 612 | 116 |
| Decision tree | 0.1320 | 393 | 141 | 252 | 260 |
| Random forest | 0.1899 | 914 | 285 | 629 | 116 |

LASSO identifies the same 285 observed users as random forest, with **17 fewer false positives**. However, 612 of its 897 positive classifications are incorrect. Consequently, a recall-oriented threshold may be useful for aggregate model evaluation, but is unsuitable as a standalone individual decision rule. A real operational threshold would need a legitimate decision objective, prospectively validated labels, explicit costs, and fairness safeguards.

[Threshold trade-off table](results/threshold_tradeoff.csv)

### Model recommendation

**LASSO logistic regression** is the preferred analytical model for this study: it reduces 312 encoded predictors to 33 active columns (89.4% fewer), retains comparable discrimination, and achieves the highest balanced accuracy. Random forest is a useful comparison when ranking performance or probability estimation is the primary objective.

## 5. Business Implications

| Insight | Potential business application | Evidence needed before acting |
| --- | --- | --- |
| Usage differs across financial-behavior groups | Conduct aggregate customer research; investigate affordability and payment education needs | Representative weighted or transactional data, consumer feedback |
| Different indicators contain overlapping information | Build a simpler, explainable monitoring dashboard or research model | Model calibration, out-of-sample stability, separate fairness review |
| Capturing more users increases false positives | Define the cost of incorrect classifications before selecting analytical thresholds | Prospective outcomes and validated decision-specific cost assumptions |

For a real e-commerce or financial-service implementation, monitor appropriate KPIs such as checkout payment adoption, completed transactions, repeat behavior, repayment outcomes and complaints. Any change to product presentation or decision rules would require controlled evaluation, suitability and fairness safeguards. The present survey does **not** measure checkout conversion, GMV, repayment default, or causal business uplift.

<a id="run-the-analysis"></a>

## 6. Reproduce the Analysis

The repository includes the complete public-use SHED CSV and survey codebook. No separate data download is required. Install R (tested with R 4.5.1) and run from the repository root:

```bash
git clone https://github.com/yunwei15/BNPL-Consumer-Analytics-Portfolio.git
cd BNPL-Consumer-Analytics-Portfolio
Rscript install_dependencies.R
Rscript run_analysis.R
Rscript consumer_insights.R
```

- `run_analysis.R` executes all original Quarto report chunks and exports model metrics, coefficients, diagnostic tables and figures.
- `consumer_insights.R` reuses the exact original training preprocessing and produces aggregate consumer-segment rates, a descriptive chart and threshold confusion counts.
- To render the original research analysis, install Quarto and run `quarto render analysis.qmd --to html` (or `--to pdf` with a TeX distribution).

| Verification | Outcome |
| --- | --- |
| Full final R/Quarto workflow | 53/53 code chunks passed |
| Report model metrics | 44/44 reproduced to four decimal places |
| Consumer segment export | 10,347 training records; 1,603 users |
| Threshold counts | Verified against 2,587 held-out records |

The original report PDF is unchanged. Refer to [verification.json](verification.json) and [R session information](results/session-info.txt) for the full reproduction record.

## 7. Repository Structure

| Path | Contents |
| --- | --- |
| [analysis.qmd](analysis.qmd) | Original complete statistical analysis |
| [run_analysis.R](run_analysis.R) | Model analysis entry point |
| [consumer_insights.R](consumer_insights.R) | Reproducible aggregate business analysis |
| [data/](data/) | 2025 SHED public-use dataset and codebook |
| [results/](results/) | Segment rates, model metrics, coefficients, plots and diagnostics |
| [report/](report/) | Final 23-page report, reported metrics and workflow diagram |

## 8. Limitations

- Cross-sectional survey associations cannot establish causality or forecast future usage.
- Unweighted survey results are not nationally representative estimates. Missingness and complete-case feature screening can omit useful information.
- Preprocessing is derived from the complete training set rather than repeated inside each CV fold; only one holdout split is examined.
- Financial-behavior and demographic differences are descriptive research findings. They must not be converted directly into individual targeting, credit screening, eligibility or lending decisions.
- Future research should use fold-specific preprocessing, independent or longitudinal validation, model calibration and responsible assessment of consumer outcomes.

[Final research report](report/final-research-report.pdf)
