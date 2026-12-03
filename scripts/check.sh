#!/bin/sh
# Runs the same checks that CI runs. Must pass before every push.
set -eu

# Build the library and the tests.
swift build --build-tests

# Run the full test suite (smoke + conformance).
swift test
