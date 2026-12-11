context("Propensity Score Matching")

# All tests use the lalonde data (MatchIt package), stored in tests/testthat/lalonde.csv.
# Reference values were cross-checked against direct calls to MatchIt::matchit().

.defaultOptions <- function(analysis) {
  options <- jaspTools::analysisOptions(analysis)
  options$treatment   <- "treat"
  options$confounders <- c("age", "educ", "race", "married", "re74")
  options
}

test_that("Default nearest neighbour matching results match", {
  options <- .defaultOptions("matching")
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["SampleSizes"]]
  jaspTools::expect_snapshot_table(table, "sample-sizes")

  table <- results[["results"]][["balanceTableAfter"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-after-matching")

  table <- results[["results"]][["balanceTableBefore"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-before-matching")
})

test_that("Logit distance with caliper and 2:1 ratio results match", {
  options <- .defaultOptions("matching")
  options$distance_dropdown <- "Logit"
  options$caliperEnabled <- TRUE
  options$caliper <- 0.1
  options$ratio <- 2L
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["SampleSizes"]]
  jaspTools::expect_snapshot_table(table, "sample-sizes-2")

  table <- results[["results"]][["balanceTableAfter"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-after-matching-2")

  table <- results[["results"]][["balanceTableBefore"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-before-matching-2")
})

test_that("Mahalanobis distance with caliper results match", {
  options <- .defaultOptions("matching")
  options$distance_dropdown <- "Mahalanobis"
  options$caliperEnabled <- TRUE
  options$caliper <- 0.2
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["SampleSizes"]]
  jaspTools::expect_snapshot_table(table, "sample-sizes-3")

  table <- results[["results"]][["balanceTableAfter"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-after-matching-3")

  table <- results[["results"]][["balanceTableBefore"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-before-matching-3")
})

test_that("Optimal matching results match", {
  options <- .defaultOptions("matching")
  options$method_dropdown <- "Optimal"
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["SampleSizes"]]
  jaspTools::expect_snapshot_table(table, "sample-sizes-4")

  table <- results[["results"]][["balanceTableAfter"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-after-matching-4")

  table <- results[["results"]][["balanceTableBefore"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-before-matching-4")
})

test_that("Custom treatment formula (matching) results match", {
  options <- .defaultOptions("matching")
  options$customFormula <- list(model = "treat ~ age + I(age^2) + educ + race + married + re74")
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_identical(results[["status"]], "complete")

  table <- results[["results"]][["SampleSizes"]]
  jaspTools::expect_snapshot_table(table, "sample-sizes-5")

  table <- results[["results"]][["balanceTableAfter"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-after-matching-5")

  table <- results[["results"]][["balanceTableBefore"]]
  jaspTools::expect_snapshot_table(table, "confounders-balance-before-matching-5")
})

test_that("Optimal matching gives the same tables with and without a caliper", {
  options <- .defaultOptions("matching")
  options$method_dropdown <- "Optimal"
  set.seed(1)
  withoutCaliper <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)

  options$caliperEnabled <- TRUE
  options$caliper <- 0.01
  set.seed(1)
  withCaliper <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)

  for (tab in c("SampleSizes", "balanceTableBefore", "balanceTableAfter"))
    expect_equal(withCaliper[["results"]][[tab]][["data"]],
                 withoutCaliper[["results"]][[tab]][["data"]], label = tab)
})

test_that("Matching plots are created and the love plot matches", {
  options <- .defaultOptions("matching")
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)

  plotName <- results[["results"]][["densityPlot"]][["data"]]
  expect_false(is.null(results[["state"]][["figures"]][[plotName]][["obj"]]), label = "density plot")

  plotName <- results[["results"]][["lovePlot"]][["data"]]
  testPlot <- results[["state"]][["figures"]][[plotName]][["obj"]]
  jaspTools::expect_equal_plots(testPlot, "love-plot")
})

test_that("Matching does not apply an invalid custom formula", {
  # The formula box in the form rejects invalid formulas (syntax errors, a missing
  # treatment, unknown variables), so the analysis falls back to the confounders.
  options <- .defaultOptions("matching")
  set.seed(1)
  reference <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)

  for (formula in c("treat ~ age +", "treat ~ age + notAVariable")) {
    options$customFormula <- list(model = formula)
    set.seed(1)
    results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
    expect_identical(results[["status"]], "complete", label = formula)
    for (tab in c("SampleSizes", "balanceTableBefore", "balanceTableAfter"))
      expect_equal(results[["results"]][[tab]][["data"]],
                   reference[["results"]][[tab]][["data"]], label = paste(formula, tab))
  }
})

test_that("Matching does not run without a treatment variable", {
  options <- .defaultOptions("matching")
  options$treatment <- ""
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)
  expect_null(results[["results"]][["SampleSizes"]])
})

test_that("Matched dataset is saved with all columns and matching information", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  options <- .defaultOptions("matching")
  options$saveDatasetPath <- path
  set.seed(1)
  results <- jaspTools::runAnalysis("matching", testthat::test_path("lalonde.csv"), options)

  expect_true(file.exists(path))
  saved <- utils::read.csv(path)
  expect_equal(nrow(saved), 370)                         # 185 treated + 185 matched controls
  expect_true(all(c("treat", "age", "re78", "weights", "subclass", "distance") %in% colnames(saved)))
  expect_equal(sum(saved$treat == 1), 185)
  expect_null(results[["results"]][["saveDatasetNotice"]])
})

test_that("Matching requires a treatment coded 0/1", {
  dataset <- utils::read.csv(testthat::test_path("lalonde.csv"))
  dataset$treat <- dataset$treat + 1
  options <- .defaultOptions("matching")
  results <- jaspTools::runAnalysis("matching", dataset, options)
  expect_identical(results[["status"]], "validationError")
  expect_match(results[["results"]][["errorMessage"]], "must be coded 0 \\(untreated\\) and 1 \\(treated\\)")
})
