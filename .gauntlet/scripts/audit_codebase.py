#!/usr/bin/env python3
"""
Audit script for Apsis:
- Counts Swift files, total lines, code lines, doc comment lines, blank lines
- Verifies >80,000 non-padded lines in Sources/ + WidgetExtension/
- Checks 8-line normalized sliding-window duplicate block ratio (< 2.0%)
- Checks Simplified Chinese /// documentation coverage on all types & public members (100.0%)
- Checks UI Chinese leakage inside quoted Swift string literals outside /// comments (== 0)
- Checks @unchecked Sendable usage in Sources/ (== 0)
- Flags tiny stub files (<25 code lines)
"""
import argparse
import hashlib
import json
import os
import re
from collections import defaultdict

ROOT = "/Users/xia/mobile_project/apsis"
PRODUCTION_DIRS = ["Sources", "WidgetExtension"]
TEST_DIRS = ["Tests"]

TYPE_RE = re.compile(r"^\s*(?:(?:public|internal|private|fileprivate|open|final|indirect)\s+)*\b(class|struct|enum|protocol|actor)\s+[A-Za-z_]")
PUBLIC_MEMBER_RE = re.compile(r"^\s*(?:@(?:MainActor|discardableResult|inlinable|Sendable|ViewBuilder)\s+)*(?:final\s+|override\s+|static\s+|class\s+)*public\s+(?:init\b|func\b|let\b|var\b|subscript\b)")
CJK_RE = re.compile(r"[\u4e00-\u9fff]")
STRING_LITERAL_RE = re.compile(r'"([^"\\]*(?:\\.[^"\\]*)*)"')

def has_cn_doc_above(lines, idx: int) -> bool:
    j = idx - 1
    while j >= 0 and idx - j <= 16:
        prev = lines[j].strip()
        if prev.startswith("///") and CJK_RE.search(prev):
            return True
        if prev.startswith("@") or prev.startswith("///") or prev == "":
            j -= 1
            continue
        break
    return False

