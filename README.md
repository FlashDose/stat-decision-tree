# 统计方法决策树 · Statistical Method Decision Tree

**网站 · Website:** https://flashdose.github.io/stat-decision-tree/

> ⚠ **制作中的 Demo，目前仅用于个人学习。** 方法内容由独立的 AI 对话对照权威来源核对，未经统计师审核；示例论文尚未逐篇核对。不应作为正式研究的唯一依据。
>
> ⚠ **Demo in progress, currently for personal study only.** The methods were checked against authoritative sources in independent AI sessions and have not been reviewed by a statistician; the example papers have not been checked one by one. This tool should not be the sole basis for formal research.

面向具备学术背景的研究人员。先确定样本量 (sample size, n) 的计数单位，再依据研究设计选择统计方法。中英文双语，涵盖临床研究、基础实验、bulk RNA-seq、单细胞 RNA-seq、遗传变异与富集分析。

For readers with an academic background. It first establishes the unit in which the sample size (n) is counted, then selects a method from the study design. In Chinese and English, for clinical research, laboratory experiments, bulk and single-cell RNA-seq, genetic variation and enrichment analysis.

## What is here

| Path | Content |
|---|---|
| `data/methods.json` | One entry per method: design and data, unit of sample size, R code, key points, common errors, example paper |
| `data/tree.json` | Questions and answers of the decision tree |
| `data/refs.json` | References |
| `data/ui.json` | Interface text, the question on data structure, warnings, the page for designs not covered |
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
python3 tests/check_privacy.py       # works offline, outside requests are blocked (needs playwright)
Rscript tests/r/run_examples.R       # runs the R examples on simulated data
Rscript tests/r/simulations.R        # false positive rates behind several choices
```

On 2026-12-30, all 42 R examples ran without error (R 4.5.3). The GWAS example is a PLINK 2 command and was run separately. These tests show that the code runs, not that each method is the right choice.

## Data security

研究者无需输入或上传任何研究数据即可选择统计方法。选择和检索均在浏览器本地完成，页面可下载后离线使用，R 代码在使用者自己的计算机上运行。

No research data are entered or uploaded. Selection and search run in the browser, the page can be downloaded for offline use, and the R code runs on the reader's own computer.

- The page is one file with no external scripts, fonts, analytics or cookies. Its Content Security Policy allows only the built-in script and style, so the browser blocks other scripts and background requests.
- Limits: GitHub, as the host, can see visitors' IP addresses. Opening a paper or reference contacts that website, without passing on the address of this page. The open method is part of the page address and may remain in the browsing history.

## Fields in `methods.json`

- `unit` and `fits`: which data structures suit the method. Other choices show a warning.
- `notes`: optional, for a data structure listed in `fits`. The page then shows 有条件符合 / Compatible under conditions, with this text.
- `code`: `{{中文||English}}` marks a comment in two languages.
- `paper.highlights`: words in the PMC full text that a button jumps to and highlights. `kind` is `design`, `method` or `result`.
- `report`: example wording for a Methods section, written for this project.
- `paper.status: "replace"` shows the label 待替换 / To be replaced.

Example papers are linked, not copied. Built with the help of Claude.

## Terminology

| 中文 | English | Use |
|---|---|---|
| 实验单位 | experimental unit | Smallest entity that can receive a treatment independently (ARRIVE guidelines) |
| 样本量 (n) | sample size (n) | Number of experimental units |
| 观测值 | observation | One recorded value |
| 受试者、患者 | participant, patient | Experimental unit in studies of people |
| 供者、动物 | donor, animal | Usual experimental unit in single-cell and laboratory studies |
| 笼、窝 | cage, litter | Experimental unit when treatment is applied to the whole cage or dam |
| 生物学重复 | biological replicate | Independent unit in RNA-seq designs |
| 样本 | sample | Physical specimen or library, never a synonym for a person |
| 技术重复 | technical replicate | Repeated measurement of one specimen; does not add to n |
