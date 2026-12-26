#!/usr/bin/env python3
"""Behavior assertions for Shift in rime_ice (ascii_composer switch_key = commit_code).

Runs against an isolated Rime user directory (copy of %APPDATA%\\Rime without
*.userdb / sync / LOCK). Does not touch the live WeaselServer or its userdb.
Default schema: rime_ice. Exit code 0 only when every assertion passes.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rime_probe import Rime, Runner

# name, key script, expected committed text, expected keys passed through to the app, ascii_mode at end
SCENARIOS = [
    ("shita-mid-shift",         "shita{shift}hello{space}world",       "shita",       "hello world", True),
    ("nihao-mid-shift",         "nihao{shift}hello{space}world",       "nihao",       "hello world", True),
    ("shita-mid-right-shift",   "shita{shift_r}hello{space}world",     "shita",       "hello world", True),
    ("idle-shift",              "{shift}hello{space}world",            "",            "hello world", True),
    ("idle-toggle-back",        "{shift}hello{shift}nihao{space}",     "你好",         "hello",       False),
    ("toggle-back-to-chinese",  "nihao{shift}hello{shift}shijie{space}","nihao世界",    "hello",       False),
    ("long-raw",                "nihaoshijie{shift}hello",             "nihaoshijie", "hello",       True),
    ("backspace-raw",           "nihaox{backspace}{shift}hello",       "nihao",       "hello",       True),
]


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--user-dir", default=os.path.join(os.environ.get("APPDATA", ""), "Rime"),
                    help="isolated Rime user dir (do not point at the live dir)")
    ap.add_argument("--rime-dir", default=None, help="Weasel install dir containing rime.dll")
    ap.add_argument("--schema", default="rime_ice")
    ap.add_argument("--json-out", default="", help="optional path to write the JSON rows")
    args = ap.parse_args()

    r = Rime(args.user_dir, rime_dir=args.rime_dir)
    print("schema before:", r.schema())
    rows = []
    for name, script, exp_commit, exp_through, exp_ascii in SCENARIOS:
        r.dll.RimeClearComposition(r.session)
        r.set_option("ascii_mode", False)
        r.set_option("ascii_punct", False)
        while r.commit():
            pass
        run = Runner(r, args.schema)
        run.run(script)
        st = r.status()
        ctx = r.context()
        commit, through, ascii_end = run.composed, run.typed_through, bool(st.get("is_ascii_mode"))
        ok = (commit == exp_commit and through == exp_through and ascii_end == exp_ascii)
        row = {
            "name": name, "script": script,
            "committed": commit, "through": through, "ascii_end": ascii_end,
            "expected_commit": exp_commit, "expected_through": exp_through,
            "expected_ascii_end": exp_ascii, "ok": ok,
            "preedit": ctx.get("preedit"),
            "candidates": [c["text"] for c in ctx.get("candidates", [])][:5],
        }
        rows.append(row)
        print(("PASS " if ok else "FAIL ") + name + ": " + json.dumps(row, ensure_ascii=False))
    r.close()
    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8") as f:
            json.dump(rows, f, ensure_ascii=False, indent=2)
    failed = [x["name"] for x in rows if not x["ok"]]
    print("RESULT: %d/%d passed%s" % (len(rows) - len(failed), len(rows), ("; failed: " + ", ".join(failed)) if failed else ""))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
