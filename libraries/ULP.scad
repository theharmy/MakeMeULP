// ULP.scad - Cherry MX ULP insert / cutout for MakeMeULP
//
// Coordinates: millimetres, origin at the keycap bottom centre.
// Z=0 is the bottom of the keycap; Z grows towards the top.
//
// The base meshes are the bottom 1.8 mm of the known-good Cherry ULP
// Chicago Steno cap (the bottom section is common to the ULP caps):
//
//   ULP_Insert.stl  trimmed functional socket material (clips + post/fin)
//                   plus one continuous smaller top connection plate with
//                   chamfered outer edges: 14x14 at z=1.35 tapering to
//                   11.2x11.2 at z=1.80
//   ULP_Cutout.stl  subtractive cutter, z = -2.0..1.8; below z=0 is the
//                   socket keepout block into the empty switch space
//   ULP_Keepout.stl standalone 15 x 15 x 2 below-base keepout block
//
// Usage (current profiles are all solid/subtractive):
//   difference() {
//       keycap(...);
//       ulp_cutout();
//   }
// The keepout block is already part of ULP_Cutout.stl; ulp_keepout() can be
// applied separately for merged/custom geometry.
//
// The parameters are concentrated on the things that affect switch fit:
// the overall cavity, the four clip fins, and the central post.
//
// Naming note:
//   fin_*    = the four side retention lips near the +/-Y edges
//   spring_* = the tall centre sound-cancelling fin that holds the switch spring
//
// The spring growth only adds material on the non-spring side of the centre
// fin. It is one continuous swept solid following dense fin cross-sections
// (libraries/ULP_Spring_Data.scad), so it covers the whole fin back from tip
// to root and up to the cap flat. It does not move or rotate the fin, change
// its spring-facing face or its tip Z. spring_back_growth accepts any float;
// overlap/root_embed are hidden internal merge amounts.
//
// IMPORTANT: the ULP socket boolean is complex. OpenSCAD 2021.01 + CGAL
// fails on it; use a current development snapshot with the Manifold backend.
// For a clean, watertight STL use tools/export_ulp.py (two-stage export).

ULP_INSERT_FILE = "ULP_Insert.stl";
ULP_CUTOUT_FILE = "ULP_Cutout.stl";
ULP_KEEPOUT_FILE = "ULP_Keepout.stl";
ULP_KEEPOUT_DEPTH = 2.0; // mm below cap base, empty switch space
ULP_KEEPOUT_SIZE = 15.0; // XY footprint of socket/keepout

// Spacing presets for mesh-based caps (mm), matched to the existing ULP
// Choc/DES presets: MX keeps the original 18.06 mm SC footprint; Choc uses
// the 18x17 pitch footprint convention (17.4 x 16.4 mm).
function ulp_spacing_x(s) = (s == "Choc") ? 17.4 : 18.06;
function ulp_spacing_y(s) = (s == "Choc") ? 16.4 : 18.06;

// Print-process presets add a conservative starting clearance to the four
// retention-fin switch-facing faces. The offsets are additive with the manual
// ulp_fin_clearance knob. MJF_PA12 is the default and changes nothing.
// Verify any preset with ULP_Fin_Test.scad or a real switch before a batch.
function ulp_print_fin_clearance_offset(preset) =
    preset == "SLA_Tough" ? 0.03 :
    preset == "FDM" ? 0.12 :
    0.0;
include <ULP_Spring_Data.scad>

// Set to true to draw the unmodified insert as a transparent reference.
ULP_SHOW_REFERENCE = false;

