use <../libraries/ULP.scad>
use <../libraries/ULP_Sprue.scad>

/* ============================================================================
   SUBLIMINAL CONTRADICTION - consolidated ULP customizer profile
   ----------------------------------------------------------------------------
   Original sculpt by Pseudoku (https://github.com/pseudoku/Subliminal-Contradiction),
   released as STL meshes under CC BY-NC 4.0. Solid exterior-only base meshes
   live in libraries/SC/ (see libraries/SC/README.md and LICENSE.md), derived
   from the original STLs by tools/build_sc_assets.py.

   variant:
     "Alpha"  - sculpted alpha rows (keyID 0..6)
     "Convex" - thumb/mod convex caps (keyID 0..6)
   spacing:
     "MX"    - 19.05 pitch, original 18.06 x 18.06 mm footprint
     "Choc"  - 18 x 17 pitch, 17.4 x 16.4 mm footprint
   Key rows:
     0 R3 home (Alpha), 1 R2 top / flat 1u (Convex), 2 R4 bottom / 1.25u,
     3 R3 uniform / 1.5u, 4 R2 left-reach / 1.75u, 5 R3 left-reach / 2.0u,
     6 R4 left-reach / 2.25u fallback.
   Alpha keyID 0 can use homeDot=true for the original homing-dot mesh.
   The old ULP_Subliminal_Contradiction_* files remain as compatibility wrappers.
   ============================================================================ */

/* [Keycap] */
// cap sculpt variant
variant = "Alpha"; // [Alpha, Convex]
// row/size selection (see header list)
keyID = 1;
// spacing preset
spacing = "MX"; // [MX, Choc]
// use original homing-dot exterior (Alpha keyID 0 only)
homeDot = false;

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
// experimental top-wall preset; Default uses ulpHeightLift below
top_wall_mode = "Default"; // [Default, 0.9mm, 0.8mm, 0.7mm, 0.5mm, 0.4mm, 0.3mm, 0.2mm, 0.1mm, 0.05mm]
// manual height offset (mm); negative lowers, positive raises; used when top_wall_mode = Default
ulpHeightLift = 0.0; // [-2.70:0.01:2.00]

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

SC_FOOTPRINT = 18.06;

function sc_nominal_height(v, id) =
  v == "Convex" ? (
    id == 0 ? 5.46822 :
    id == 1 ? 5.40347 :
    id == 2 ? 5.40334 :
    id == 3 ? 5.65347 :
    id == 4 ? 5.65347 :
    id == 5 ? 5.40349 :
    4.70400
  ) : (
    id == 0 ? 5.24766 :
    id == 1 ? 6.42885 :
    id == 2 ? 6.45140 :
    id == 3 ? 5.05892 :
    id == 4 ? 7.32390 :
    id == 5 ? 6.13039 :
    7.30049
  );

// Calibrated critical exterior top-surface Z (default height, 2 mm edge
// margin, 0.25 mm XY grid) for each SC variant/keyID, after the SC-only outer
// edge/corner cutter relief. top_wall_mode solves the smooth Z scale needed to
// leave the requested vertical wall above the ULP cut. Alpha keyID 3 is limited
// over the central post (cutter top z=1.35) for normal walls, but for the
// ultra-low 0.1 / 0.05 mm targets its outer-edge point (z=1.8) becomes limiting.
function sc_default_wall_top_z(v, id, target = 1.0) =
  v == "Convex" ? (
    id == 0 ? 3.469 :
    id == 1 ? 3.845 :
    id == 2 ? 4.108 :
    id == 3 ? 4.514 :
    id == 4 ? 4.588 :
    id == 5 ? 4.399 :
    4.704
  ) : (
    id == 0 ? 3.778 :
    id == 1 ? 3.159 :
    id == 2 ? 4.154 :
    id == 3 ? (target < 0.15 ? 4.108 : 3.153) :
    id == 4 ? 3.534 :
    id == 5 ? 4.265 :
    4.619
  );

// Local cutter ceiling height at the critical top-wall point for each row.
function sc_wall_cavity_z(v, id, target = 1.0) =
  (v == "Alpha" && id == 3 && target >= 0.15) ? 1.35 : 1.80;

