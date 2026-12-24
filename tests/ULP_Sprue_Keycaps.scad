// ULP_Sprue_Keycaps.scad - batch exported ULP keycap STLs on breakaway sprues
//
// Arrange keycap STLs in a grid and connect adjacent caps with thin breakaway
// flat bars so the whole grid is ONE connected part for MJF/SLS (e.g. JLCPCB).
// Break/cut the bars and sand the nubs after printing.
//
// STL requirements:
//   - centered at X/Y = 0
//   - bottom/mounting base at Z >= 0 (bottom near z = 0)
//   - same orientation (top up)
//   Export from the profiles/ULP_*.scad profiles with tools/export_ulp.py.
//
// Adjust cap_width_x / cap_width_y to the cap footprint in the grid.
// For batches mixing very different cap footprints, use separate sprue files
// (or adjust the pitch/footprint per batch).

use <../libraries/ULP_Sprue.scad>

// ---- files and counts (edit this list) -------------------------------------
// Each entry is [filename, quantity].
cap_sets = [
    ["../exports/ULP_Subliminal_Contradiction.stl", 6],
    ["../exports/ULP_mnhttn.stl", 4],
    // ["cap_3.stl", 2]
];

// Expand the count list into the ordered placement list used below.
// JLCPCB-friendly maximum: 10 connected pieces per sprue batch.
cap_files = [
    for (entry = cap_sets)
        if (entry[1] > 0)
            for (n = [1 : entry[1]])
                entry[0]
];
assert(len(cap_files) <= 10,
    "ULP_Sprue_Keycaps: maximum 10 connected pieces per sprue batch");

// ---- layout ----------------------------------------------------------------
columns = 4;
pitch_x = 20.0; // centre-to-centre spacing in X
pitch_y = 20.0; // centre-to-centre spacing in Y
cap_width_x = 18.4; // cap footprint in X (actual cap extent)
cap_width_y = 18.4; // cap footprint in Y (actual cap extent)

// ---- sprue settings --------------------------------------------------------
sprue_enable = true;
sprue_width = 2.0; // flat bar width (horizontal)
sprue_height = 0.6; // flat bar height (z), bottom at sprue_z
sprue_z = 0.0; // bar bottom height above cap base (z = 0)
sprue_embed = 0.5; // how far the bar enters each cap wall

rod_x = pitch_x - cap_width_x + 2 * sprue_embed;
rod_y = pitch_y - cap_width_y + 2 * sprue_embed;

// ---- caps ------------------------------------------------------------------
for (i = [0 : len(cap_files) - 1]) {
    col = i % columns;
    row = floor(i / columns);
    translate([col * pitch_x, -row * pitch_y, 0])
        import(cap_files[i], convexity = 10);
}

// ---- breakaway sprues ------------------------------------------------------
if (sprue_enable) {
    for (i = [0 : len(cap_files) - 1]) {
        col = i % columns;
        row = floor(i / columns);

        // horizontal neighbour in the same row
        if ((i + 1 < len(cap_files)) && (col < columns - 1) && (rod_x > 0)) {
            translate([
                (col + 0.5) * pitch_x,
                -row * pitch_y,
                0
            ])
                ulp_sprue_flat_x(rod_x, sprue_width, sprue_height, sprue_z);
        }

        // vertical neighbour in the next row
        if ((i + columns < len(cap_files)) && (rod_y > 0)) {
            translate([
                col * pitch_x,
                -(row + 0.5) * pitch_y,
                0
            ])
                ulp_sprue_flat_y(rod_y, sprue_width, sprue_height, sprue_z);
        }
    }
}
