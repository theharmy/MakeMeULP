// ULP_From_STL.scad - generic Cherry MX ULP profile for a prepared solid cap
//
// Used by tools/ulpify.py to turn an arbitrary keycap mesh into a ULP cap.
// `source_stl` must point at a solid, exterior-only blank centered in XY with
// its flat base at z=0 (tools/solidize_keycap.py prepares such a blank).
//
// The script normally supplies scale_x/scale_y (spacing) and scale_z (height /
// wall target) plus print/sprue/orientation options; the file can also be
// opened directly in OpenSCAD for preview.

use <../libraries/ULP.scad>
use <../libraries/ULP_Sprue.scad>

/* [Source] */
// path to the prepared solid keycap blank STL
source_stl = "../reference/mnhttn/mnhttn.stl";
// X scale (set by ulpify.py for MX/Choc spacing)
scale_x = 1.0; // [0.10:0.001:5.00]
// Y scale
scale_y = 1.0; // [0.10:0.001:5.00]
// Z height scale (set by ulpify.py for wall target)
scale_z = 1.0; // [0.10:0.001:5.00]
// optional SC-style outer edge/corner cutter relief
edge_relief = false;

/* [Sprue batch] */
// connect a grid of caps with breakaway rods (single STL for MJF/SLS)
sprue_enable = false;
// grid columns
columns = 4; // [1:10]
// grid rows
rows = 2; // [1:10]
// centre-to-centre spacing in X (mm)
pitch_x = 20.0; // [10.0:0.5:60.0]
// centre-to-centre spacing in Y (mm)
pitch_y = 20.0; // [10.0:0.5:60.0]

/* [Print process] */
// process preset adds a starting retention-fin clearance offset (mm)
print_preset = "MJF_PA12"; // [MJF_PA12, SLA_Tough, FDM]

/* [Spring fin] */
// back of spring fin thickness (mm)
ulp_spring_back_growth = 0.2; // [0.00:0.01:1.00]

/* [Retention fins] */
// retention fin clearance (mm)
ulp_fin_clearance = 0.0; // [0.00:0.01:1.00]

/* [Hidden] */
ulp_fit = 0.0;
ulp_z_clearance = 0.0;
ulp_fin_thickness = 0.0;
ulp_fin_length = 0.0;
ulp_fin_height = 0.0;
ulp_post_clearance = 0.0;
ulp_spring_enable = true;
ulp_spring_back_side = 1;
ulp_spring_show = false;
ulp_spring_back_overlap = 0.08;
ulp_spring_back_root_embed = 0.05;
ulp_mode = "final";

ulp_effective_fin_clearance = ulp_fin_clearance
    + ulp_print_fin_clearance_offset(print_preset);

// Optional same outer-relief frame used by the SC profile.
SC_RELIEF_START_X = 6.90;
SC_RELIEF_START_Y = 6.40;
SC_RELIEF_OUTER = 7.60;
SC_RELIEF_BOTTOM_Z = 1.41;
SC_RELIEF_TOP_Z = 1.90;

module ulp_from_stl_edge_relief() {
    translate([0, 0, (SC_RELIEF_BOTTOM_Z + SC_RELIEF_TOP_Z) / 2])
        difference() {
            cube([2 * SC_RELIEF_OUTER, 2 * SC_RELIEF_OUTER,
                  SC_RELIEF_TOP_Z - SC_RELIEF_BOTTOM_Z], center = true);
            cube([2 * SC_RELIEF_START_X, 2 * SC_RELIEF_START_Y,
                  SC_RELIEF_TOP_Z - SC_RELIEF_BOTTOM_Z], center = true);
        }
}

module source_cap() {
    scale([scale_x, scale_y, scale_z])
        import(source_stl, convexity = 10);
}

module source_cutter() {
    difference() {
        ulp_cutout(
            fit = ulp_fit,
            z_clearance = ulp_z_clearance,
            fin_clearance = ulp_effective_fin_clearance,
            fin_thickness = ulp_fin_thickness,
            fin_length = ulp_fin_length,
            fin_height = ulp_fin_height,
            post_clearance = ulp_post_clearance,
            spring_enable = false
        );
        if (edge_relief) ulp_from_stl_edge_relief();
    }
}

module source_growth() {
    ulp_growth(
        fit = ulp_fit,
        z_clearance = ulp_z_clearance,
        spring_enable = ulp_spring_enable,
        spring_back_growth = ulp_spring_back_growth,
        spring_back_side = ulp_spring_back_side,
        spring_back_overlap = ulp_spring_back_overlap,
        spring_back_root_embed = ulp_spring_back_root_embed
    );
}

if (ulp_mode == "base") {
    ulp_sprue_repeat(
        enable = sprue_enable, columns = columns, rows = rows,
        pitch_x = pitch_x, pitch_y = pitch_y
    ) source_cap();
} else if (ulp_mode == "raw") {
    ulp_sprue_repeat(
        enable = sprue_enable, columns = columns, rows = rows,
        pitch_x = pitch_x, pitch_y = pitch_y
    ) source_cutter();
} else if (ulp_mode == "growth") {
    ulp_sprue_repeat(
        enable = sprue_enable, columns = columns, rows = rows,
        pitch_x = pitch_x, pitch_y = pitch_y
    ) source_growth();
} else if (ulp_mode == "sprue") {
    if (sprue_enable)
        ulp_sprue_layout(
            columns = columns, rows = rows,
            pitch_x = pitch_x, pitch_y = pitch_y
        );
} else if (ulp_mode == "cutter") {
    ulp_sprue_repeat(
        enable = sprue_enable, columns = columns, rows = rows,
        pitch_x = pitch_x, pitch_y = pitch_y
    ) difference() {
        source_cutter();
        source_growth();
    }
} else {
    ulp_sprue_grid(
        enable = sprue_enable, columns = columns, rows = rows,
        pitch_x = pitch_x, pitch_y = pitch_y
    ) difference() {
        source_cap();
        difference() {
            source_cutter();
            source_growth();
        }
    }
}
