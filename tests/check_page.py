"""Click through the built page. Needs: pip install playwright. Run: python3 tests/check_page.py [screenshot folder]"""
import json, sys
from pathlib import Path
from playwright.sync_api import sync_playwright
root = Path(__file__).parent.parent
M, TREE, UI = (json.loads((root / f"data/{f}.json").read_text(encoding="utf8")) for f in ("methods", "tree", "ui"))
shots = Path(sys.argv[1]) if len(sys.argv) > 1 else None
url = (root / "docs/index.html").as_uri(); U = UI["unit"]["options"]; errors = []; seen = set()
paths = []
def walk(area, n, p):
    if isinstance(n, str): paths.append((n, area, p))
    else: [walk(area, o["go"], p + [o["label"]]) for o in n["options"]]
for a, x in TREE.items(): walk(a, x["start"], [])
with sync_playwright() as p:
    b = p.chromium.launch()
    def page(w, h, tag):
        g = b.new_context(viewport={"width": w, "height": h}).new_page(); g.on("pageerror", lambda e: errors.append(str(e))); g.goto(url + tag); return g
    def pick(g, text): g.locator(".opt strong", has_text=text).filter(visible=True).get_by_text(text, exact=True).click()
    def shot(g, name): shots and g.screenshot(path=str(shots / f"{name}.png"), full_page=True)
    def wide(g, name):
        if g.evaluate("document.documentElement.scrollWidth > innerWidth"): errors.append(f"{name}: page scrolls sideways")
    for lang, w, h in (("zh", 390, 844), ("en", 1100, 900)):
        g = page(w, h, "#" + lang); shot(g, lang + "-start"); wide(g, "start")
        assert g.locator(".opt").count() == 5, "the first question must be about n"
        for unit in ("independent", "repeated", "nested"):
            for m, area, labels in paths:
                g.locator("#crumbs button").first.click() if g.locator("#crumbs button").count() else None
                pick(g, U[unit]["label"][lang]); pick(g, TREE[area]["name"][lang])
                for l in labels: pick(g, l[lang])
                if g.locator(".leaf h2").inner_text() != M[m]["method"][lang]: errors.append(f"{m}: wrong card")
                kind = g.locator(".check").get_attribute("class").split()[-1]
                if kind != ("ok" if unit in M[m]["fits"] else "warn"): errors.append(f"{m}/{unit}: check says {kind}")
                if not g.url.endswith(f"#{lang}/{m}"): errors.append(f"{m}: address {g.url}")
                wide(g, m); seen.add(m)
                if (unit, m) in (("independent", "paired"), ("nested", "pseudo"), ("nested", "subsample"), ("repeated", "crossover")): shot(g, f"{lang}-{m}-{unit}")
        g.locator(".check.warn .btn, #crumbs button").first.click()
        g = page(w, h, "#" + lang); pick(g, U["unsure"]["label"][lang]); shot(g, lang + "-help"); wide(g, "help")
        g.locator(".ex .btn").nth(2).click(); assert g.locator(".panel h2").inner_text() == UI["unit"]["singleTitle"][lang]; shot(g, lang + "-single")
        g.locator(".btns .btn").nth(2).click(); assert g.locator(".opt").count() == 5
        pick(g, U["independent"]["label"][lang]); pick(g, TREE["clinical"]["name"][lang])
        while g.locator(".opt:not(.quiet)").count() and g.locator("#crumbs button").count() < 5: g.locator(".opt").first.click()
        pick(g, UI["exit"]["option"][lang]); shot(g, lang + "-exit"); wide(g, "exit")
        text = g.locator(".panel pre").inner_text(); assert "{" not in text and "›" in text, text
        # A bookmarked method: n is still required, and answering returns to the same method.
        g = page(w, h, f"#{lang}/welch"); assert "missing" in g.locator(".check").get_attribute("class")
        g.locator(".check .btn").click(); pick(g, U["nested"]["label"][lang])
        assert g.locator(".leaf h2").inner_text() == M["welch"]["method"][lang] and "warn" in g.locator(".check").get_attribute("class")
        g.locator("#v-table").click(); shot(g, lang + "-table"); wide(g, "table")
        g.locator("#search").fill("survival"); assert g.locator("#rows tr").count() >= 3
        g.locator("#rows td button").first.click(); assert g.locator(".leaf").count() == 1
        g.locator("#lang").click(); assert g.locator("#lang").inner_text() == ("English" if lang == "en" else "中文")
    b.close()
print(len(paths), "paths;", len(seen), "of", len(M), "methods opened by clicking, two languages, three answers about n;", len(errors), "problems"); [print(" -", e) for e in errors]; sys.exit(bool(errors))