module ulp_insert(
    // Approximate radial clearance at the outer edge (mm).
    // 0.05 is a useful starting point for a slightly loose fit.
    fit = 0,
    // Additional vertical clearance in the cavity (mm).
    z_clearance = 0,
    // Move the inner face of the four clip fins away from the switch (mm).
    fin_clearance = 0,
    // Extra thinning of the four clip fins (mm). Added to fin_clearance.
    fin_thickness = 0,
    // Shorten the four clip fins from their inner end (mm).
    fin_length = 0,
    // Lower the four clip fins (mm).
    fin_height = 0,
    // Extra clearance around the central post (mm).
    post_clearance = 0,
    // Add material to the back side of the tall sound-cancelling fin.
    spring_enable = false,
    spring_back_growth = 0,
    spring_back_side = 1,
    spring_back_start_z = 0.20,
    spring_back_end_z = 1.40,
    spring_back_tip_width = 0.70,
    spring_back_top_width = 1.80,
    spring_back_y_tip = 0.97,
    spring_back_y_top = 1.06,
    spring_back_radius = 0.12,
    spring_back_overlap = 0.08,
    spring_back_root_embed = 0.05,
    // Draw the original insert as a transparent overlay.
    show_reference = ULP_SHOW_REFERENCE,
    spring_show = false
) {
    scale([1 + fit / 7.5, 1 + fit / 7.5, 1 + z_clearance / 1.8]) {
        union() {
        difference() {
                import(ULP_INSERT_FILE, convexity = 10);

                ulp_fin_trims(
                    clearance = fin_clearance + fin_thickness,
                    length    = fin_length,
                    height    = fin_height
                );

                ulp_post_clearance(post_clearance);
            }

            if (spring_enable) {
                ulp_spring_back_buttress(
                    growth    = spring_back_growth,
                    side      = spring_back_side,
                    start_z   = spring_back_start_z,
                    end_z     = spring_back_end_z,
                    tip_width = spring_back_tip_width,
                    top_width = spring_back_top_width,
                    y_tip     = spring_back_y_tip,
                    y_top     = spring_back_y_top,
                    radius    = spring_back_radius,
                    overlap   = spring_back_overlap,
                    root_embed = spring_back_root_embed
                );
            }
        }
    }

    if (show_reference) {
        %import(ULP_INSERT_FILE, convexity = 10);
    }

    if (spring_show) {
        %color("red", 0.5)
            ulp_spring_back_buttress(
                growth    = spring_back_growth,
                side      = spring_back_side,
                start_z   = spring_back_start_z,
                end_z     = spring_back_end_z,
                tip_width = spring_back_tip_width,
                top_width = spring_back_top_width,
                y_tip     = spring_back_y_tip,
                y_top     = spring_back_y_top,
                radius    = spring_back_radius,
                overlap   = spring_back_overlap,
                root_embed = spring_back_root_embed
            );
    }
}

module ulp_cutout(
    // Approximate radial clearance at the outer edge (mm).
    fit = 0,
    // Additional vertical clearance in the cavity (mm).
    z_clearance = 0,
    // Clearance at the inner face of the four clip fins (mm).
    fin_clearance = 0,
    // Extra thinning of the four clip fins (mm). Added to fin_clearance.
    fin_thickness = 0,
    // Extend the fin cutout at its inner end (mm).
    fin_length = 0,
    // Extend the fin cutout upwards (mm).
    fin_height = 0,
    // Extra clearance around the central post (mm).
    post_clearance = 0,
    // Add material to the back side of the tall sound-cancelling fin.
    spring_enable = false,
    spring_back_growth = 0,
    spring_back_side = 1,
    spring_back_start_z = 0.20,
    spring_back_end_z = 1.40,
    spring_back_tip_width = 0.70,
    spring_back_top_width = 1.80,
    spring_back_y_tip = 0.97,
    spring_back_y_top = 1.06,
    spring_back_radius = 0.12,
    spring_back_overlap = 0.08,
    spring_back_root_embed = 0.05,
    // Draw the original cutter as a transparent overlay.
    show_reference = ULP_SHOW_REFERENCE,
    spring_show = false
) {
    scale([1 + fit / 7.5, 1 + fit / 7.5, 1 + z_clearance / 1.8]) {
            difference() {
            union() {
                import(ULP_CUTOUT_FILE, convexity = 10);

                ulp_fin_trims(
                    clearance = fin_clearance + fin_thickness,
                    length    = fin_length,
                    height    = fin_height
                );

                ulp_post_clearance(post_clearance);
            }

            if (spring_enable) {
                ulp_spring_back_buttress(
                    growth    = spring_back_growth,
                    side      = spring_back_side,
                    start_z   = spring_back_start_z,
                    end_z     = spring_back_end_z,
                    tip_width = spring_back_tip_width,
                    top_width = spring_back_top_width,
                    y_tip     = spring_back_y_tip,
                    y_top     = spring_back_y_top,
                    radius    = spring_back_radius,
                    overlap   = spring_back_overlap,
                    root_embed = spring_back_root_embed
                );
            }
        }
    }

    if (show_reference) {
        %import(ULP_CUTOUT_FILE, convexity = 10);
    }

    if (spring_show) {
        %color("red", 0.5)
            ulp_spring_back_buttress(
                growth    = spring_back_growth,
                side      = spring_back_side,
                start_z   = spring_back_start_z,
                end_z     = spring_back_end_z,
                tip_width = spring_back_tip_width,
                top_width = spring_back_top_width,
                y_tip     = spring_back_y_tip,
                y_top     = spring_back_y_top,
                radius    = spring_back_radius,
                overlap   = spring_back_overlap,
                root_embed = spring_back_root_embed
            );
    }
}

