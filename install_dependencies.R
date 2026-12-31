# Install packages used by the final R/Quarto analysis.
packages <- c("tidyverse", "ggplot2", "corrplot", "caret", "pROC", "PRROC", "glmnet",
              "broom", "dplyr", "rpart", "ranger", "knitr", "rmarkdown")
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly=TRUE)]
if (length(missing)) install.packages(missing, repos="https://cloud.r-project.org")
if (any(!vapply(packages, requireNamespace, logical(1), quietly=TRUE))) stop("Missing required packages")
