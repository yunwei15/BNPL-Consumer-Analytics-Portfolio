# Reproduce aggregate consumer segment insights from the final analysis training split.
# Run from repository root: Rscript consumer_insights.R
if (.Platform$OS.type == "windows" && !l10n_info()[["UTF-8"]]) {
  Sys.setlocale("LC_CTYPE", "English_United States.utf8")
  Sys.setlocale("LC_COLLATE", "English_United States.utf8")
}
if (!file.exists("analysis.qmd")) stop("Run from the repository root.")
# Reuse the actual report preprocessing and EDA rather than creating a new split.
lines <- readLines("analysis.qmd", encoding="UTF-8", warn=FALSE)
chunks <- list(); inside <- FALSE; current <- character()
for (line in lines) {
  if (!inside && grepl("^\\s*```\\{r([ ,}]|$)",line)) {
    inside <- TRUE; current <- character()
  } else if (inside && grepl("^\\s*```\\s*$",line)) {
    chunks[[length(chunks)+1L]] <- current; inside <- FALSE
  } else if (inside) current <- c(current,line)
}
# Stop exactly after the report creates the consistent, grouped EDA frame.
idx <- which(vapply(chunks, function(x) any(grepl("eda_plot_data <- eda_data",x,fixed=TRUE)), logical(1)))
stopifnot(length(idx)==1L)
e <- new.env(parent=globalenv())
grDevices::pdf(tempfile(fileext=".pdf"))
for (i in seq_len(idx)) eval(parse(text=chunks[[i]], encoding="UTF-8"), envir=e)
grDevices::dev.off()
stopifnot(nrow(e$eda_plot_data)==10347, sum(e$eda_plot_data$BNPL1=="Yes")==1603)
library(dplyr)
library(ggplot2)
vars <- c(INF3_d="Increased borrowing",pay_casheqv="Emergency expense payment",A6="Credit approval confidence",
          BK2_c="Payday loan usage",B2="Financial well-being",Age_Group="Age group")
d <- e$eda_plot_data
segments <- bind_rows(lapply(names(vars),function(v) {
  d %>% transmute(Segment=as.character(.data[[v]]), Used=BNPL1=="Yes") %>%
    filter(!is.na(Segment)) %>% group_by(Segment) %>%
    summarise(Count=n(),BNPL_Users=sum(Used),Usage_Rate=mean(Used),.groups="drop") %>%
    mutate(Dimension=unname(vars[v]),Variable=v) %>%
    select(Dimension,Variable,Segment,Count,BNPL_Users,Usage_Rate)
}))
dir.create("results",showWarnings=FALSE)
write.csv(segments,"results/consumer_segment_rates.csv",row.names=FALSE)
baseline <- mean(d$BNPL1=="Yes")
plot_data <- segments %>% filter(Variable %in% c("B2","BK2_c","INF3_d")) %>%
  mutate(Label=paste0(Segment," (n=",format(Count,big.mark=",",trim=TRUE),")"),
         Label=factor(Label,levels=unique(Label)))
p <- ggplot(plot_data,aes(Usage_Rate,reorder(Label,Usage_Rate))) +
  geom_col(fill="#287974",width=.62) +
  geom_vline(xintercept=baseline,linetype="dashed",color="#8b7356",linewidth=.7) +
  geom_text(aes(label=sprintf("%.1f%%",100*Usage_Rate)),hjust=-.12,size=3.4) +
  facet_wrap(~Dimension,ncol=1,scales="free_y") +
  scale_x_continuous(labels=scales::label_percent(accuracy=1),limits=c(0,.66)) +
  labs(title="BNPL usage within financial-behavior segments",subtitle="Unweighted training survey; dashed line = overall usage rate (15.5%)",
       x="Reported BNPL usage in prior year",y=NULL,caption="Descriptive associations, not causal effects or individual credit recommendations.") +
  theme_minimal(base_size=11) + theme(panel.grid.major.y=element_blank(),strip.text=element_text(face="bold"),
    plot.title=element_text(face="bold"),plot.caption=element_text(hjust=0))
ggsave("results/consumer_segments.png",p,width=9,height=7.3,dpi=180,bg="white")
# Reconstruct exact integer held-out confusion counts from the stored metrics and class counts.
m <- read.csv("results/test_metrics.csv")
n <- read.csv("results/data_summary.csv")
m <- m %>% mutate(TP=round(Recall*n$Positive_Test),FN=n$Positive_Test-TP,
   TN=round(Specificity*(n$Test-n$Positive_Test)),FP=n$Test-n$Positive_Test-TN,Flagged=TP+FP)
stopifnot(all(abs(m$TP/(m$TP+m$FP)-m$Precision)<1e-10),all(m$TP+m$FP+m$TN+m$FN==n$Test))
write.csv(m %>% select(Model,Threshold,TP,FP,TN,FN,Flagged,Precision,Recall,Specificity,Balanced_Acc),
          "results/threshold_tradeoff.csv",row.names=FALSE)
print(segments,n=Inf)
print(m %>% select(Model,TP,FP,TN,FN,Flagged))
cat("CONSUMER INSIGHT EXPORTS VERIFIED\n")
