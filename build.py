"""Combine src/ and data/ into one self-contained page: docs/index.html."""
import json
from pathlib import Path
root = Path(__file__).parent
read = lambda p: (root / p).read_text(encoding="utf8")
data = {k: json.loads(read(f"data/{k}.json")) for k in ("methods", "tree", "refs", "ui")}
blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
page = read("src/index.html").replace("/*STYLE*/", read("src/style.css")).replace("/*APP*/", read("src/app.js")).replace("/*DATA*/", blob)
(root / "docs").mkdir(exist_ok=True)
(root / "docs/index.html").write_text(page, encoding="utf8")
print("docs/index.html", len(page.encode()), "bytes")