// Keepout block extending below the cap base (z<0) over the socket footprint.
// Used to guarantee that no material remains in the empty switch space below
// the cap. Does not carve the cap interior.
module ulp_keepout(size = ULP_KEEPOUT_SIZE, depth = ULP_KEEPOUT_DEPTH) {
    if (depth > 0)
        translate([0, 0, -depth / 2])
            cube([size, size, depth], center = true);
}

// Four clip fins live near the +/-Y edges. Their switch-facing inner tips are
// at y=-6.30 (lower) and y=+6.30 (upper); the wider shoulders behind the tips
// reach about y=-6.58/+6.62. Fin bodies span x=-6.88..-4.13 and
// x=+4.14..+6.89, z=0..1.4. Coordinates verified against Cherry ulp_cap.stp
// (transformed: x'=x, y'=z_raw, z'=y_raw+1.4).
module ulp_fin_trims(clearance = 0, length = 0, height = 0) {
    if (clearance > 0 || length > 0 || height > 0) {
        for (sy = [-1, 1]) {
            // lower fins are near -Y; upper fins are near +Y
            inner_y = sy < 0 ? -6.30 : 6.30;
            ydir    = sy < 0 ? -1 : 1;  // into the fin material
            fin_y   = sy * 6.965;

            for (sx = [-1, 1]) {
                fin_x = sx * 5.505;
                ztrim = 1.4 - height;

                // Increase the gap on the switch-facing side of the fin.
                if (clearance > 0) {
                    translate([fin_x, inner_y + ydir * clearance / 2, ztrim / 2])
                        cube([2.75, clearance, ztrim], center = true);
                }

                // Shorten the fin from its inner end.
                if (length > 0) {
                    translate([sx * (4.13 + length / 2), fin_y, ztrim / 2])
                        cube([length, 0.70, ztrim], center = true);
                }

                // Lower the top of the fin.
                if (height > 0) {
                    translate([fin_x, fin_y, 1.4 - height / 2])
                        cube([2.75, 0.70, height], center = true);
                }
            }
        }
    }
}

