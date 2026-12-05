# cargo-semver conformance fixtures

These JSON files are converted from the test fixtures of the
[dtolnay/semver](https://github.com/dtolnay/semver) crate
(`tests/test_version_req.rs`).

- Upstream repository: `https://github.com/dtolnay/semver`
- Upstream commit: `280ebcb6edac3aa4cdc545dbff8a26c5ac4861fe`
- License: MIT (Copyright (c) 2018-2025 Tom Harding)
- Conversion script: `scripts/convert-semver-cargo.py`

To redo the conversion, clone the repository at the commit above and run:

```
python3 scripts/convert-semver-cargo.py <path-to-semver-checkout>
```

## Files

| File | Row shape |
| --- | --- |
| `requirements.json` | `[{ "req": "<requirement>", "matches": ["<version>", ...], "doesNotMatch": ["<version>", ...] }]` |
