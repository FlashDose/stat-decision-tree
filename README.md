# 统计方法决策树 · Statistical Method Decision Tree

**网站 · Website:** https://flashdose.github.io/stat-decision-tree/

> ⚠ **个人学习项目。** 方法内容和示例论文的统计部分由独立的 AI 对话对照权威来源和原文核对，未经统计师审核。不应作为正式研究的唯一依据。
>
> ⚠ **Personal study project.** The methods and the statistical sections of the example papers were checked in independent AI sessions against authoritative sources and the original papers; nothing has been reviewed by a statistician. This tool should not be the sole basis for formal research.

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
- Limits: GitHub, as the host, can see visitors' IP addresses. Opening a paper, tutorial or reference contacts that website, without passing on the address of this page. The open method is part of the page address and may remain in the browsing history.

## Fields in `methods.json`

- `unit` and `fits`: which data structures suit the method. Other choices show a warning.
- `notes`: optional, for a data structure listed in `fits`. The page then shows 有条件符合 / Compatible under conditions, with this text.
- `code`: `{{中文||English}}` marks a comment in two languages.
- `tutorial`: optional link shown under the code example. `source` is `cttir` (a CTTIR tutorial, on cttir.github.io only) or `docs` (official documentation of the software); `title` is the page title or package name; `url` is an https address. Linked, not copied.
- `paper.highlights`: words in the PMC full text that a button jumps to and highlights. `kind` is `design`, `method` or `result`.
- `report`: example wording for a Methods section, written for this project.
- `paper.status: "replace"` shows the label 待替换 / To be replaced.

Example papers and tutorials are linked, not copied. Built with the help of Claude.

## 许可证 · License

- **代码**（`build.py`、`src/`、`tests/`，以及各方法的 R 与 PLINK 示例代码）：[MIT License](LICENSE)。
- **文字和数据**（`data/` 中的其余内容和本 README）：[CC BY 4.0](LICENSE-CC-BY-4.0)。使用时请署名 FlashDose，附上本仓库和许可证的链接，并注明是否作过修改。
- `docs/index.html` 由以上两部分构建而成，各部分适用各自的许可证。所链接的论文、教程和文档不在许可范围内，其权利归各自的权利人所有。

- **Code** (`build.py`, `src/`, `tests/`, and the R and PLINK examples of each method): [MIT License](LICENSE).
- **Text and data** (everything else in `data/`, and this README): [CC BY 4.0](LICENSE-CC-BY-4.0). Credit FlashDose, link to this repository and to the license, and state whether changes were made.
- `docs/index.html` is built from both; each part keeps its own license. The linked papers, tutorials and documentation are not covered and remain the property of their respective rights holders.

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
