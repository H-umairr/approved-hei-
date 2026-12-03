#!/usr/bin/env python3
"""Turns store/privacy-policy.md (or terms.md) into a self-contained, styled
HTML page for GitHub Pages. Handles the Markdown these files use: headings,
paragraphs, lists, tables, **bold**, `code` and links.

    python3 tool/store/md_to_html.py store/privacy-policy.md store/privacy-policy.html
"""
import html
import re
import sys

CSS = """
:root{--bg:#F2F2F4;--card:#FFFFFF;--ink:#111114;--muted:#5C5C66;--line:#E3E3E8;--accent:#4D6600;--lime:#D4FF3A}
@media (prefers-color-scheme:dark){:root{--bg:#0A0A0C;--card:#17171B;--ink:#F2F2F4;--muted:#A4A4AD;--line:#2A2A30;--accent:#D4FF3A}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.6 "Plus Jakarta Sans",system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
header{background:#111114;color:#fff;padding:40px 16px 32px}
header .wrap{max-width:760px;margin:0 auto}
header .mark{display:inline-block;background:var(--lime);color:#111114;font-weight:800;border-radius:999px;padding:4px 14px;font-size:13px;letter-spacing:.08em}
header h1{margin:14px 0 0;font-size:32px;line-height:1.15;letter-spacing:-.02em}
main{max-width:760px;margin:-16px auto 48px;background:var(--card);border-radius:20px;padding:28px 24px;box-shadow:0 10px 30px rgba(0,0,0,.06)}
h2{font-size:21px;margin:32px 0 8px;letter-spacing:-.01em}
h3{font-size:17px;margin:24px 0 6px}
p,li{color:var(--ink)}
a{color:var(--accent);font-weight:600}
code{background:rgba(127,127,140,.14);padding:1px 6px;border-radius:6px;font-size:.92em}
table{width:100%;border-collapse:collapse;margin:12px 0;font-size:14.5px;display:block;overflow-x:auto}
th,td{text-align:left;vertical-align:top;padding:10px 12px;border-bottom:1px solid var(--line)}
th{font-weight:700;color:var(--muted);font-size:13px;text-transform:uppercase;letter-spacing:.04em}
footer{max-width:760px;margin:0 auto 40px;padding:0 16px;color:var(--muted);font-size:13px}
"""


def inline(text: str) -> str:
    t = html.escape(text, quote=False)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", t)
    t = re.sub(r"\[([^\]]+)\]\((https?://[^)]+)\)", r'<a href="\2">\1</a>', t)
    t = re.sub(r'(?<![">])(https?://[^\s<)]+)', r'<a href="\1">\1</a>', t)
    t = re.sub(r"(?<![\w.])([\w.+-]+@[\w-]+\.[\w.]+)", r'<a href="mailto:\1">\1</a>', t)
    return t


def convert(md: str):
    lines = md.splitlines()
    title = "Approved Hai?"
    out = []
    i = 0
    para = []

    def flush():
        nonlocal para
        if para:
            out.append("<p>" + "<br>".join(inline(p) for p in para) + "</p>")
            para = []

    while i < len(lines):
        line = lines[i].rstrip()
        if line.startswith("# "):
            flush()
            title = line[2:].strip()
        elif line.startswith("## ") or line.startswith("### "):
            flush()
            level = 2 if line.startswith("## ") else 3
            out.append(f"<h{level}>{inline(line[level + 1:].strip())}</h{level}>")
        elif line.startswith("|"):
            flush()
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            head, body = rows[0], [r for r in rows[1:] if not set("".join(r)) <= set("-: ")]
            out.append("<table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in head) + "</tr></thead><tbody>")
            for r in body:
                out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>")
            out.append("</tbody></table>")
            continue
        elif re.match(r"^(- |\d+\. )", line):
            flush()
            ordered = bool(re.match(r"^\d+\. ", line))
            tag = "ol" if ordered else "ul"
            out.append(f"<{tag}>")
            while i < len(lines) and re.match(r"^(- |\d+\. )", lines[i]):
                out.append("<li>" + inline(re.sub(r"^(- |\d+\. )", "", lines[i]).strip()) + "</li>")
                i += 1
            out.append(f"</{tag}>")
            continue
        elif not line.strip():
            flush()
        else:
            para.append(line.strip())
        i += 1
    flush()
    return title, "\n".join(out)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    title, body = convert(open(src, encoding="utf-8").read())
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(title)} for the Approved Hai? Android app.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style>
</head>
<body>
<header><div class="wrap"><span class="mark">APPROVED HAI?</span><h1>{html.escape(title.replace('Approved Hai? — ', ''))}</h1></div></header>
<main>
{body}
</main>
<footer>Approved Hai? is an independent app. It is not affiliated with PTA, FBR, Pakistan Customs or any government body.</footer>
</body>
</html>
"""
    open(dst, "w", encoding="utf-8").write(page)
    print(f"wrote {dst}")


if __name__ == "__main__":
    main()
