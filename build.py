"""Combine src/ and data/ into one self-contained page: docs/index.html."""
import base64, hashlib, json, re
from pathlib import Path
root = Path(__file__).parent
read = lambda p: (root / p).read_text(encoding="utf8")
data = {k: json.loads(read(f"data/{k}.json")) for k in ("methods", "tree", "refs", "ui")}
blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
page = read("src/index.html").replace("/*STYLE*/", read("src/style.css")).replace("/*APP*/", read("src/app.js")).replace("/*DATA*/", blob)
# The security policy allows only this script and this style, by hash. The browser blocks everything else.
for tag in ("script", "style"):
    body = re.search(f"<{tag}>(.*?)</{tag}>", page, re.S).group(1)
    page = page.replace(f"/*{tag.upper()}-HASH*/", "sha256-" + base64.b64encode(hashlib.sha256(body.encode()).digest()).decode())
(root / "docs").mkdir(exist_ok=True)
(root / "docs/index.html").write_text(page, encoding="utf8")
print("docs/index.html", len(page.encode()), "bytes")
