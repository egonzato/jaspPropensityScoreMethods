# Variance ratios are numeric, including when a binary covariate has a blank cell.
.addBalanceRows <- function(table, data) {
  for (column in names(data)) {
    type <- if (column == "Var. Ratio") "number" else NULL
    table$addColumnInfo(name = column, type = type, format = "")
  }
  table$addRows(data)
}

# covariate balance before matching
.createSummaryTableBefore=function(jaspResults, matched, options) {
  summary=summary(matched)
  sumall=summary$sum.all
  # Prepare data
  df=as.data.frame(sumall)
  df$Covariate=rownames(sumall)
  df=df[, c("Covariate", colnames(sumall))]
  df=df[, -8]
  # Auto table from data.frame
  table=createJaspTable(title = gettext("Covariate balance before matching"))
  table$info=gettext("Means of each confounder in the treated and untreated groups in the original dataset, with the standardized mean difference, variance ratio and empirical cumulative distribution function (eCDF) statistics. Large differences indicate imbalance between the groups.")
  table$dependOn(c("method_dropdown", "treatment", "confounders","customFormula","caliper","caliperEnabled",
                   "distance_dropdown","ratio", "replacement", "distance"))
  table$setExpectedSize(nrow(df), length(colnames(df)))
  .addBalanceRows(table, df)
  jaspResults[["balanceTableBefore"]]=table
}
# covariate balance after matching
.createSummaryTableAfter=function(jaspResults, matched, options) {
  summary=summary(matched)
  summatch=summary$sum.matched
  # Prepare data
  df=as.data.frame(summatch)
  df$Covariate=rownames(summatch)
  df=df[, c("Covariate", colnames(summatch))]
  # Auto table from data.frame
  table=createJaspTable(title = gettext("Covariate balance after matching"))
  table$info=gettext("The same balance statistics as before matching, computed on the matched dataset. Standardized mean differences close to 0 (commonly below 0.1 in absolute value) indicate good balance.")
  table$dependOn(c("method_dropdown", "treatment", "confounders","customFormula","caliper","caliperEnabled",
                 "distance_dropdown","ratio", "replacement", "distance"))
  table$setExpectedSize(nrow(df), length(colnames(df)))
  .addBalanceRows(table, df)
  jaspResults[["balanceTableAfter"]]=table
}
# sample size table
.createSampleSizeTable=function(jaspResults, matched, options) {
  summary=summary(matched)
  sumnn=summary$nn
  # Prepare data
  df=as.data.frame(sumnn)
  df$Sample=rownames(sumnn)
  df=df[, c("Sample", colnames(sumnn))]
  # Auto table from data.frame
  table=createJaspTable(title = gettext("Sample sizes"))
  table$info=gettext("Number of treated and untreated units in the original data, the number matched (also as effective sample size, ESS), and the number left unmatched or discarded.")
  table$dependOn(c("method_dropdown", "treatment", "confounders","customFormula","caliper","caliperEnabled",
                   "distance_dropdown","ratio", "replacement", "distance"))
  table$setExpectedSize(nrow(df), length(colnames(df)))
  # Add all data
  table$addRows(df)
  jaspResults[["SampleSizes"]]=table
}
# love plot
.createLovePlot=function(jaspResults,matched,options){
  # plot
  loveplotmatched=cobalt::love.plot(matched)+
    ggplot2::theme_bw()+
    ggplot2::scale_color_manual(values = c(options$untreatedColor,options$treatedColor))+
    ggplot2::geom_vline(xintercept = c(-0.1,+0.1),lty=2,col='black')+
    ggplot2::theme(legend.position = 'bottom')
  # create jasp graph
  lovePlot=createJaspPlot(title = gettext("Love Plot"), width = 400, height = 500)
  lovePlot$dependOn(c("method_dropdown","treatment","confounders","customFormula","caliper","caliperEnabled",
                         "distance_dropdown","ratio","replacement"))
  lovePlot$info=gettext("Standardized mean differences of each confounder before and after matching. The dashed lines mark the commonly used balance threshold of 0.1.")
  jaspResults[["lovePlot"]]=lovePlot
  lovePlot$plotObject=loveplotmatched
}
# densities
.createDensities=function(jaspResults,dataset,matched,options){

  # helper to extract legend
  get_legend=function(myggplot) {
    tmp=ggplot2::ggplot_gtable(ggplot2::ggplot_build(myggplot))
    leg=which(sapply(tmp$grobs, function(x) x$name) == "guide-box")
    tmp$grobs[[leg]]
  }

  # define covariates
  treat = as.character(matched$formula[[2]])
  covariates = all.vars(delete.response(terms(matched$formula)))

  # types
  covar_types = sapply(dataset[, covariates, drop = FALSE], function(x) {
    if (is.numeric(x)) "continuous" else "categorical"
  })

  # matched dataset
  matcheddf = match.data(matched)

  gglist = list()
  covs = rep(covariates,2)
  covs_type = rep(covar_types,2)

  # create plots
  for (p in 1:length(rep(covariates,2))) {

    if (p <= length(covariates)){
      df = dataset
    } else {
      df = matcheddf
    }



    if (covs_type[p] == 'continuous') {

      gglist[[p]] = ggplot2::ggplot(df,
                                    aes(x=.data[[covs[p]]],
                                        group=factor(.data[[treat]]),
                                        fill=factor(.data[[treat]]),
                                        color=factor(.data[[treat]])))+
        ggplot2::geom_density(alpha=options$opacity)+
        ggplot2::scale_fill_manual(values = c(options$untreatedColor,options$treatedColor),
                                   labels = c("Untreated", "Treated"),
                                   guide = ggplot2::guide_legend(nrow=1,byrow=T))+
        ggplot2::scale_color_manual(values = c(options$untreatedColor,options$treatedColor))+
        ggplot2::guides(alpha='none',col='none')+
        ggplot2::labs(fill="Treatment")+
        ggplot2::theme_bw()

    } else {

      gglist[[p]] = ggplot2::ggplot(df,
                                    aes(x=.data[[covs[p]]],
                                        group=factor(.data[[treat]]),
                                        fill=factor(.data[[treat]]),
                                        color=factor(.data[[treat]])))+
        ggplot2::geom_bar(position='dodge',alpha=options$opacity)+
        ggplot2::scale_fill_manual(values = c(options$untreatedColor,options$treatedColor),
                                   labels = c("Untreated", "Treated"),
                                   guide = ggplot2::guide_legend(nrow=1,byrow=T))+
        ggplot2::scale_color_manual(values = c(options$untreatedColor,options$treatedColor))+
        ggplot2::guides(alpha='none',col='none')+
        ggplot2::labs(fill="Treatment")+
        ggplot2::theme_bw()
    }
  }

  # extract legend from first plot
  legend = get_legend(gglist[[1]])

  # remove legends from all plots
  gglist = lapply(gglist, function(p) p + ggplot2::theme(legend.position="none"))

  # arrange columns
  col_unmatched = gridExtra::arrangeGrob(
    grobs = gglist[1:length(covariates)],
    ncol = 1,
    nrow = length(covar_types),
    top = paste("Original dataset (n=", dim(dataset)[1], ')', sep='')
  )

  col_matched = gridExtra::arrangeGrob(
    grobs = gglist[(length(covariates)+1):length(gglist)],
    ncol = 1,
    nrow = length(covar_types),
    top = paste("Matched dataset (n=", dim(matcheddf)[1], ')', sep='')
  )

  plots = gridExtra::arrangeGrob(col_unmatched, col_matched, ncol = 2)

  densityGrobs = gridExtra::arrangeGrob(
    plots,
    legend,
    ncol = 1,
    heights = c(10,1)
  )

  # create JASP plot
  densityPlot = createJaspPlot(title = gettext("Density Plot"), width = 400, height = 500)

  densityPlot$dependOn(c("method_dropdown","treatment","confounders","caliper","caliperEnabled",
    "distance_dropdown","ratio","replacement","opacity","customFormula",
    "untreatedColor","treatedColor"))

  densityPlot$info = gettext("Distribution of each confounder in the treated and untreated groups, in the original dataset (left) and in the matched dataset (right).")

  jaspResults[["densityPlot"]] = densityPlot
  densityPlot$plotObject = densityGrobs
}
# save matched dataset (all columns)
.saveMatchedDataset=function(jaspResults, dataset, matched, options) {
  # drop a notice left over from an earlier failed export
  jaspResults[["saveDatasetNotice"]] = NULL
  if (nchar(options$saveDatasetPath) == 0)
    return()

  # read every column, with the same listwise deletion as the analysis
  vars = all.vars(matched$formula)
  full = .readDataSetToEnd(all.columns = TRUE, exclude.na.listwise = vars)

  if (nrow(full) != nrow(dataset)) {
    .saveDatasetNotice(jaspResults, gettext("Could not save the dataset: the row counts do not match."))
    return()
  }

  # attach matching information (aligned with the rows passed to matchit)
  full$weights = matched$weights
  if (!is.null(matched$subclass)) full$subclass = matched$subclass
  if (!is.null(matched$distance)) full$distance = matched$distance

  # keep matched rows only, as match.data() does
  full = full[matched$weights > 0, , drop = FALSE]

  colnames(full) = jaspBase::decodeColNames(colnames(full))

  res=tryCatch(
    utils::write.csv(full, file = options$saveDatasetPath, row.names = FALSE),
    error = function(e) e
  )

  if (inherits(res, "error"))
    .saveDatasetNotice(jaspResults, gettextf("Could not save the dataset: %s", res$message))
}
# report a failed export without discarding the analysis output
.saveDatasetNotice=function(jaspResults, message) {
  notice=createJaspHtml(text = message, elementType = "errorMsg")
  notice$dependOn(c("saveDatasetPath"))
  notice$position=99
  jaspResults[["saveDatasetNotice"]]=notice
}
# matching performer
matching=function(jaspResults,dataset,options){
  if (length(options$treatment) == 0) return()
  hasCustom = !is.null(options$customFormula$model) && nchar(trimws(options$customFormula$model)) > 0
  if (length(options$confounders) == 0 && !hasCustom) return()
  # define formula, with custom override
  if (hasCustom) {
    f = tryCatch(as.formula(options$customFormula$model), error = function(e) e)
    if (inherits(f, "error")) {
      .quitAnalysis(gettextf("Could not parse the custom formula: %s", f$message))
    }
  } else {
    f=as.formula(paste0(options$treatment, "~", paste(options$confounders, collapse=" + ")))
  }
  # treatment must be coded 0/1
  .checkTreatmentCoding(dataset, all.vars(f[[2]])[1])
  #redefine distance to matchit syntax
  distance_lower=dplyr::case_when(stringr::str_to_lower(options$distance_dropdown)=='probability'~'glm',
                                  stringr::str_to_lower(options$distance_dropdown)=='logit'~'logit',
                                  T~'mahalanobis')
  # caliper is only meaningful for nearest neighbour matching
  if (isTRUE(options$caliperEnabled) && stringr::str_to_lower(options$method_dropdown) == "nearest") {
    caliper_null = options$caliper
    if (distance_lower %in% c("glm", "logit")) {
      matching_distance = distance_lower
      mahvars_formula = NULL
    } else {
      # Mahalanobis chosen: estimate a PS (via glm) purely to define the caliper,
      # but perform the actual matching on Mahalanobis distance over the covariates.
      matching_distance = "glm"
      mahvars_formula = f[-2]
    }
  } else {
    caliper_null = NULL
    mahvars_formula = NULL
    matching_distance = distance_lower  # stays "mahalanobis" for plain matching when no caliper is used
  }

  matched = MatchIt::matchit(formula = f,
                             data = dataset,
                             distance = matching_distance,
                             mahvars = mahvars_formula,
                             caliper = caliper_null,
                             ratio = options$ratio,
                             replace = options$replacement,
                             method = str_to_lower(options$method_dropdown))
  #tables
  ## before
  .createSummaryTableBefore(jaspResults, matched, options)
  ## after
  .createSummaryTableAfter(jaspResults, matched, options)
  ## sample sizes
  .createSampleSizeTable(jaspResults, matched, options)
  # density
  .createDensities(jaspResults,dataset,matched,options)
  # love plot
  .createLovePlot(jaspResults,matched,options)
  # save dataset
  .saveMatchedDataset(jaspResults, dataset, matched, options)
}

