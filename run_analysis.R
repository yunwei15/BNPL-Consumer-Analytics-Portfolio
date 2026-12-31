# Run the statistical analysis in analysis.qmd without requiring a PDF/LaTeX renderer.
# Run from the repository root: Rscript run_analysis.R
# Some Windows shells launch R with an unsupported C.UTF-8 locale.
if (.Platform$OS.type == "windows" && !l10n_info()[["UTF-8"]]) {
  Sys.setlocale("LC_CTYPE", "English_United States.utf8")
  Sys.setlocale("LC_COLLATE", "English_United States.utf8")
}

if (!file.exists("analysis.qmd") || !file.exists("data/public2025.csv")) {
  stop("Run this script from the repository root with the bundled dataset.")
}
dir.create("results", showWarnings = FALSE)
required <- c("tidyverse","ggplot2","corrplot","caret","pROC","PRROC","glmnet","broom","dplyr","rpart","ranger","knitr")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install required packages: ", paste(missing, collapse=", "))
# Evaluate the actual report chunks in order, rather than maintaining a second model implementation.
lines <- readLines("analysis.qmd", encoding="UTF-8", warn=FALSE)
in_chunk <- FALSE
chunks <- list()
current <- character()
for (line in lines) {
  if (!in_chunk && grepl("^\\s*```\\{r([ ,}]|$)", line)) {
    in_chunk <- TRUE
    current <- character()
  } else if (in_chunk && grepl("^\\s*```\\s*$", line)) {
    chunks[[length(chunks)+1L]] <- current
    in_chunk <- FALSE
  } else if (in_chunk) {
    current <- c(current, line)
  }
}
if (in_chunk || !length(chunks)) stop("Could not read report chunks.")
run_env <- new.env(parent=globalenv())
grDevices::pdf(tempfile(fileext=".pdf"))
for (i in seq_along(chunks)) {
  cat(sprintf("Running report chunk %d/%d\n", i, length(chunks)))
  flush.console()
  tryCatch(eval(parse(text=chunks[[i]], encoding="UTF-8"), envir=run_env),
           error=function(e) stop("Chunk ",i,": ",conditionMessage(e), call.=FALSE))
}
grDevices::dev.off()
# Save compact, aggregate results only; no respondent-level predictions.
with(run_env, {
  write.csv(test_youden_comparison, "results/test_metrics.csv", row.names=FALSE)
  write.csv(threshold_summary, "results/thresholds.csv", row.names=FALSE)
  write.csv(lasso_feature_summary, "results/lasso_feature_summary.csv", row.names=FALSE)
  write.csv(lasso_selected, "results/lasso_coefficients.csv", row.names=FALSE)
  write.csv(logistic_coef_original, "results/logistic_coefficients.csv", row.names=FALSE)
  write.csv(logistic_cv_details, "results/logistic_cv_diagnostics.csv", row.names=FALSE)
  write.csv(grid, "results/random_forest_tuning.csv", row.names=FALSE)
  write.csv(imp_rf_df, "results/random_forest_importance.csv", row.names=FALSE)
  write.csv(data.frame(Source_Rows=nrow(data), Source_Columns=ncol(data), Train=nrow(train_data), Test=nrow(test_data),
                       Predictors=ncol(train_data)-1, Linear_Predictors=ncol(train_logistic)-1,
                       Positive_Train=sum(train_data$BNPL1=="Yes"), Positive_Test=sum(test_data$BNPL1=="Yes")),
            "results/data_summary.csv", row.names=FALSE)
  roc_plot <- ggroc(test_roc_models, legacy.axes=TRUE, linewidth=1) +
    geom_abline(slope=1, intercept=0, linetype="dashed", color="gray60") +
    scale_color_manual(values=model_colors, breaks=names(test_prob_list), labels=roc_labels) +
    coord_equal() + labs(title="ROC Curve", x="False Positive Rate", y="True Positive Rate", color=NULL) + plot_theme
  pr_plot <- ggplot(test_pr_data, aes(Recall, Precision, color=Model)) +
    geom_path(linewidth=1) + geom_hline(yintercept=mean(y_test==1),linetype="dashed",color="gray60") +
    scale_color_manual(values=model_colors,breaks=names(test_prob_list),labels=pr_labels) +
    coord_equal(xlim=c(0,1),ylim=c(0,1)) + labs(title="Precision-Recall Curve",x="Recall",y="Precision",color=NULL) + plot_theme
  ggsave("results/roc_curve.png",roc_plot,width=6,height=6,dpi=180,bg="white")
  ggsave("results/precision_recall_curve.png",pr_plot,width=6,height=6,dpi=180,bg="white")
  ggsave("results/random_forest_importance.png",
         ggplot(imp_rf_df,aes(reorder(variable,importance),importance))+geom_col(fill="firebrick")+coord_flip()+
         labs(x=NULL,y="Permutation importance",title="Random Forest: Top 10 Predictors")+theme_minimal(base_size=12),
         width=7,height=4.5,dpi=180,bg="white")
})
writeLines(capture.output(sessionInfo()), "results/session-info.txt")
cat("ALL REPORT CHUNKS COMPLETED\n")
