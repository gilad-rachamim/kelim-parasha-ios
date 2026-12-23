"""בונה Sources/parashot.json ו-weeks.tsv מדפי האתר שבאפליקציית האנדרואיד. שימוש: python -X utf8 -I tools/data.py"""
import html, json, re, shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = Path.home() / "kelim-android/app-parasha-native/app/src/main/assets"
M = "[֑-ׇֽֿׁׂׅׄ͏‍]*"
HAVAYA = re.compile(f"י{M}ה{M}ו{M}ה{M}")  # כמו באתר ובווידג'ט: שם ה' מוצג "יי"


def txt(s):
    return HAVAYA.sub("יי", html.unescape(re.sub(r"<[^>]+>", "", s))).replace("׃", "").strip()


def one(pat, s, default=""):
    m = re.search(pat, s, re.S)
    return txt(m.group(1)) if m else default


out, slugs = [], []
for line in (ASSETS / "widget/weeks.tsv").read_text(encoding="utf-8").splitlines():
    for s in line.split("\t")[1].split(","):
        if s not in slugs:
            slugs.append(s)
for slug in slugs:
    page = (ASSETS / f"site/kodesh/parasha/{slug}/index.html").read_text(encoding="utf-8")
    name = one(r'data-name="([^"]+)"', page)
    topics = []
    for d in re.findall(r'<details class="pr-t"[^>]*>(.*?)</details>', page, re.S):
        body = d.split('<div class="pr-dt">', 1)[1]
        parts = []
        for m in re.finditer(r'<blockquote class="pr-v">(.*?)</blockquote>|<p( class="pr-les")?>(.*?)</p>', body, re.S):
            if m.group(1) is not None:
                ref = one(r"<small>\((.*?)\)</small>", m.group(1))
                v = txt(re.sub(r"<small>.*?</small>", "", m.group(1)))
                parts.append({"k": "v", "t": v, "r": ref})
            elif m.group(2):
                parts.append({"k": "l", "t": txt(re.sub(r"<b>.*?</b>", "", m.group(3)))})
            else:
                parts.append({"k": "p", "t": txt(m.group(3))})
        topics.append({"title": one(r"<h3>(.*?)</h3>", d), "ref": one(r"<small>(.*?)</small>", d),
                       "idea": one(r"<em>(.*?)</em>", d), "parts": parts})
    facts = dict((k.strip(":"), v) for k, v in ((txt(a), txt(b)) for a, b in re.findall(r"<li><b>(ספר:|ההפטרה:|מספר פסוקים:)</b>(.*?)</li>", page)))
    aliyot_block = re.search(r'<ol class="pr-aliyot">(.*?)</ol>', page, re.S)
    aliyot = [txt(x) for x in re.findall(r"<li>(.*?)</li>", aliyot_block.group(1), re.S)] if aliyot_block else []
    assert name and len(topics) >= 3 and all(t["parts"] for t in topics), (slug, len(topics))
    out.append({"slug": slug, "name": name, "range": facts.get("ספר", ""), "haftara": facts.get("ההפטרה", ""),
                "aliyot": aliyot, "topics": topics, "page": page})
# בקצרה, פסוק, רעיון לשולחן ושאלה לילדים, ושלוש שאלות + חידה
for p in out:
    page = p.pop("page")
    p["summary"] = one(r'id="pr-short-h">.*?</h2>\s*<p>(.*?)</p>', page)
    pk = re.search(r'<p class="pr-pasuk">(.*?)<small>\((.*?)\)</small>', page, re.S)
    p["pasuk"], p["pasukRef"] = (txt(pk.group(1)), txt(pk.group(2))) if pk else ("", "")
    p["table"] = one(r'<p class="pr-idea">(.*?)</p>', page)
    p["kidQ"] = one(r'<p class="pr-q">(.*?)</p>', page)
    p["kidA"] = one(r'<span class="pr-a">(.*?)</span>', page)
    sec = re.search(r'<section[^>]*id="kids".*?</section>', page, re.S)
    p["quiz"] = [{"q": txt(q), "a": txt(a)} for q, a in re.findall(r"<summary>(.*?)</summary><p>(.*?)</p>", sec.group(0) if sec else "", re.S)]
    assert p["summary"] and p["table"] and p["pasuk"], p["slug"]

(ROOT / "Sources/parashot.json").write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
shutil.copy(ASSETS / "widget/weeks.tsv", ROOT / "Sources/weeks.tsv")
print(len(out), "parashot,", sum(len(p["topics"]) for p in out), "topics, questions:", sum(len(p["quiz"]) for p in out),
      ", no aliyot:", [p["slug"] for p in out if not p["aliyot"]])
