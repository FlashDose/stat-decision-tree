# Run every R example in data/methods.json on simulated data.
# Usage, from the repository root: Rscript tests/r/run_examples.R [method ids]
source("tests/r/simulate_data.R")
M <- fromJSON("data/methods.json", simplifyVector = FALSE)
args <- commandArgs(TRUE); ids <- if (length(args)) args else names(M)
skip <- c(gwas = "PLINK 2 command, not R")
pdf(NULL); failed <- character()
for (id in ids) {
  if (id %in% names(skip)) { cat(sprintf("%-9s SKIPPED: %s\n", id, skip[id])); next }
  code <- gsub("\\{\\{((?!\\|\\|).)*\\|\\|(((?!\\}\\}).)*)\\}\\}", "\\2", paste(unlist(M[[id]]$code), collapse = "\n"), perl = TRUE)
  r <- tryCatch({
    e <- mk(id); assign("d", NULL, globalenv()); for (v in ls(e)) assign(v, get(v, e), globalenv())
    suppressWarnings(for (x in parse(text = code)) suppressMessages(eval(x, globalenv()))); "OK"
  }, error = function(c) paste("ERROR:", conditionMessage(c)))
  if (r != "OK") failed <- c(failed, id)
  cat(sprintf("%-9s %s\n", id, substr(gsub("\n", " ", r), 1, 200)))
}
cat(length(failed), "failed:", failed, "\n"); quit(status = length(failed) > 0)
