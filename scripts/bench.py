#!/usr/bin/env python
"""Dictionary / candidate-quality benchmark for the local Rime install.

For every case in cases.json: reset state, type the pinyin letters one by one,
then walk the candidate menu page by page (Page_Down) up to --pages pages and
record where the expected text appears.

Metrics: top1 rate, first-page rate, MRR, mean candidate rank, mean keystrokes
to commit the expected text (len(input) + page flips + 1 selection key),
and per-category breakdown. Output is JSON (also written to --out).
"""
import argparse
import hashlib
import json
import os
import statistics
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rime_probe import Rime  # noqa: E402

BENCH = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(BENCH)
PAGE_DOWN = 0xFF56
PAGE_UP = 0xFF55


def reset(r):
    r.dll.RimeClearComposition(r.session)
    r.set_option("ascii_mode", False)
    r.set_option("ascii_punct", False)
    r.commit()  # drain
    st = r.status()
    return st


def run_case(r, case, max_pages):
    st0 = reset(r)
    composed = ""
    typed_through = []
    handled_log = []
    for ch in case["input"]:
        code = ord(ch)
        handled = r.key(code, 0)
        handled_log.append(handled)
        c = r.commit()
        if c:
            composed += c
        if not handled and ch.isprintable():
            typed_through.append(ch)
    first_ctx = r.context()
    page_size = first_ctx.get("page_size") or 5
    candidates = []
    all_texts = []
    pages = []
    flips = 0
    for p in range(max_pages):
        ctx = r.context()
        texts = [c["text"] for c in ctx.get("candidates", [])]
        pages.append({"page_no": ctx.get("page_no"), "texts": texts,
                      "preview": ctx.get("preview", "")})
        if p == 0:
            candidates = texts[:]
        all_texts.extend(texts)
        if ctx.get("is_last_page", True):
            break
        if p + 1 >= max_pages:
            break
        # stop flipping once found on this page
        if case["expected"] in texts:
            break
        handled = r.key(PAGE_DOWN, 0)
        if not handled:
            break
        flips += 1
    rank = None
    flips_needed = 0
    for i, t in enumerate(all_texts):
        if t == case["expected"]:
            rank = i + 1  # 1-based
            flips_needed = i // page_size
            break
    top1 = bool(candidates) and candidates[0] == case["expected"]
    first_page = case["expected"] in candidates[:page_size]
    # clean up composition for next case
    r.dll.RimeClearComposition(r.session)
    r.commit()
    return {
        "id": case["id"], "cat": case["cat"], "input": case["input"],
        "expected": case["expected"], "note": case.get("note", ""),
        "preedit": first_ctx.get("preedit", ""),
        "page_size": page_size,
        "first_page_candidates": candidates[:page_size],
        "pages_fetched": len(pages),
        "rank": rank,
        "top1": top1,
        "first_page": first_page,
        "mrr": (1.0 / rank) if rank else 0.0,
        "keystrokes": (len(case["input"]) + flips_needed + 1) if rank else None,
        "type_through": "".join(typed_through),
        "handled_all": all(handled_log),
        "schema_after": r.status().get("schema_id", ""),
    }


def summarize(rows):
    n = len(rows)
    if not n:
        return {}
    ranks = [r["rank"] for r in rows if r["rank"]]
    keys = [r["keystrokes"] for r in rows if r["keystrokes"] is not None]
    return {
        "n": n,
        "top1": sum(r["top1"] for r in rows),
        "top1_rate": round(sum(r["top1"] for r in rows) / n, 4),
        "first_page": sum(r["first_page"] for r in rows),
        "first_page_rate": round(sum(r["first_page"] for r in rows) / n, 4),
        "found_any_page": len(ranks),
        "found_rate": round(len(ranks) / n, 4),
        "mrr": round(sum(r["mrr"] for r in rows) / n, 4),
        "mean_rank_found": round(statistics.mean(ranks), 2) if ranks else None,
        "mean_keystrokes_found": round(statistics.mean(keys), 2) if keys else None,
        "misses": [f'{r["id"]}:{r["input"]}->{r["expected"]} (top3={r["first_page_candidates"][:3]})'
                   for r in rows if not r["first_page"]],
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--user-dir",
                    default=os.path.join(os.environ.get("APPDATA", ""), "Rime"),
                    help="Rime user dir (use an isolated copy, not the live config)")
    ap.add_argument("--rime-dir", default=None,
                    help="Weasel install dir containing rime.dll; auto-detected if omitted")
    ap.add_argument("--schema", default="luna_pinyin_simp")
    ap.add_argument("--cases", default=os.path.join(REPO_ROOT, "bench", "cases.json"))
    ap.add_argument("--label", default="baseline")
    ap.add_argument("--pages", type=int, default=5)
    ap.add_argument("--out", default=None)
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--only", default="", help="comma separated case ids")
    args = ap.parse_args()

    with open(args.cases, "r", encoding="utf-8") as f:
        raw = f.read()
    cases = json.loads(raw)
    if args.only:
        ids = set(args.only.split(","))
        cases = [c for c in cases if c["id"] in ids]

    t0 = time.time()
    r = Rime(args.user_dir, log_dir=os.path.join(REPO_ROOT, "logs", args.label),
             rime_dir=args.rime_dir)
    ok = r.select(args.schema)
    time.sleep(0.2)
    status = r.status()
    rows = []
    for case in cases:
        row = run_case(r, case, args.pages)
        rows.append(row)
        if args.verbose:
            print(json.dumps({k: row[k] for k in ("id", "input", "expected", "preedit",
                                                   "first_page_candidates", "rank", "top1")},
                             ensure_ascii=False))
    overall = summarize(rows)
    cats = {}
    for cat in sorted({r["cat"] for r in rows}):
        cats[cat] = summarize([x for x in rows if x["cat"] == cat])
    result = {
        "label": args.label,
        "ts": time.strftime("%Y-%m-%d %H:%M:%S"),
        "user_dir": os.path.abspath(args.user_dir),
        "schema_requested": args.schema,
        "schema_selected": ok,
        "schema_status": status.get("schema_id"),
        "schema_name": status.get("schema_name"),
        "cases_sha256": hashlib.sha256(raw.encode("utf-8")).hexdigest(),
        "elapsed_s": round(time.time() - t0, 2),
        "overall": overall,
        "categories": cats,
        "rows": rows,
    }
    r.close()
    out = args.out or os.path.join(REPO_ROOT, "bench", "results", args.label + ".json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=1)
    print(json.dumps({"label": result["label"], "schema": result["schema_status"],
                      "overall": {k: overall[k] for k in ("n", "top1_rate", "first_page_rate",
                                                         "found_rate", "mrr",
                                                         "mean_keystrokes_found")},
                      "categories": {k: {kk: v[kk] for kk in ("n", "top1_rate", "first_page_rate",
                                                              "mrr")} for k, v in cats.items()},
                      "out": out}, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
