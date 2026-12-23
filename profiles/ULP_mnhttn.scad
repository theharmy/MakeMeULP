// ULP_mnhttn.scad - Cherry MX ULP cut for the fixed-geometry mnhTTn keycap
//
// Imports the flat-based mnhttn keycap, flips it so the flat base faces down at
// z = 0, and subtracts the same ULP socket used by the parametric ULP_* profiles.
//
// Source of the keycap geometry: https://github.com/fooker/mnhttn (CC0-1.0)
// Original files (unmodified): mnhttn/mnhttn.stl and mnhttn/mnhttn.step
//
// The original model has its flat base on +Z. The transform below rotates it
// 180 deg about X and moves the flat base to z = 0. The spring-fin back grows
// on +Y after this flip.

use <../libraries/ULP.scad>
use <../libraries/ULP_Sprue.scad>

/* [Keycap] */
// spacing preset: MX keeps the original 18.05 mm footprint; Choc scales the
// exterior X/Y to the 17.4 x 16.4 mm Choc footprint while the socket stays fixed
spacing = "MX"; // [MX, Choc]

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

/* [Height] */
// experimental top-wall preset; Default uses mnhttn_height_trim below
top_wall_mode = "Default"; // [Default, 0.9mm, 0.8mm, 0.7mm, 0.5mm, 0.4mm, 0.3mm, 0.2mm, 0.1mm, 0.05mm]
// smoothly reduce the cap height (mm); used when top_wall_mode = Default
mnhttn_height_trim = 0.0; // [0.00:0.01:1.15]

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

MNHTTN_HEIGHT = 3.5;
MNHTTN_FOOTPRINT = 18.05;
MNHTTN_DEFAULT_MIN_TOP_Z = 2.70;
MNHTTN_CHOC_DEFAULT_MIN_TOP_Z = 2.70;

ulp_effective_fin_clearance = ulp_fin_clearance
    + ulp_print_fin_clearance_offset(print_preset);

function mnhttn_wall_target(mode) =
  mode == "0.9mm" ? 0.9 :
  mode == "0.8mm" ? 0.8 :
  mode == "0.7mm" ? 0.7 :
  mode == "0.5mm" ? 0.5 :
  mode == "0.4mm" ? 0.4 :
  mode == "0.3mm" ? 0.3 :
  mode == "0.2mm" ? 0.2 :
  mode == "0.1mm" ? 0.1 :
  mode == "0.05mm" ? 0.05 :
  -1;

module mnhttn_original() {
    // The source model is flat-base-up at z = 1.9. Flip and put the base at z = 0.
    translate([0, 0, 1.9])
        rotate([180, 0, 0])
            import("../reference/mnhttn/mnhttn.stl", convexity = 10);
}

module mnhttn_cap() {
    h = MNHTTN_HEIGHT;
    target = mnhttn_wall_target(top_wall_mode);
    min_top_z = (spacing == "Choc")
        ? MNHTTN_CHOC_DEFAULT_MIN_TOP_Z
        : MNHTTN_DEFAULT_MIN_TOP_Z;
    trim = (top_wall_mode == "Default" || target <= 0)
        ? mnhttn_height_trim
        : h * (1 - (target + 1.8 + 0.01) / min_top_z);
    sz = max(0.1, h - trim) / h;
    sx = (spacing == "Choc") ? ulp_spacing_x("Choc") / MNHTTN_FOOTPRINT : 1;
    sy = (spacing == "Choc") ? ulp_spacing_y("Choc") / MNHTTN_FOOTPRINT : 1;
    scale([sx, sy, sz]) mnhttn_original();
}

module mnhttn_cutter() {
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
}

module mnhttn_growth() {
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
        enable = sprue_enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    ) mnhttn_cap();
} else if (ulp_mode == "raw") {
    ulp_sprue_repeat(
        enable = sprue_enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    ) mnhttn_cutter();
} else if (ulp_mode == "growth") {
    ulp_sprue_repeat(
        enable = sprue_enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    ) mnhttn_growth();
} else if (ulp_mode == "cutter") {
    ulp_sprue_repeat(
        enable = sprue_enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    )
    difference() {
        mnhttn_cutter();
        mnhttn_growth();
    }
} else if (ulp_mode == "sprue") {
    if (sprue_enable)
        ulp_sprue_layout(
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y
        );
} else {
    ulp_sprue_grid(
        enable = sprue_enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    )
    difference() {
        mnhttn_cap();
        difference() {
            mnhttn_cutter();
            mnhttn_growth();
        }
    }
}
