#!/bin/sh
# Runs the same checks that CI runs. Must pass before every push.
set -eu

# Build the library and the tests.
swift build --build-tests

# Run the full test suite (smoke + conformance + fuzz).
swift test

# Benchmark in quick mode (full run: swift run Bench).
swift run Bench --quick
