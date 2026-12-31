# Run every R example in data/methods.json on simulated data.
# Usage, from the repository root: Rscript tests/r/run_examples.R [method ids]
# Warnings are listed but do not fail the run; errors do.
# Those raised while the simulated data are built are marked "(test data)": they do not come from the example.
source("tests/r/simulate_data.R")
local({  # Examples run in the global environment and must not overwrite the names used here.
M <- fromJSON("data/methods.json", simplifyVector = FALSE)
args <- commandArgs(TRUE); ids <- if (length(args)) args else names(M)
skip <- c(gwas = "PLINK 2 command, not R")
pdf(NULL); failed <- character(); warned <- list()
for (id in ids) {
  if (id %in% names(skip)) { cat(sprintf("%-9s SKIPPED: %s\n", id, skip[id])); next }
  code <- gsub("\\{\\{((?!\\|\\|).)*\\|\\|(((?!\\}\\}).)*)\\}\\}", "\\2", paste(unlist(M[[id]]$code), collapse = "\n"), perl = TRUE)
  w <- character(); from <- "(test data) "
  note <- function(c) { w <<- c(w, paste0(from, gsub("\\s+", " ", conditionMessage(c)))); invokeRestart("muffleWarning") }
  r <- tryCatch(withCallingHandlers({
    e <- mk(id); assign("d", NULL, globalenv()); for (v in ls(e)) assign(v, get(v, e), globalenv())
    from <- ""
    for (x in parse(text = code)) suppressMessages(eval(x, globalenv())); "OK"
  }, warning = note), error = function(c) paste("ERROR:", conditionMessage(c)))
  if (r != "OK") failed <- c(failed, id)
  cat(sprintf("%-9s %s\n", id, substr(gsub("\n", " ", r), 1, 200)))
  if (length(w)) {
    n <- table(factor(w, unique(w)))
    warned[[id]] <- sprintf("%s%s", names(n), ifelse(n > 1, sprintf(" (x%d)", as.integer(n)), ""))
    cat(sprintf("          WARNING: %s\n", warned[[id]]), sep = "")
  }
}
cat("\nWarnings:", sum(lengths(warned)), "distinct, in", length(warned), "examples\n")
for (id in names(warned)) cat(sprintf("  %-9s %s\n", id, warned[[id]]), sep = "")
cat(length(failed), "failed:", failed, "\n"); quit(status = length(failed) > 0)
})
