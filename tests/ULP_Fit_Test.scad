// ULP_Fit_Test.scad - Cherry MX ULP socket fit coupon
//
// Prints a small plate with six ULP sockets at increasing clearance so you
// can test a real switch before committing to a full keycap.
//
// Open this file in OpenSCAD and export the STL. The sockets are the same
// `ulp_cutout()` geometry used by the ULP_* keycap files.
//
// Use a current OpenSCAD snapshot with the Manifold backend; the 2021.01 CGAL
// backend is not reliable for these sockets.
//
// Suggested starting points:
//   0.00 mm - nominal fit from the known-good ULP cap
//   0.05 mm - usually a good FDM starting point
//   0.10 mm - loose
//   0.15+   - only if your printer runs tight
//
// This coupon varies `fit`. To test a different knob, replace
// `ulp_cutout(fit = fits[i])` below with e.g. `fin_clearance = fits[i]`.

use <../libraries/ULP.scad>

fits = [0.00, 0.05, 0.10, 0.15, 0.20, 1];
spacing_x = 21;
spacing_y = 21;
block_x = 17;
block_y = 17;
block_z = 2.0;

for (i = [0 : len(fits) - 1]) {
    col = i % 3;
    row = floor(i / 3);
    x = col * spacing_x;
    y = -row * spacing_y;

    translate([x, y, 0]) {
        difference() {
            cube([block_x, block_y, block_z], center = false);
            translate([block_x / 2, block_y / 2, 0])
                ulp_cutout(fit = fits[i]);
        }

        // Raised label so the coupon is self-documenting.
        translate([block_x / 2, block_y / 2, block_z])
            linear_extrude(height = 0.4)
                text(str(fits[i]), size = 3.2, halign = "center", valign = "center");
    }
}
