#!/usr/bin/env python3
"""Convert dtolnay/semver's tests/test_version_req.rs into JSON under
Tests/Conformance/cargo-semver/. Run from the repo root:
  python3 scripts/convert-semver-cargo.py <path-to-semver-checkout>
"""
import json, re, sys
from pathlib import Path

src = sys.argv[1]
text = Path(src, 'tests', 'test_version_req.rs').read_text()
text = re.sub(r'//[^\n]*', '', text)

segs = re.split(r'let ref r = req\(', text)
rows = []
for seg in segs[1:]:
    m = re.match(r'\s*"((?:[^"\\]|\\.)*)"', seg)
    if not m:
        continue
    req = m.group(1)
    body = seg[m.end():]
    body = re.split(r'(?=let ref r = req\(|for s in|#\[|\Z)', body, flags=re.S)[0]
    all_m = re.search(r'assert_match_all\(\s*r\s*,\s*&\[(.*?)\]', body, re.S)
    none_m = re.search(r'assert_match_none\(\s*r\s*,\s*&\[(.*?)\]', body, re.S)
    all_l = re.findall(r'"((?:[^"\\]|\\.)*)"', all_m.group(1)) if all_m else []
    none_l = re.findall(r'"((?:[^"\\]|\\.)*)"', none_m.group(1)) if none_m else []
    if all_l or none_l:
        rows.append({'req': req, 'matches': all_l, 'doesNotMatch': none_l})

out = Path('Tests/Conformance/cargo-semver/requirements.json')
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(json.dumps(rows, indent=2))
print(f'wrote {out}: {len(rows)} requirements, '
      f'{sum(len(r["matches"]) for r in rows)} match cases, '
      f'{sum(len(r["doesNotMatch"]) for r in rows)} no-match cases')