// SC-only outer edge/corner cutter relief.
// The SC outer rim/wall corners are the first places where the top skin meets
// the ULP cutter ceiling at low heights. This removes a narrow perimeter frame
// from the SC cutter only (not from the shared ULP insert/cutout meshes), so
// the SC cap keeps a thicker rim/corner web while the exterior sculpt and
// lower functional socket geometry stay unchanged. The inner opening clears the
// switch envelope (|x| < 6.9, |y| < 6.4 mm) and the frame starts outside the
// retention-fin tips; the z range sits just above the fin tops (z=1.40) and
// covers the 1.41..1.80 mm outer cutter ceiling region.
SC_RELIEF_START_X = 6.90;
SC_RELIEF_START_Y = 6.40;
SC_RELIEF_OUTER = 7.60; // extend past the 15 mm cutter box for a clean subtraction
SC_RELIEF_BOTTOM_Z = 1.41;
SC_RELIEF_TOP_Z = 1.90;

module sc_edge_corner_relief(
    start_x = SC_RELIEF_START_X,
    start_y = SC_RELIEF_START_Y,
    outer = SC_RELIEF_OUTER,
    z_bottom = SC_RELIEF_BOTTOM_Z,
    z_top = SC_RELIEF_TOP_Z
) {
    translate([0, 0, (z_bottom + z_top) / 2])
        difference() {
            cube([2 * outer, 2 * outer, z_top - z_bottom], center = true);
            cube([2 * start_x, 2 * start_y, z_top - z_bottom], center = true);
        }
}

function sc_wall_target(mode) =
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

module sc_base_raw(v, id, dots) {
  if (v == "Convex") {
    if (id == 0) import("../libraries/SC/SC_Convex_1.00u_Slanted.stl", convexity = 10);
    else if (id == 1) import("../libraries/SC/SC_Convex_1.00u.stl", convexity = 10);
    else if (id == 2) import("../libraries/SC/SC_Convex_1.25u.stl", convexity = 10);
    else if (id == 3) import("../libraries/SC/SC_Convex_1.50u.stl", convexity = 10);
    else if (id == 4) import("../libraries/SC/SC_Convex_1.75u.stl", convexity = 10);
    else if (id == 5) import("../libraries/SC/SC_Convex_2.00u.stl", convexity = 10);
    else import("../libraries/SC/SC_Convex_2.25u.stl", convexity = 10);
  } else {
    if (id == 0) {
      if (dots) import("../libraries/SC/SC_Alpha_R3_Home_Dots.stl", convexity = 10);
      else import("../libraries/SC/SC_Alpha_R3_Home.stl", convexity = 10);
    } else if (id == 1) import("../libraries/SC/SC_Alpha_R2.stl", convexity = 10);
    else if (id == 2) import("../libraries/SC/SC_Alpha_R4.stl", convexity = 10);
    else if (id == 3) import("../libraries/SC/SC_Alpha_R3_Uniform.stl", convexity = 10);
    else if (id == 4) import("../libraries/SC/SC_Alpha_R2_Reach.stl", convexity = 10);
    else if (id == 5) import("../libraries/SC/SC_Alpha_R3_Reach.stl", convexity = 10);
    else if (id == 6) import("../libraries/SC/SC_Alpha_R4_Reach.stl", convexity = 10);
    else import("../libraries/SC/SC_Alpha_R3_Home.stl", convexity = 10);
  }
}

