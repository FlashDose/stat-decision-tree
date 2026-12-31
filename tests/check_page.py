"""Click through the built page. Needs: pip install playwright. Run: python3 tests/check_page.py [screenshot folder]
Both languages at phone and desktop width, one browser per combination, in parallel.
Each browser has its own clipboard, which the copy checks read back."""
import json, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from playwright.sync_api import expect, sync_playwright
root = Path(__file__).parent.parent
M, TREE, UI = (json.loads((root / f"data/{f}.json").read_text(encoding="utf8")) for f in ("methods", "tree", "ui"))
shots = Path(sys.argv[1]) if len(sys.argv) > 1 else None
url = (root / "docs/index.html").as_uri(); U = UI["unit"]["options"]
paths = []
def walk(area, n, p):
    if isinstance(n, str): paths.append((n, area, p))
    else: [walk(area, o["go"], p + [o["label"]]) for o in n["options"]]
for a, x in TREE.items(): walk(a, x["start"], [])
CONTRAST = r"""e => {
  const rgb = c => c.match(/[\d.]+/g).slice(0, 3).map(Number);
  const lum = c => { const [r, g, b] = rgb(c).map(v => (v /= 255) <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * r + .7152 * g + .0722 * b; };
  const [a, b] = [getComputedStyle(e).color, getComputedStyle(e.closest('.check')).backgroundColor].map(lum).sort((x, y) => y - x);
  return (a + .05) / (b + .05);
}"""
def check(combo):
    lang, w, h = combo
    errors, seen, shaded = [], set(), set()
    with sync_playwright() as p:
        b = p.chromium.launch()
        def page(tag):
            c = b.new_context(viewport={"width": w, "height": h}); c.grant_permissions(["clipboard-read", "clipboard-write"])
            g = c.new_page(); g.on("pageerror", lambda e: errors.append(str(e))); g.goto(url + tag); return g
        def pick(g, text): g.locator(".opt strong", has_text=text).filter(visible=True).get_by_text(text, exact=True).click()
        def shot(g, name): shots and g.screenshot(path=str(shots / f"{name}-{w}.png"), full_page=True)
        def wide(g, name):
            if g.evaluate("document.documentElement.scrollWidth > innerWidth"): errors.append(f"{name}: page scrolls sideways")
        broken = set()  # A copy button that fails once is reported once, not on every page.
        def copy(g, box, kind, name):
            if kind in broken: return
            button, shown = box.locator("button.copy"), box.locator("pre").inner_text()
            g.evaluate("navigator.clipboard.writeText('not copied yet')"); button.click()
            try: expect(button).to_have_text(UI["copied"][lang], timeout=1000)
            except AssertionError: broken.add(kind); errors.append(f"{name}: {kind} copy button does not say copied")
            if g.evaluate("navigator.clipboard.readText()") != shown: broken.add(kind); errors.append(f"{name}: {kind} copy differs from the text shown")
        g = page("#" + lang); shot(g, lang + "-start"); wide(g, "start")
        assert g.locator(".opt").count() == 5, "the first question must be about n"
        for unit in ("independent", "repeated", "nested"):
            for m, area, labels in paths:
                g.locator("#crumbs button").first.click() if g.locator("#crumbs button").count() else None
                pick(g, U[unit]["label"][lang]); pick(g, TREE[area]["name"][lang])
                for l in labels: pick(g, l[lang])
                if g.locator(".leaf h2").inner_text() != M[m]["method"][lang]: errors.append(f"{m}: wrong card")
                kind = g.locator(".check").get_attribute("class").split()[-1]
                note = M[m].get("notes", {}).get(unit)
                if kind != ("note" if note else "ok" if unit in M[m]["fits"] else "warn"): errors.append(f"{m}/{unit}: check says {kind}")
                if note and g.locator(".check").inner_text() != UI["unit"]["noteTitle"][lang] + note[lang]: errors.append(f"{m}/{unit}: wrong note")
                if note and unit not in shaded:  # Readable in both colour schemes.
                    shaded.add(unit)
                    for scheme in ("dark", "light"):
                        g.emulate_media(color_scheme=scheme); shot(g, f"{lang}-note-{unit}-{scheme}")
                        for part in ("b", "span"):
                            if (r := g.locator(f".check.note {part}").evaluate(CONTRAST)) < 4.5: errors.append(f"{m}: {scheme} note contrast {r:.1f}")
                if not g.url.endswith(f"#{lang}/{m}"): errors.append(f"{m}: address {g.url}")
                wide(g, m)
                if m not in seen:
                    boxes = g.locator(".leaf .codewrap"); kinds = ["code"] + ["report"] * bool(M[m].get("report"))
                    if boxes.count() != len(kinds): errors.append(f"{m}: {boxes.count()} copy blocks, expected {len(kinds)}")
                    for i, k in enumerate(kinds[:boxes.count()]): copy(g, boxes.nth(i), k, m)
                    wide(g, m + " after copying")
                    tut, shown = M[m].get("tutorial"), g.locator(".leaf .tut a")
                    if shown.count() != (1 if tut else 0): errors.append(f"{m}: {shown.count()} tutorial buttons")
                    elif tut:
                        if shown.get_attribute("href") != tut["url"]: errors.append(f"{m}: wrong tutorial address")
                        if shown.inner_text() != UI["tutorial"][tut["source"]][lang] + tut["title"]: errors.append(f"{m}: wrong tutorial label")
                        if (shown.get_attribute("target"), shown.get_attribute("rel")) != ("_blank", "noopener noreferrer"): errors.append(f"{m}: tutorial link attributes")
                seen.add(m)
                if (unit, m) in (("independent", "paired"), ("nested", "pseudo"), ("nested", "subsample"), ("repeated", "crossover")): shot(g, f"{lang}-{m}-{unit}")
        g.locator(".check.warn .btn, #crumbs button").first.click()
        g = page("#" + lang); pick(g, U["unsure"]["label"][lang]); shot(g, lang + "-help"); wide(g, "help")
        g.locator(".ex .btn").nth(2).click(); assert g.locator(".panel h2").inner_text() == UI["unit"]["singleTitle"][lang]; shot(g, lang + "-single")
        g.locator(".btns .btn").nth(2).click(); assert g.locator(".opt").count() == 5
        pick(g, U["independent"]["label"][lang]); pick(g, TREE["clinical"]["name"][lang])
        while g.locator(".opt:not(.quiet)").count() and g.locator("#crumbs button").count() < 5: g.locator(".opt").first.click()
        pick(g, UI["exit"]["option"][lang]); shot(g, lang + "-exit"); wide(g, "exit")
        text = g.locator(".panel pre").inner_text(); assert "{" not in text and "›" in text, text
        copy(g, g.locator(".panel .codewrap"), "checklist", "exit"); wide(g, "exit after copying")
        # A bookmarked method: n is still required, and answering returns to the same method.
        g = page(f"#{lang}/welch"); assert "missing" in g.locator(".check").get_attribute("class")
        g.locator(".check .btn").click(); pick(g, U["nested"]["label"][lang])
        assert g.locator(".leaf h2").inner_text() == M["welch"]["method"][lang] and "warn" in g.locator(".check").get_attribute("class")
        g.locator("#v-table").click(); shot(g, lang + "-table"); wide(g, "table")
        for i in range(g.locator("#areas button").count()): g.locator("#areas button").nth(i).click(); wide(g, f"table, area {i + 1}")
        g.locator("#search").fill("survival"); assert g.locator("#rows tr").count() >= 3
        g.locator("#rows td button").first.click(); assert g.locator(".leaf").count() == 1
        g.locator("#lang").click(); assert g.locator("#lang").inner_text() == ("English" if lang == "en" else "中文")
        b.close()
    return [f"[{lang} {w}px] {e}" for e in errors], seen
if __name__ == "__main__":
    combos = [(lang, w, h) for lang in ("zh", "en") for w, h in ((390, 844), (1100, 900))]
    with ProcessPoolExecutor(len(combos)) as ex: results = list(ex.map(check, combos))
    errors = [e for found, _ in results for e in found]; seen = set.intersection(*(s for _, s in results))
    errors += [f"never opened: {m}" for m in M if m not in seen]
    print(len(paths), "paths;", len(seen), "of", len(M), "methods opened by clicking, two languages, two widths, three answers about n;", len(errors), "problems"); [print(" -", e) for e in errors]; sys.exit(bool(errors))