// Swept spring-fin growth built from dense cross-sections of the original fin.
// Each ring is the original fin cross-section swept +Y by `growth` (whole back
// covered; X silhouette follows the fin). The hidden front boundary sits inside
// the fin to give a robust union. The root footprint continues from z=1.00 to
// the flat plus `root_embed`. One continuous solid; no fillet.
module ulp_spring_back_buttress(
    growth = 0,
    side = 1,
    start_z = 0.20,
    end_z = 1.40,
    overlap = 0.08,
    root_embed = 0.05,
    edge_radius = 0.05,
    // Kept for call compatibility.
    tip_width = 0,
    top_width = 0,
    y_tip = 0,
    y_top = 0,
    radius = 0
) {
    if (growth > 0) {
        nz = len(ULP_SPRING_Z);
        nx = len(ULP_SPRING_X[0]);
        np = 2 * nx;
        root_z = (root_embed > 0)
            ? [1.20, end_z, end_z + root_embed]
            : [1.20, end_z];
        all_z = concat(ULP_SPRING_Z, root_z);
        nring = len(all_z);

        pts_back = [
            for (r = [0 : nring - 1])
                let (
                    src = min(r, nz - 1),
                    z   = all_z[r],
                    xs  = ULP_SPRING_X[src],
                    yb  = ULP_SPRING_YB[src]
                )
                for (i = [0 : nx - 1])
                    [xs[i], yb[i] + growth, z]
        ];
        pts_front = [
            for (r = [0 : nring - 1])
                let (
                    src = min(r, nz - 1),
                    z   = all_z[r],
                    xs  = ULP_SPRING_X[src],
                    yf  = ULP_SPRING_YF[src],
                    yb  = ULP_SPRING_YB[src]
                )
                for (i = [nx - 1 : -1 : 0])
                    [xs[i],
                     yf[i] + min(overlap, 0.45 * max(yb[i] - yf[i], 0)),
                     z]
        ];
        // ring order is all back points then all front points; interleave rings
        pts = [
            for (r = [0 : nring - 1])
                for (p = [r * np : r * np + np - 1])
                    (p < r * np + nx)
                        ? pts_back[r * nx + (p - r * np)]
                        : pts_front[r * nx + (p - r * np - nx)]
        ];

        // Add a centre point for each cap so every polyhedron face is a triangle.
        ring0 = [ for (i = [0 : np - 1]) pts[i] ];
        ringN = [ for (i = [0 : np - 1]) pts[(nring - 1) * np + i] ];
        z0 = ULP_SPRING_Z[0];
        zN = all_z[nring - 1];
        mid = floor((nx - 1) / 2);
        c0x = ULP_SPRING_X[0][mid];
        c0y = (ULP_SPRING_YF[0][mid] + ULP_SPRING_YB[0][mid]) / 2;
        cNx = ULP_SPRING_X[nz - 1][mid];
        cNy = (ULP_SPRING_YF[nz - 1][mid] + ULP_SPRING_YB[nz - 1][mid]) / 2;
        pts_all = concat(pts, [[c0x, c0y, z0], [cNx, cNy, zN]]);
        c0 = nring * np;
        cN = nring * np + 1;

        side_faces = [
            for (r = [0 : nring - 2])
                for (j = [0 : np - 1]) let (
                    a = r * np + j,
                    b = r * np + (j + 1) % np,
                    c = (r + 1) * np + (j + 1) % np,
                    d = (r + 1) * np + j
                ) each [[a, b, c], [a, c, d]]
        ];
        bottom = [
            for (j = [0 : np - 1]) [c0, (j + 1) % np, j]
        ];
        top = [
            for (j = [0 : np - 1]) [cN, (nring - 1) * np + j, (nring - 1) * np + (j + 1) % np]
        ];
        faces = concat(side_faces, bottom, top);

        scale([1, side, 1])
            polyhedron(points = pts_all, faces = faces, convexity = 10);
    }
}

// Render only the swept spring-fin growth solid (for split export/build).
// Applies the same overall fit scaling as ulp_insert()/ulp_cutout().
module ulp_growth(
    fit = 0,
    z_clearance = 0,
    spring_enable = false,
    spring_back_growth = 0,
    spring_back_side = 1,
    spring_back_start_z = 0.20,
    spring_back_end_z = 1.40,
    spring_back_overlap = 0.08,
    spring_back_root_embed = 0.05,
    spring_back_tip_width = 0.70,
    spring_back_top_width = 1.80,
    spring_back_y_tip = 0.97,
    spring_back_y_top = 1.06,
    spring_back_radius = 0.12
) {
    if (spring_enable && spring_back_growth > 0) {
        scale([1 + fit / 7.5, 1 + fit / 7.5, 1 + z_clearance / 1.8])
            ulp_spring_back_buttress(
                growth    = spring_back_growth,
                side      = spring_back_side,
                start_z   = spring_back_start_z,
                end_z     = spring_back_end_z,
                overlap   = spring_back_overlap,
                root_embed = spring_back_root_embed,
                edge_radius = 0.05,
                tip_width = spring_back_tip_width,
                top_width = spring_back_top_width,
                y_tip     = spring_back_y_tip,
                y_top     = spring_back_y_top,
                radius    = spring_back_radius
            );
    }
}

// Subtract a thin ring around the central post to loosen the fit.
// The post is roughly x=-2..2, y=-0.5..0.9, z=1.0..1.4.
module ulp_post_clearance(clearance = 0) {
    if (clearance > 0) {
        translate([0, 0.2, 0.7]) {
            difference() {
                cube([4.0 + 2 * clearance, 1.4 + 2 * clearance, 1.4],
                     center = true);
                cube([4.0, 1.4, 1.4], center = true);
            }
        }
    }
}