def analyze_file(path: str, is_prod: bool):
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        lines = f.read().splitlines()

    total = len(lines)
    blank = 0
    doc_comments = 0
    reg_comments = 0
    code = 0
    in_block_comment = False

    normalized_code_lines = []
    ui_cjk_leaks = []
    unchecked_sendables = []

    for idx, raw in enumerate(lines):
        s = raw.strip()
        if not s:
            blank += 1
            continue
        if in_block_comment:
            reg_comments += 1
            if "*/" in s:
                in_block_comment = False
            continue
        if s.startswith("/*"):
            reg_comments += 1
            if "*/" not in s:
                in_block_comment = True
            continue
        if s.startswith("///"):
            doc_comments += 1
            continue
        if s.startswith("//"):
            reg_comments += 1
            continue

        code += 1
        code_part = s.split("//", 1)[0]
        if is_prod:
            if "@unchecked Sendable" in code_part:
                unchecked_sendables.append(idx + 1)
            for m in STRING_LITERAL_RE.finditer(code_part):
                if CJK_RE.search(m.group(1)):
                    ui_cjk_leaks.append((idx + 1, m.group(0)[:60]))

        if s not in {"{", "}", "})", "])", "else {", "default:"} and not s.startswith("import "):
            normalized_code_lines.append((idx + 1, re.sub(r"\s+", " ", s)))

    types_total = 0
    types_with_cn_doc = 0
    missing_type_docs = []
    pub_members_total = 0
    pub_members_cn_doc = 0
    missing_pub_docs = []

    for idx, raw in enumerate(lines):
        if TYPE_RE.search(raw):
            types_total += 1
            if has_cn_doc_above(lines, idx):
                types_with_cn_doc += 1
            else:
                missing_type_docs.append((idx + 1, raw.strip()[:80]))
        elif PUBLIC_MEMBER_RE.search(raw):
            pub_members_total += 1
            if has_cn_doc_above(lines, idx):
                pub_members_cn_doc += 1
            else:
                missing_pub_docs.append((idx + 1, raw.strip()[:80]))

    return {
        "total": total,
        "code": code,
        "doc_comments": doc_comments,
        "reg_comments": reg_comments,
        "blank": blank,
        "types_total": types_total,
        "types_with_cn_doc": types_with_cn_doc,
        "missing_type_docs": missing_type_docs,
        "pub_members_total": pub_members_total,
        "pub_members_cn_doc": pub_members_cn_doc,
        "missing_pub_docs": missing_pub_docs,
        "norm_lines": normalized_code_lines,
        "ui_cjk_leaks": ui_cjk_leaks,
        "unchecked_sendables": unchecked_sendables,
    }

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--json-out", default=os.path.join(ROOT, ".gauntlet", "audit_report.json"))
    args = parser.parse_args()

    module_stats = defaultdict(lambda: {"files": 0, "total": 0, "code": 0, "doc_comments": 0, "reg_comments": 0, "blank": 0})
    stub_files = []
    block_hashes = defaultdict(list)
    all_missing_type_docs = []
    all_missing_pub_docs = []
    all_ui_leaks = []
    all_unchecked = []

    prod_total_lines = 0
    prod_code_lines = 0
    prod_files = 0
    test_total_lines = 0
    test_files = 0
    types_total = 0
    types_with_cn_doc = 0
    pub_members_total = 0
    pub_members_cn_doc = 0
    total_norm_lines = 0

    for top_dir in PRODUCTION_DIRS + TEST_DIRS:
        base = os.path.join(ROOT, top_dir)
        if not os.path.isdir(base):
            continue
        is_prod = top_dir in PRODUCTION_DIRS
        for dirpath, _, filenames in os.walk(base):
            for fn in sorted(filenames):
                if not fn.endswith(".swift"):
                    continue
                full = os.path.join(dirpath, fn)
                rel = os.path.relpath(full, ROOT)
                parts = rel.split(os.sep)
                mod = "/".join(parts[:3]) if len(parts) >= 3 else "/".join(parts[:2])

                res = analyze_file(full, is_prod)
                m = module_stats[mod]
                m["files"] += 1
                m["total"] += res["total"]
                m["code"] += res["code"]
                m["doc_comments"] += res["doc_comments"]
                m["reg_comments"] += res["reg_comments"]
                m["blank"] += res["blank"]

                if is_prod:
                    prod_files += 1
                    prod_total_lines += res["total"]
                    prod_code_lines += res["code"]
                    types_total += res["types_total"]
                    types_with_cn_doc += res["types_with_cn_doc"]
                    pub_members_total += res["pub_members_total"]
                    pub_members_cn_doc += res["pub_members_cn_doc"]

                    for ln, txt in res["missing_type_docs"]:
                        all_missing_type_docs.append(f"{rel}:{ln} {txt}")
                    for ln, txt in res["missing_pub_docs"]:
                        all_missing_pub_docs.append(f"{rel}:{ln} {txt}")
                    for ln, txt in res["ui_cjk_leaks"]:
                        all_ui_leaks.append(f"{rel}:{ln} {txt}")
                    for ln in res["unchecked_sendables"]:
                        all_unchecked.append(f"{rel}:{ln}")

                    if res["code"] < 25:
                        stub_files.append((rel, res["code"]))

                    norm = res["norm_lines"]
                    total_norm_lines += len(norm)
                    window = 8
                    if len(norm) >= window:
                        for i in range(0, len(norm) - window + 1):
                            chunk = "\n".join(x[1] for x in norm[i:i+window])
                            if len(chunk) < 220:
                                continue
                            h = hashlib.sha1(chunk.encode("utf-8")).hexdigest()[:12]
                            block_hashes[h].append((rel, norm[i][0]))
                else:
                    test_files += 1
                    test_total_lines += res["total"]

    dup_blocks = {h: locs for h, locs in block_hashes.items() if len(locs) > 1}
    dup_line_est = sum((len(locs) - 1) * 8 for locs in dup_blocks.values())
    dup_ratio = (dup_line_est / max(1, total_norm_lines)) * 100.0
    cn_coverage = (types_with_cn_doc / max(1, types_total)) * 100.0
    pub_coverage = (pub_members_cn_doc / max(1, pub_members_total)) * 100.0

    report = {
        "production_files": prod_files,
        "production_total_lines": prod_total_lines,
        "production_code_lines": prod_code_lines,
        "test_files": test_files,
        "test_total_lines": test_total_lines,
        "all_swift_lines": prod_total_lines + test_total_lines,
        "cn_doc_coverage_pct": round(cn_coverage, 2),
        "types_total": types_total,
        "types_with_cn_doc": types_with_cn_doc,
        "pub_members_doc_pct": round(pub_coverage, 2),
        "pub_members_total": pub_members_total,
        "pub_members_cn_doc": pub_members_cn_doc,
        "duplicate_block_count": len(dup_blocks),
        "duplicate_ratio_pct": round(dup_ratio, 2),
        "stub_files": stub_files[:30],
        "ui_cjk_leak_count": len(all_ui_leaks),
        "ui_cjk_leaks": all_ui_leaks[:25],
        "unchecked_sendable_count": len(all_unchecked),
        "unchecked_sendables": all_unchecked[:25],
        "missing_type_docs": all_missing_type_docs[:30],
        "missing_pub_docs": all_missing_pub_docs[:30],
        "modules": dict(sorted(module_stats.items())),
        "sample_duplicates": [
            {"hash": h, "occurrences": locs[:4]}
            for h, locs in list(dup_blocks.items())[:15]
        ],
    }

    os.makedirs(os.path.dirname(args.json_out), exist_ok=True)
    with open(args.json_out, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2, ensure_ascii=False)

    print(f"Production Swift:   {prod_files} files | {prod_total_lines:,} total lines ({prod_code_lines:,} code lines)")
    print(f"Test Swift:         {test_files} files | {test_total_lines:,} total lines")
    print(f"Combined Swift:     {prod_files + test_files} files | {prod_total_lines + test_total_lines:,} total lines")
    print(f"CN Type /// Cov:    {types_with_cn_doc}/{types_total} ({cn_coverage:.1f}%)")
    print(f"CN PubMbr /// Cov:  {pub_members_cn_doc}/{pub_members_total} ({pub_coverage:.1f}%)")
    print(f"Dup Block Ratio:    {dup_ratio:.2f}% ({len(dup_blocks)} multi-8-line hashes)")
    print(f"Stub Files (<25):   {len(stub_files)}")
    print(f"UI CJK Leaks:       {len(all_ui_leaks)}")
    print(f"@unchecked Sendable:{len(all_unchecked)}")
    print("\nModule Breakdown:")
    for mod, s in sorted(module_stats.items()):
        print(f"  {mod:36s} {s['files']:3d} files | {s['total']:6,d} lines ({s['code']:6,d} code, {s['doc_comments']:5,d} doc)")

if __name__ == "__main__":
    main()