module ulp_subliminal_contradiction(
    variant = "Alpha",
    keyID = 1,
    spacing = "MX",
    homeDot = false,
    sprue_enable = false,
    columns = 4,
    rows = 2,
    pitch_x = 20.0,
    pitch_y = 20.0,
    print_preset = "MJF_PA12",
    ulp_spring_back_growth = 0.2,
    ulp_fin_clearance = 0.0,
    top_wall_mode = "Default",
    ulpHeightLift = 0.0,
    ulp_fit = 0.0,
    ulp_z_clearance = 0.0,
    ulp_fin_thickness = 0.0,
    ulp_fin_length = 0.0,
    ulp_fin_height = 0.0,
    ulp_post_clearance = 0.0,
    ulp_spring_enable = true,
    ulp_spring_back_side = 1,
    ulp_spring_show = false,
    ulp_spring_back_overlap = 0.08,
    ulp_spring_back_root_embed = 0.05,
    ulp_mode = "final"
) {
    eff_fin_clearance = ulp_fin_clearance
        + ulp_print_fin_clearance_offset(print_preset);

    module ulp_cap() {
        sx = ulp_spacing_x(spacing) / SC_FOOTPRINT;
        sy = ulp_spacing_y(spacing) / SC_FOOTPRINT;
        h = sc_nominal_height(variant, keyID);
        target = sc_wall_target(top_wall_mode);
        cavity = sc_wall_cavity_z(variant, keyID, target);
        // The z=1.8 cutter plane falls on a 0.05 mm sampling boundary; bias
        // its target just below the next grid step so the measured preset
        // matches the nominal wall. The central z=1.35 plate does not need it.
        wall_bias = (cavity == 1.80) ? -0.01 : 0.01;
        s_wall = (target + cavity + wall_bias)
            / sc_default_wall_top_z(variant, keyID, target);
        lift = (top_wall_mode == "Default" || target <= 0)
            ? ulpHeightLift
            : h * (s_wall - 1);
        sz = max(0.1, h + lift) / h;
        scale([sx, sy, sz]) sc_base_raw(variant, keyID, homeDot);
    }

    if (ulp_mode == "base") {
        ulp_sprue_repeat(
            enable = sprue_enable,
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y
        ) ulp_cap();
    } else if (ulp_mode == "raw") {
        ulp_sprue_repeat(
            enable = sprue_enable,
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y
        )
        difference() {
            ulp_cutout(fit=ulp_fit, z_clearance=ulp_z_clearance, fin_clearance=eff_fin_clearance, fin_thickness=ulp_fin_thickness, fin_length=ulp_fin_length, fin_height=ulp_fin_height, post_clearance=ulp_post_clearance, spring_enable=false, spring_back_growth=ulp_spring_back_growth, spring_back_side=ulp_spring_back_side, spring_show=ulp_spring_show, spring_back_overlap=ulp_spring_back_overlap, spring_back_root_embed=ulp_spring_back_root_embed);
            sc_edge_corner_relief();
        }
    } else if (ulp_mode == "growth") {
        ulp_sprue_repeat(
            enable = sprue_enable,
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y
        )
        ulp_growth(fit=ulp_fit, z_clearance=ulp_z_clearance, spring_enable=ulp_spring_enable, spring_back_growth=ulp_spring_back_growth, spring_back_side=ulp_spring_back_side, spring_back_overlap=ulp_spring_back_overlap, spring_back_root_embed=ulp_spring_back_root_embed);
    } else if (ulp_mode == "cutter") {
        ulp_sprue_repeat(
            enable = sprue_enable,
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y
        )
        difference() {
            ulp_cutout(fit=ulp_fit, z_clearance=ulp_z_clearance, fin_clearance=eff_fin_clearance, fin_thickness=ulp_fin_thickness, fin_length=ulp_fin_length, fin_height=ulp_fin_height, post_clearance=ulp_post_clearance, spring_enable=ulp_spring_enable, spring_back_growth=ulp_spring_back_growth, spring_back_side=ulp_spring_back_side, spring_show=ulp_spring_show, spring_back_overlap=ulp_spring_back_overlap, spring_back_root_embed=ulp_spring_back_root_embed);
            sc_edge_corner_relief();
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
            ulp_cap();
            difference() {
                ulp_cutout(fit=ulp_fit, z_clearance=ulp_z_clearance, fin_clearance=eff_fin_clearance, fin_thickness=ulp_fin_thickness, fin_length=ulp_fin_length, fin_height=ulp_fin_height, post_clearance=ulp_post_clearance, spring_enable=ulp_spring_enable, spring_back_growth=ulp_spring_back_growth, spring_back_side=ulp_spring_back_side, spring_show=ulp_spring_show, spring_back_overlap=ulp_spring_back_overlap, spring_back_root_embed=ulp_spring_back_root_embed);
                sc_edge_corner_relief();
            }
        }
    }
}

ulp_subliminal_contradiction(
    variant = variant,
    keyID = keyID,
    spacing = spacing,
    homeDot = homeDot,
    sprue_enable = sprue_enable,
    columns = columns,
    rows = rows,
    pitch_x = pitch_x,
    pitch_y = pitch_y,
    print_preset = print_preset,
    ulp_spring_back_growth = ulp_spring_back_growth,
    ulp_fin_clearance = ulp_fin_clearance,
    top_wall_mode = top_wall_mode,
    ulpHeightLift = ulpHeightLift,
    ulp_fit = ulp_fit,
    ulp_z_clearance = ulp_z_clearance,
    ulp_fin_thickness = ulp_fin_thickness,
    ulp_fin_length = ulp_fin_length,
    ulp_fin_height = ulp_fin_height,
    ulp_post_clearance = ulp_post_clearance,
    ulp_spring_enable = ulp_spring_enable,
    ulp_spring_back_side = ulp_spring_back_side,
    ulp_spring_show = ulp_spring_show,
    ulp_spring_back_overlap = ulp_spring_back_overlap,
    ulp_spring_back_root_embed = ulp_spring_back_root_embed,
    ulp_mode = ulp_mode
);
