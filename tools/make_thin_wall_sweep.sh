#!/usr/bin/env bash
# Generate the thin-top-wall height test matrix:
#   SC Alpha, SC Convex, and mnhttn at nominal vertical top walls 0.9 / 0.8 / 0.7 mm.
# Values are chosen to hit the targets with the current smooth height scaling.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/stl/ULP_ThinWall_Test}"
mkdir -p "$OUT"
cd "$ROOT"

export_one() {
    local profile="$1" knob="$2" value="$3" out="$4"
    shift 4
    python3 tools/export_ulp.py "$profile" "$out" --define "${knob}=${value}" "$@"
}

# SC Alpha (default keyID 1; values calibrated after SC edge/corner relief)
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -0.95 "$OUT/sc_alpha_wall090.stl"
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -1.16 "$OUT/sc_alpha_wall080.stl"
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -1.36 "$OUT/sc_alpha_wall070.stl"

# SC Convex (default keyID 1; values calibrated after SC edge/corner relief)
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -1.62 "$OUT/sc_convex_wall090.stl" --define 'variant="Convex"'
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -1.76 "$OUT/sc_convex_wall080.stl" --define 'variant="Convex"'
export_one profiles/ULP_Subliminal_Contradiction.scad ulpHeightLift -1.90 "$OUT/sc_convex_wall070.stl" --define 'variant="Convex"'

# mnhttn
export_one profiles/ULP_mnhttn.scad mnhttn_height_trim 0.00 "$OUT/mnhttn_wall090.stl"
export_one profiles/ULP_mnhttn.scad mnhttn_height_trim 0.09 "$OUT/mnhttn_wall080.stl"
export_one profiles/ULP_mnhttn.scad mnhttn_height_trim 0.20 "$OUT/mnhttn_wall070.stl"

# Very-low-wall experimental presets via top_wall_mode
export_mode() {
    local profile="$1" mode="$2" out="$3"
    shift 3
    python3 tools/export_ulp.py "$profile" "$out" --define "top_wall_mode=\"${mode}\"" "$@"
}
export_mode profiles/ULP_Subliminal_Contradiction.scad 0.5mm "$OUT/sc_alpha_wall050.stl"
export_mode profiles/ULP_Subliminal_Contradiction.scad 0.4mm "$OUT/sc_alpha_wall040.stl"
export_mode profiles/ULP_Subliminal_Contradiction.scad 0.5mm "$OUT/sc_convex_wall050.stl" --define 'variant="Convex"'
export_mode profiles/ULP_Subliminal_Contradiction.scad 0.4mm "$OUT/sc_convex_wall040.stl" --define 'variant="Convex"'
export_mode profiles/ULP_mnhttn.scad 0.5mm "$OUT/mnhttn_wall050.stl"
export_mode profiles/ULP_mnhttn.scad 0.4mm "$OUT/mnhttn_wall040.stl"

echo "wrote thin-wall test STLs to $OUT"
echo "verify with:"
echo "  python3 tools/check_top_wall.py --grid-step 0.25 --normal $OUT/<file>.stl"
