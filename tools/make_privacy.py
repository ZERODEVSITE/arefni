"""Builds PRIVACY_POLICY.md and docs/privacy-policy.html from lib/privacy_text.dart (single source of truth)."""
import re, os, html
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(root, 'lib/privacy_text.dart'), encoding='utf-8').read()
pat = re.compile(r"Sec\('((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)'\)", re.S)
def un(s): return s.replace("\\n", "\n").replace("\\'", "'")
secs = [(un(a), un(b)) for a, b in pat.findall(src)]
title, updated, rest = secs[0], secs[1], secs[2:]
pairs = [(rest[i], rest[i + 1]) for i in range(0, len(rest), 2)]

md = ["# عرّفني (Arefni) - سياسة الخصوصية / Privacy Policy", "", f"{updated[0]}  |  {updated[1]}", ""]
for h, b in pairs:
    md += [f"## {h[0]}  /  {h[1]}", "", b[0], "", b[1], ""]
open(os.path.join(root, 'PRIVACY_POLICY.md'), 'w', encoding='utf-8').write("\n".join(md))

def paras(t): return ''.join(f'<p>{html.escape(x)}</p>' for x in t.split('\n'))
body = ''
for h, b in pairs:
    body += f'<section><h2><span dir="rtl">{html.escape(h[0])}</span> <small>{html.escape(h[1])}</small></h2><div dir="rtl" lang="ar">{paras(b[0])}</div><div dir="ltr" lang="en">{paras(b[1])}</div></section>'
page = f'''<!doctype html>
<html lang="ar"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Arefni - Privacy Policy / سياسة الخصوصية</title>
<style>
:root{{--bg:#010207;--text:#e6edf7;--muted:#8a97ad;--blue:#3b82f6;--card:rgba(255,255,255,.05);--edge:rgba(255,255,255,.12)}}
body{{margin:0;background:radial-gradient(900px 500px at 10% -10%,rgba(29,78,216,.35),transparent),radial-gradient(700px 500px at 100% 40%,rgba(29,78,216,.2),transparent),var(--bg);color:var(--text);font-family:Cairo,system-ui,sans-serif;line-height:1.7}}
main{{max-width:820px;margin:0 auto;padding:32px 18px 60px}}
h1{{font-size:28px;margin:0 0 4px}} .meta{{color:var(--muted);margin-bottom:22px}}
section{{background:var(--card);border:1px solid var(--edge);border-radius:22px;padding:18px 20px;margin:14px 0;backdrop-filter:blur(12px)}}
h2{{color:var(--blue);font-size:18px;margin:0 0 8px}} h2 small{{color:var(--muted);font-weight:400;font-size:13px;margin-inline-start:8px}}
p{{margin:6px 0}} [lang=en]{{color:#cfd9ea;border-top:1px dashed var(--edge);margin-top:10px;padding-top:8px}}
</style></head><body><main>
<h1>عرّفني (Arefni) - سياسة الخصوصية / Privacy Policy</h1>
<div class="meta">{html.escape(updated[0])} &nbsp;|&nbsp; {html.escape(updated[1])}</div>
{body}
</main></body></html>'''
os.makedirs(os.path.join(root, 'docs'), exist_ok=True)
open(os.path.join(root, 'docs/privacy-policy.html'), 'w', encoding='utf-8').write(page)
print('privacy files written:', len(pairs), 'sections')
