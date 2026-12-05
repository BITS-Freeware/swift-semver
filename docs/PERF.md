# Performance

Recorded on macOS arm64e-apple-macos14.0 with Swift 5.10.

| Benchmark | Count | Time |
|---|---|---|
| Parse | 1,000,000 versions | ~2.85 s (100% ok) |
| Evaluate | 100,000 ranges x 1,000 candidates | ~0.12 s (75,000 matched) |

Full numbers via `swift run Bench`; quick mode via `swift run Bench --quick` (10k parse / 1k eval).
