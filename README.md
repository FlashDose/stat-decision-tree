# 统计方法决策树 · Statistical test decision tree

> ⚠ **制作中的 Demo，目前仅用于个人学习。** 方法和示例论文尚未经独立核对，请勿作为正式研究的唯一依据。
>
> ⚠ **Demo in progress, currently for personal study only.** Methods and example papers have not been independently checked. Do not rely on this alone for real research.

先确认样本量 n 数的是什么，再按研究情景选择统计方法。中英文双语，覆盖临床研究、bulk RNA-seq、单细胞、遗传变异与富集分析。

It settles what the sample size n counts, then leads to a method for the study situation. In Chinese and English, for clinical research, bulk RNA-seq, single-cell and genetic studies.

## What is here

| Path | Content |
|---|---|
| `data/methods.json` | One entry per method: situation, what n counts, R code, key points, mistakes, example paper |
| `data/tree.json` | Questions and answers of the decision tree |
| `data/refs.json` | References |
| `data/ui.json` | Interface text, the question about n, warnings, the "none of these" page |
| `src/` | Page structure, style and behaviour |
| `docs/index.html` | Built page, self-contained; GitHub Pages serves this folder |

Edit `data/` or `src/`, never `docs/index.html`, then rebuild:

```
python3 build.py
```

## Tests

```
node tests/check_content.js          # structure, both languages, every method reachable
python3 tests/check_page.py          # clicks through every path (needs playwright)
Rscript tests/r/run_examples.R       # runs the R examples on simulated data
Rscript tests/r/simulations.R        # false positive rates behind several choices
```

On 2026-12-29, 35 of the 36 R examples ran without error (R 4.5). `enrichGO` did not run because `org.Hs.eg.db` could not be downloaded. The GWAS example is a PLINK 2 command and was run separately. These tests show that the code runs, not that each method is the right choice.

## Fields in `methods.json`

- `unit` and `fits`: which answers to the question about n suit the method. Other answers show a warning.
- `code`: `{{中文||English}}` marks a comment in two languages.
- `paper.highlights`: words in the PMC full text that a button jumps to and highlights. `kind` is `design`, `method` or `result`.
- `paper.status: "replace"` shows the label 待替换 / To be replaced.

Example papers are linked, not copied. Built with the help of Claude.
