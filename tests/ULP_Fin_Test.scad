// ULP_Fin_Test.scad - Cherry MX ULP side-clip clearance/length coupon
//
// NOTE: this tests the four side retention clips, not the tall centre spring
// fin. For the centre fin use ULP_Spring_Test.scad.
//
// Prints a matrix of ULP sockets so you can test different fin settings with a
// real switch. Each block is a 17 x 17 x 2 mm solid with the ULP socket
// subtracted. The socket geometry is the same `ulp_cutout()` used by the ULP
// profiles, so this works for all subtractive ULP caps (SC, CS, DES, mnhttn).
//
// Matrix:
//   rows    = ulp_fin_clearance
//   columns = ulp_fin_length
//
// The label on each block is "clearance/length" in mm.
//
// To test fin_height instead of fin_length, replace:
//   fin_length = lengths[col]
// with:
//   fin_height = lengths[col]
//
// Use a current OpenSCAD snapshot with the Manifold backend.

use <../libraries/ULP.scad>

clearances = [0.00, 0.05, 0.10, 0.15];
lengths    = [0.00, 0.10, 0.20, 0.30];

block_x = 17;
block_y = 17;
block_z = 2.0;
spacing_x = 20;
spacing_y = 20;

for (row = [0 : len(clearances) - 1]) {
    for (col = [0 : len(lengths) - 1]) {
        x = col * spacing_x;
        y = -row * spacing_y;

        translate([x, y, 0]) {
            difference() {
                cube([block_x, block_y, block_z]);
                translate([block_x / 2, block_y / 2, 0])
                    ulp_cutout(
                        fin_clearance = clearances[row],
                        fin_length    = lengths[col]
                    );
            }

            translate([block_x / 2, block_y / 2, block_z])
                linear_extrude(height = 0.4)
                    text(
                        str(clearances[row], "/", lengths[col]),
                        size = 2.2,
                        halign = "center",
                        valign = "center"
                    );
        }
    }
}
