#!/bin/sh
# Copy to $COORD_ROOT/gate.sh and replace with the project's full gate.
# Run by scripts/final-gate inside the merged scratch worktree.
set -eu
cargo check --workspace --all-targets
cargo test --workspace
