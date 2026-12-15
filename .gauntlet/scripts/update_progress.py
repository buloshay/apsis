#!/usr/bin/env python3
"""
Regenerates .gauntlet/progress.html (live visual dashboard) and GAUNTLET_PROGRESS.md
from audit_report.json and gauntlet_log.json.
"""
import json
import os
from datetime import datetime

ROOT = "/Users/xia/mobile_project/apsis"
AUDIT_PATH = os.path.join(ROOT, ".gauntlet", "audit_report.json")
LOG_PATH = os.path.join(ROOT, ".gauntlet", "gauntlet_log.json")
HTML_OUT = os.path.join(ROOT, ".gauntlet", "progress.html")
MD_OUT = os.path.join(ROOT, "GAUNTLET_PROGRESS.md")

def load_json(path, default):
    if os.path.exists(path):
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    return default

def main():
    audit = load_json(AUDIT_PATH, {
        "production_files": 0, "production_total_lines": 0, "production_code_lines": 0,
        "test_files": 0, "test_total_lines": 0, "all_swift_lines": 0,
        "cn_doc_coverage_pct": 0.0, "pub_members_doc_pct": 0.0, "duplicate_ratio_pct": 0.0,
        "ui_cjk_leak_count": 0, "unchecked_sendable_count": 0, "modules": {}
    })
    log = load_json(LOG_PATH, {
        "build_status": "INITIALIZING",
        "test_status": "PENDING",
        "rounds": [],
        "captures": []
    })

    prod_lines = audit.get("production_total_lines", 0)
    pct = min(100.0, (prod_lines / 80000.0) * 100.0)
    now_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    rows_html = ""
    for r in log.get("rounds", []):
        v = r.get("verdict", "")
        badge_cls = "win" if ("WIN" in v or "PASS" in v) else "lose"
        rows_html += f"""
        <tr>
          <td><strong>{r.get('piece','')}</strong></td>
          <td>R{r.get('round',1)}</td>
          <td><span class="badge {badge_cls}">{v}</span></td>
          <td>{r.get('comparison','')}</td>
          <td>{r.get('biggest_gap','')}</td>
          <td>{r.get('action_taken','')}</td>
        </tr>"""

    mod_rows = ""
    for m, s in audit.get("modules", {}).items():
        mod_rows += f"<tr><td><code>{m}</code></td><td>{s['files']}</td><td>{s['total']:,}</td><td>{s['code']:,}</td><td>{s['doc_comments']:,}</td></tr>"

    caps_html = ""
    for c in log.get("captures", []):
        rel_path = os.path.relpath(c["path"], os.path.dirname(HTML_OUT))
        caps_html += f"""
        <div class="shot-card">
          <div class="shot-label">{c.get('label','')}</div>
          <img src="{rel_path}" alt="{c.get('label','')}" />
        </div>"""

    html = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta http-equiv="refresh" content="15" />
