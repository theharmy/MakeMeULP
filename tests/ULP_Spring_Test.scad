// ULP_Spring_Test.scad - Cherry MX ULP centre spring-fin coupon
//
// Prints a 4 x 2 grid of socket-up test blocks so the tall sound-cancelling
// fin is visible from above and a real ULP switch can be pressed into each.
//
// Values shown: ulp_spring_back_growth = 0.00 / 0.04 / 0.08 / 0.12 /
//               0.16 / 0.20 / 0.24 / 0.28 mm
// The parameter itself accepts any millimetre value (e.g. 0.06, 0.12, 0.18).
//
// The cutter is mirrored in Z only, which opens the socket upward without
// mirroring the fin's front/back (spring-side) orientation.
//
// Labels are on the front face. Use a current OpenSCAD snapshot with the
// Manifold backend.
//
// The blocks are joined by breakaway sprues by default so the coupon exports
// as one connected part for MJF/SLS (JLCPCB etc). Set sprue_enable = false to
// export separate blocks instead.

use <../libraries/ULP.scad>
use <../libraries/ULP_Sprue.scad>

growths = [0.00, 0.04, 0.08, 0.12, 0.16, 0.20, 0.24, 0.28];

block_x = 17;
block_y = 17;
block_z = 2.0;
spacing_x = 20;
spacing_y = 20;
columns = 4;
rows = ceil(len(growths) / columns);

sprue_enable = true;
sprue_radius = 0.8;
sprue_z      = 1.0;
sprue_embed  = 0.5;

for (i = [0 : len(growths) - 1]) {
    col = i % columns;
    row = floor(i / columns);
    x = col * spacing_x;
    y = -row * spacing_y;

    translate([x, y, 0]) {
        difference() {
            cube([block_x, block_y, block_z]);

            // Open the socket upward; keep X/Y orientation unchanged.
            translate([block_x / 2, block_y / 2, block_z])
                mirror([0, 0, 1])
                    ulp_cutout(
                        spring_enable      = true,
                        spring_back_growth = growths[i],
                        spring_back_side   = 1
                    );
        }

        // Front-face label, offset left of the central vertical sprue.
        translate([block_x * 0.25, 0.01, block_z / 2])
            rotate([90, 0, 0])
                linear_extrude(height = 0.4)
                    text(
                        str("g=", growths[i]),
                        size = 1.2,
                        halign = "center",
                        valign = "center"
                    );
    }
}

// Breakaway sprues connecting the coupon blocks into one part.
if (sprue_enable) {
    gap_x = spacing_x - block_x;
    gap_y = spacing_y - block_y;
    rod_x = gap_x + 2 * sprue_embed;
    rod_y = gap_y + 2 * sprue_embed;

    // Horizontal rods between columns.
    for (row = [0 : rows - 1]) {
        for (col = [0 : columns - 2]) {
            if (row * columns + col + 1 < len(growths)) {
                translate([
                    col * spacing_x + block_x + gap_x / 2,
                    -row * spacing_y + block_y / 2,
                    0
                ])
                    ulp_sprue_x(rod_x, sprue_radius, sprue_z);
            }
        }
    }

    // Vertical rods between rows.
    for (row = [0 : rows - 2]) {
        for (col = [0 : columns - 1]) {
            if ((row + 1) * columns + col < len(growths)) {
                translate([
                    col * spacing_x + block_x / 2,
                    -(row * spacing_y + gap_y / 2),
                    0
                ])
                    ulp_sprue_y(rod_y, sprue_radius, sprue_z);
            }
        }
    }
}
