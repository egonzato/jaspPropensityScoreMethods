context("Inverse Probability of Treatment Weighting")

# All tests use the lalonde data (MatchIt package), stored in tests/testthat/lalonde.csv.
# Reference values were cross-checked against weights computed directly from glm()
# and against cobalt::bal.tab().

.defaultOptions <- function(analysis) {
  options <- jaspTools::analysisOptions(analysis)
  options$treatment   <- "treat"
  options$confounders <- c("age", "educ", "race", "married", "re74")
  options
}

test_that("Default IPTW results match", {
  options <- .defaultOptions("iptw")
  set.seed(1)
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["essTable"]]
  jaspTools::expect_snapshot_table(table, "effective-sample-size")

  table <- results[["results"]][["smdTable"]]
  jaspTools::expect_snapshot_table(table, "standardized-mean-differences")

  table <- results[["results"]][["weightSummary"]]
  jaspTools::expect_snapshot_table(table, "weight-summary")
})

test_that("Stabilized and truncated weights results match", {
  options <- .defaultOptions("iptw")
  options$stabilize <- TRUE
  options$truncateEnabled <- TRUE
  options$truncate <- 0.05
  set.seed(1)
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["essTable"]]
  jaspTools::expect_snapshot_table(table, "effective-sample-size-2")

  table <- results[["results"]][["smdTable"]]
  jaspTools::expect_snapshot_table(table, "standardized-mean-differences-2")

  table <- results[["results"]][["weightSummary"]]
  jaspTools::expect_snapshot_table(table, "weight-summary-2")
})

test_that("Custom treatment formula (IPTW) results match", {
  options <- .defaultOptions("iptw")
  options$customFormula <- list(model = "treat ~ age + I(age^2) + educ + race + married + re74")
  set.seed(1)
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["essTable"]]
  jaspTools::expect_snapshot_table(table, "effective-sample-size-3")

  table <- results[["results"]][["smdTable"]]
  jaspTools::expect_snapshot_table(table, "standardized-mean-differences-3")

  table <- results[["results"]][["weightSummary"]]
  jaspTools::expect_snapshot_table(table, "weight-summary-3")
})

test_that("IPTW plots are created", {
  options <- .defaultOptions("iptw")
  set.seed(1)
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)

  for (plot in c("weightDensities", "iptwLovePlot", "psOverlapPlot")) {
    plotName <- results[["results"]][[plot]][["data"]]
    expect_false(is.null(results[["state"]][["figures"]][[plotName]][["obj"]]), label = plot)
  }
})

test_that("IPTW does not apply an invalid custom formula", {
  # The formula box in the form rejects invalid formulas (syntax errors, a missing
  # treatment, unknown variables), so the analysis falls back to the confounders.
  options <- .defaultOptions("iptw")
  set.seed(1)
  reference <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)

  for (formula in c("~ age + educ", "treat ~ age + notAVariable")) {
    options$customFormula <- list(model = formula)
    set.seed(1)
    results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)
    expect_identical(results[["status"]], "complete", label = formula)
    for (tab in c("weightSummary", "smdTable", "essTable"))
      expect_equal(results[["results"]][[tab]][["data"]],
                   reference[["results"]][[tab]][["data"]], label = paste(formula, tab))
  }
})

test_that("IPTW does not run without a treatment variable", {
  options <- .defaultOptions("iptw")
  options$treatment <- ""
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)
  expect_null(results[["results"]][["weightSummary"]])
})

test_that("Weighted dataset is saved with all columns and the weights", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  options <- .defaultOptions("iptw")
  options$saveDatasetPath <- path
  set.seed(1)
  results <- jaspTools::runAnalysis("iptw", testthat::test_path("lalonde.csv"), options)

  expect_true(file.exists(path))
  saved <- utils::read.csv(path)
  expect_equal(nrow(saved), 614)
  expect_true(all(c("treat", "age", "re78", "weight") %in% colnames(saved)))
  expect_equal(round(mean(saved$weight[saved$treat == 1]), 3), 2.904)   # matches the Weight Summary table
  expect_equal(round(mean(saved$weight[saved$treat == 0]), 3), 1.441)
  expect_null(results[["results"]][["saveDatasetNotice"]])
})

test_that("IPTW requires a treatment coded 0/1", {
  dataset <- utils::read.csv(testthat::test_path("lalonde.csv"))
  dataset$treat <- dataset$treat + 1
  options <- .defaultOptions("iptw")
  results <- jaspTools::runAnalysis("iptw", dataset, options)
  expect_identical(results[["status"]], "validationError")
  expect_match(results[["results"]][["errorMessage"]], "must be coded 0 \\(untreated\\) and 1 \\(treated\\)")
})