<title>Apsis — Gauntlet Loop Live Progress</title>
<style>
  :root {{ --bg:#070B14; --card:#0E1525; --border:#23304A; --ink:#F4F0E6; --muted:#97A4BE; --gold:#F4B852; --emerald:#3CD39A; --coral:#F76E6E; --cyan:#4BD8F0; }}
  body {{ margin:0; padding:28px; font-family:-apple-system,BlinkMacSystemFont,"SF Pro Text",sans-serif; background:var(--bg); color:var(--ink); }}
  h1 {{ font-family:Georgia,serif; margin:0 0 6px; font-size:28px; letter-spacing:-0.01em; }}
  .sub {{ color:var(--muted); margin-bottom:24px; font-size:13px; }}
  .grid {{ display:grid; grid-template-columns:repeat(auto-fit,minmax(200px,1fr)); gap:14px; margin-bottom:24px; }}
  .stat {{ background:var(--card); border:1px solid var(--border); border-radius:14px; padding:16px; }}
  .stat .k {{ color:var(--muted); font-size:11px; text-transform:uppercase; letter-spacing:0.07em; }}
  .stat .v {{ font-size:25px; font-weight:700; margin-top:6px; font-variant-numeric:tabular-nums; }}
  .bar-wrap {{ background:#172136; border-radius:99px; height:10px; overflow:hidden; margin-top:10px; }}
  .bar-fill {{ background:linear-gradient(90deg,var(--gold),var(--cyan),var(--emerald)); height:100%; width:{pct:.1f}%; }}
  table {{ width:100%; border-collapse:collapse; background:var(--card); border:1px solid var(--border); border-radius:14px; overflow:hidden; margin-bottom:24px; }}
  th, td {{ padding:11px 14px; text-align:left; border-bottom:1px solid var(--border); font-size:13px; vertical-align:top; }}
  th {{ color:var(--muted); font-weight:600; background:#0A101D; }}
  .badge {{ padding:3px 9px; border-radius:99px; font-size:11px; font-weight:700; white-space:nowrap; }}
  .badge.win {{ background:rgba(60,211,154,0.16); color:var(--emerald); border:1px solid rgba(60,211,154,0.4); }}
  .badge.lose {{ background:rgba(247,110,110,0.16); color:var(--coral); border:1px solid rgba(247,110,110,0.4); }}
  .shots {{ display:grid; grid-template-columns:repeat(auto-fill,minmax(240px,1fr)); gap:14px; }}
  .shot-card {{ background:var(--card); border:1px solid var(--border); border-radius:12px; padding:10px; }}
  .shot-label {{ font-size:12px; color:var(--muted); margin-bottom:8px; font-weight:600; }}
  .shot-card img {{ width:100%; border-radius:8px; display:block; }}
</style>
</head>
<body>
  <h1>Apsis — Gauntlet Loop vs. Sky Guide &amp; Brilliant</h1>
  <div class="sub">Updated {now_str} • Target: &gt;80,000 non-padded Swift lines • Blind A/B comparison vs. live Sky Guide &amp; Brilliant iOS/iPadOS screens</div>

  <div class="grid">
    <div class="stat">
      <div class="k">Production Swift Lines</div>
      <div class="v">{prod_lines:,} <span style="font-size:14px;color:var(--muted)">/ 80,000</span></div>
      <div class="bar-wrap"><div class="bar-fill"></div></div>
    </div>
    <div class="stat"><div class="k">All Swift (incl. Tests)</div><div class="v">{audit.get('all_swift_lines',0):,}</div></div>
    <div class="stat"><div class="k">CN Type / Member Docs</div><div class="v">{audit.get('cn_doc_coverage_pct',0):.1f}% / {audit.get('pub_members_doc_pct',0):.1f}%</div></div>
    <div class="stat"><div class="k">Duplicate Block Ratio</div><div class="v">{audit.get('duplicate_ratio_pct',0):.2f}%</div></div>
    <div class="stat"><div class="k">Build / Tests</div><div class="v" style="font-size:15px">{log.get('build_status')} / {log.get('test_status')}</div></div>
  </div>

  <h2>Gauntlet Blind Critic Rounds</h2>
  <table>
    <thead><tr><th>Piece</th><th>Round</th><th>Verdict</th><th>Comparison Pair</th><th>Single Biggest Gap</th><th>Action</th></tr></thead>
    <tbody>{rows_html or '<tr><td colspan="6" style="color:var(--muted)">No rounds logged yet.</td></tr>'}</tbody>
  </table>

  <h2>Module Scale &amp; Quality Breakdown</h2>
  <table>
    <thead><tr><th>Module</th><th>Files</th><th>Total Lines</th><th>Code Lines</th><th>Doc Comment Lines</th></tr></thead>
    <tbody>{mod_rows or '<tr><td colspan="5" style="color:var(--muted)">No Swift modules audited yet.</td></tr>'}</tbody>
  </table>

  <h2>Latest Simulator Captures (Dark &amp; Light)</h2>
  <div class="shots">{caps_html or '<div style="color:var(--muted)">No captures yet.</div>'}</div>
</body>
</html>"""
    with open(HTML_OUT, "w", encoding="utf-8") as f:
        f.write(html)

    md = [
        "# Apsis Gauntlet Loop Progress",
        f"- **Updated**: {now_str}",
        f"- **Production Swift**: `{prod_lines:,}` / `80,000` lines ({pct:.1f}%) across `{audit.get('production_files',0)}` files",
        f"- **Combined Swift (with Tests)**: `{audit.get('all_swift_lines',0):,}` lines",
        f"- **Chinese `///` Coverage**: Types `{audit.get('cn_doc_coverage_pct',0):.1f}%` | Public Members `{audit.get('pub_members_doc_pct',0):.1f}%`",
        f"- **Duplicate Block Ratio**: `{audit.get('duplicate_ratio_pct',0):.2f}%`",
        f"- **UI CJK Leaks / @unchecked Sendable**: `{audit.get('ui_cjk_leak_count',0)}` / `{audit.get('unchecked_sendable_count',0)}`",
        f"- **Build / Test Status**: `{log.get('build_status')}` / `{log.get('test_status')}`",
        "",
        "## Gauntlet Rounds",
        "| Piece | Round | Verdict | Comparison | Biggest Gap | Action |",
        "|---|---|---|---|---|---|",
    ]
    for r in log.get("rounds", []):
        md.append(f"| {r.get('piece','')} | R{r.get('round',1)} | {r.get('verdict','')} | {r.get('comparison','')} | {r.get('biggest_gap','')} | {r.get('action_taken','')} |")
    with open(MD_OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(md) + "\n")

    print(f"Updated {HTML_OUT} and {MD_OUT}")

if __name__ == "__main__":
    main()
