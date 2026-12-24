// ULP_Spring_Test.scad - Cherry MX ULP centre spring-fin coupon
//
// Prints a 4 x 2 grid of socket-up test blocks by default so the tall
// sound-cancelling fin is visible from above and a real ULP switch can be
// pressed into each.
//
// Values shown: ulp_spring_back_growth = 0.00 / 0.04 / 0.08 / 0.12 /
//               0.16 / 0.20 / 0.24 / 0.28 mm
// The parameter itself accepts any millimetre value (e.g. 0.06, 0.12, 0.18).
//
// Orientation test option: set orientation_repeat = 4 or 5 to repeat the first
// N growth values upside-down directly below the first normal row. Remaining
// growth values fill any remaining slots, capped at 10 connected blocks total
// (JLCPCB-friendly maximum).
//
// The normal cutter is mirrored in Z only, which opens the socket upward
// without mirroring the fin's front/back (spring-side) orientation. Flipped
// blocks rotate the finished block 180 deg about Y, so the socket opens
// downward while the fin's front/back orientation stays the same.
//
// Labels are on the front face. Use a current OpenSCAD snapshot with the
// Manifold backend.
//
// The blocks are joined by breakaway sprues by default so the coupon exports
// as one connected part for MJF/SLS (JLCPCB etc). Set sprue_enable = false to
// export separate blocks instead.

use <../libraries/ULP.scad>
use <../libraries/ULP_Sprue.scad>

/* [Orientation test] */
// Number of first growth values to repeat upside-down in the next row (0=off)
orientation_repeat = 0; // [0:1:5]

growths = [0.00, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35];

block_x = 17;
block_y = 17;
block_z = 2.0;
spacing_x = 20;
spacing_y = 20;
max_pieces = 10;

sprue_enable = true;
sprue_radius = 0.8;
sprue_z      = 1.0;
sprue_embed  = 0.5;

repeat_n = max(0, min(floor(orientation_repeat), min(5, len(growths))));
columns = repeat_n > 0 ? max(4, repeat_n) : 4;
remaining_n = repeat_n == 0
    ? 0
    : max(0, min(len(growths) - repeat_n, max_pieces - 2 * repeat_n));

function remaining_blocks(start, n, cols) =
    n <= 0 ? [] :
    [for (i = [0 : n - 1])
        [growths[start + i], false, 2 + floor(i / cols), i % cols]];

// Each block entry is [growth, flipped, row, col].
blocks = repeat_n == 0
    ? [for (i = [0 : len(growths) - 1])
          [growths[i], false, floor(i / columns), i % columns]]
    : concat(
        [for (i = [0 : repeat_n - 1])
            [growths[i], false, 0, i]],
        [for (i = [0 : repeat_n - 1])
            [growths[i], true, 1, i]],
        remaining_blocks(repeat_n, remaining_n, columns)
      );

rows = repeat_n == 0
    ? ceil(len(growths) / columns)
    : 2 + ceil(remaining_n / columns);

assert(len(blocks) <= max_pieces,
    str("ULP_Spring_Test: maximum ", max_pieces,
        " connected blocks exceeded (", len(blocks), ")"));

function cell_occupied(r, c) =
    len([for (b = blocks) if (b[2] == r && b[3] == c) 1]) > 0;

module normal_spring_block(growth) {
    difference() {
        cube([block_x, block_y, block_z]);

        // Open the socket upward; keep X/Y orientation unchanged.
        translate([block_x / 2, block_y / 2, block_z])
            mirror([0, 0, 1])
                ulp_cutout(
                    spring_enable      = true,
                    spring_back_growth = growth,
                    spring_back_side   = 1
                );
    }
}

module spring_test_block(growth, flipped = false) {
    if (flipped) {
        // Turn the block upside down about Y through its center; bounds stay
        // in the same 17 x 17 x 2 mm cell and Y front/back is preserved.
        translate([block_x / 2, block_y / 2, block_z / 2])
            rotate([0, 180, 0])
                translate([-block_x / 2, -block_y / 2, -block_z / 2])
                    normal_spring_block(growth);
    } else {
        normal_spring_block(growth);
    }

    // Front-face label, offset left of the central vertical sprue. Keep the
    // label in the global orientation for both normal and flipped blocks.
    translate([block_x * 0.25, 0.01, block_z / 2])
        rotate([90, 0, 0])
            linear_extrude(height = 0.4)
                text(
                    str("g=", growth, flipped ? " flip" : ""),
                    size = flipped ? 0.9 : 1.2,
                    halign = "center",
                    valign = "center"
                );
}

for (b = blocks) {
    growth = b[0];
    flipped = b[1];
    row = b[2];
    col = b[3];
    x = col * spacing_x;
    y = -row * spacing_y;

    translate([x, y, 0])
        spring_test_block(growth, flipped);
}

// Breakaway sprues connecting occupied neighbouring coupon blocks.
if (sprue_enable) {
    gap_x = spacing_x - block_x;
    gap_y = spacing_y - block_y;
    rod_x = gap_x + 2 * sprue_embed;
    rod_y = gap_y + 2 * sprue_embed;

    for (b = blocks) {
        row = b[2];
        col = b[3];

        // Horizontal rod to right neighbour.
        if (col + 1 < columns && cell_occupied(row, col + 1)) {
            translate([
                col * spacing_x + block_x + gap_x / 2,
                -row * spacing_y + block_y / 2,
                0
            ])
                ulp_sprue_x(rod_x, sprue_radius, sprue_z);
        }

        // Vertical rod to neighbour in the next row.
        if (row + 1 < rows && cell_occupied(row + 1, col)) {
            translate([
                col * spacing_x + block_x / 2,
                -(row * spacing_y + gap_y / 2),
                0
            ])
                ulp_sprue_y(rod_y, sprue_radius, sprue_z);
        }
    }
}
