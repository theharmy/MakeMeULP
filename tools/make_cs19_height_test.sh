#!/usr/bin/env bash
# Export a Chicago Steno 19.05 ULP height test set.
#
# Prints the same cap at three ulpHeightLift values so you can compare
# printability:
#   0.0 = minZ / thinnest (expected to be fragile)
#   0.5 = minimum reliable-ish
#   1.0 = recommended default
#
# Usage:
#   ./tools/make_cs19_height_test.sh [output-dir]
#
# Requires the same environment as tools/export_ulp.py:
#   nix-shell -p openscad python3Packages.trimesh python3Packages.manifold3d \
#     python3Packages.scipy python3Packages.networkx --run \
#     './tools/make_cs19_height_test.sh'

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="$ROOT/profiles/ULP_Chicago_Steno.scad"
OUT="${1:-$ROOT/exports/cs19_height_test}"

mkdir -p "$OUT"

for lift in 0.0 0.5 1.0; do
    python3 "$ROOT/tools/export_ulp.py" \
        --define "ulpHeightLift=$lift" \
        "$PROFILE" \
        "$OUT/cs19_lift${lift}.stl"
done
