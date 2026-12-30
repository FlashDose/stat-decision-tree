"""Check the privacy statements on the built page. Needs: pip install playwright. Run: python3 tests/check_privacy.py
1. After loading, the page works offline, sends no request and sets no cookie.
2. The browser blocks outside requests and added scripts. The same attempts must succeed once the policy is removed.
3. Links do not pass on the address of this page.
4. The downloaded file is the published page and works from disk."""
import http.server, re, sys, tempfile, threading
from pathlib import Path
from playwright.sync_api import sync_playwright
PAGE = (Path(__file__).resolve().parent.parent / "docs/index.html").read_bytes()
POLICY = re.compile(rb'<meta http-equiv="Content-Security-Policy"[^>]*>')
errors, hits = [], []
def expect(ok, what): ok or errors.append(what)
def serve(handler):
    s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler); threading.Thread(target=s.serve_forever, daemon=True).start()
    return f"http://127.0.0.1:{s.server_port}"
class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def reply(self, body, kind="text/html; charset=utf-8", status=200):
        self.send_response(status); self.send_header("Content-Type", kind); self.send_header("Access-Control-Allow-Origin", "*"); self.end_headers(); self.wfile.write(body)
class Outside(Handler):  # stands for any other website
    def do_GET(self): hits.append((self.path, self.headers.get("Referer"))); self.reply(b"")
    do_POST = do_GET
class Site(Handler):
    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/": self.reply(PAGE)
        elif path == "/added-script": self.reply(PAGE.replace(b"</body>", b"<script>window.added = 1</script></body>"))
        elif path == "/no-policy": self.reply(POLICY.sub(b"", PAGE).replace(b"</body>", b"<script>window.added = 1</script></body>"))
        else: self.reply(b"", status=404)
out, site = serve(Outside), serve(Site)
SEND = """async o => {
  const add = (tag, p) => document.body.append(Object.assign(document.createElement(tag), p));
  add('img', { src: o + '/img' }); add('script', { src: o + '/script' }); add('link', { rel: 'stylesheet', href: o + '/style' }); add('iframe', { src: o + '/frame' });
  await fetch(o + '/fetch').catch(() => {}); try { navigator.sendBeacon(o + '/beacon', 'x'); } catch {}
  const f = document.createElement('form'); f.action = o + '/form'; f.target = '_blank'; document.body.append(f); f.submit();
  await new Promise(r => setTimeout(r, 1000));
}"""
KINDS = {"/img", "/script", "/style", "/frame", "/fetch", "/beacon", "/form"}
expect(len(POLICY.findall(PAGE)) == 1, "the page has no security policy")
with sync_playwright() as p:
    b = p.chromium.launch()
    # 1. Offline use
    c = b.new_context(); reqs = []; c.on("request", lambda r: reqs.append(r.url)); g = c.new_page()
    g.on("console", lambda m: m.type == "error" and "favicon" not in m.text and errors.append("console: " + m.text)); g.on("pageerror", lambda e: errors.append(str(e)))
    g.goto(site + "/"); expect([u for u in reqs if "favicon" not in u] == [site + "/"], "more than one file loaded")
    c.set_offline(True); start = len(reqs)
    while not g.locator(".leaf").count(): g.locator(".opt").first.click()
    g.locator("#v-table").click(); g.locator("#search").fill("survival"); expect(g.locator("#rows tr").count() >= 3, "search fails offline"); g.locator("#lang").click()
    expect(len(reqs) == start, "the page sent a request during use"); expect(not c.cookies(), "a cookie was set")
    expect(g.evaluate("Object.keys(localStorage)") == ["lang"], "something other than the language is stored")
    # 2. Outside requests
    for path, want in (("/", set()), ("/no-policy", KINDS)):
        hits.clear(); g = b.new_context().new_page(); g.goto(site + path); g.evaluate(SEND, out); got = {h[0].rstrip("?") for h in hits}
        expect(got & KINDS == want, f"{path}: outside website received {sorted(got)}, expected {sorted(want)}")
    for path, want in (("/added-script", None), ("/no-policy", 1)):
        g = b.new_context().new_page(); g.goto(site + path); expect(g.evaluate("window.added ?? null") == want and g.locator(".opt").count() == 5, f"{path}: added script")
    # 3. Links: attributes of every link on the page, then a real click
    c = b.new_context(); g = c.new_page(); g.goto(site + "/#en/welch")
    expect(g.evaluate("[...document.querySelectorAll('a[target]')].every(a => a.rel.includes('noreferrer') && a.rel.includes('noopener'))"), "a link lacks noreferrer")
    hits.clear(); g.locator(".hl").first.evaluate("(a, o) => a.href = o + '/link'", out)
    with c.expect_page() as new: g.locator(".hl").first.click()
    new.value.wait_for_load_state(); expect(("/link", None) in hits, f"link click: {hits}")
    # 4. Download
    with g.expect_download() as d: g.locator("#offline").click()
    with tempfile.TemporaryDirectory() as t:
        f = Path(t, d.value.suggested_filename); d.value.save_as(f); expect(f.name == "stat-decision-tree.html" and f.read_bytes() == PAGE, "the download differs from the page")
        g = b.new_context(offline=True).new_page(); g.goto(f.as_uri() + "#zh/cox"); expect(g.locator(".leaf").count() == 1 and not g.locator("#offline").is_visible(), "the downloaded file does not work")
    b.close()
print("offline use, blocked requests, links and download checked;", len(errors), "problems"); [print(" -", e) for e in errors]; sys.exit(bool(errors))
