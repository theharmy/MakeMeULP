// ULP_Sprue.scad - breakaway sprue helpers for ULP test parts / keycaps
//
// Thin bridges for connecting separate prints into one solid for MJF/SLS
// services such as JLCPCB, avoiding separate-part handling charges.
// Keycap grids use low flat bars (2.0 x 0.6 mm, bottom at z=0) so they stay
// below even the lowest SC cap tops. Round rods (radius 0.8 mm, z=1.0) remain
// available for the spring-fin test coupon and older custom files.
//
// JLCPCB-friendly limit: at most 10 connected pieces in one sprue batch.

ULP_SPRUE_MAX_PIECES = 10;

module ulp_sprue_x(length = 4, radius = 0.8, z = 1.0) {
    translate([0, 0, z])
        rotate([0, 90, 0])
            cylinder(h = length, r = radius, center = true, $fn = 24);
}

module ulp_sprue_y(length = 4, radius = 0.8, z = 1.0) {
    translate([0, 0, z])
        rotate([90, 0, 0])
            cylinder(h = length, r = radius, center = true, $fn = 24);
}

// Low-profile flat rectangular keycap sprue bars. Bottom sits at z, so the
// default 2.0 x 0.6 mm bar tops out at z=0.6 mm and stays below even the
// thinnest/lowest SC cap tops.
module ulp_sprue_flat_x(
    length = 4,
    width = 2.0,
    height = 0.6,
    z = 0.0
) {
    translate([0, 0, z + height / 2])
        cube([length, width, height], center = true);
}

module ulp_sprue_flat_y(
    length = 4,
    width = 2.0,
    height = 0.6,
    z = 0.0
) {
    translate([0, 0, z + height / 2])
        cube([width, length, height], center = true);
}

// Repeat a child part over a columns x rows grid. The first cap stays at the
// origin and rows extend toward -Y, matching ULP_Sprue_Keycaps.scad.
module ulp_sprue_repeat(
    enable = false,
    columns = 4,
    rows = 2,
    pitch_x = 20.0,
    pitch_y = 20.0
) {
    cols = max(1, floor(columns));
    rws = max(1, floor(rows));
    assert(!enable || cols * rws <= ULP_SPRUE_MAX_PIECES,
        str("sprue grid exceeds maximum of ", ULP_SPRUE_MAX_PIECES,
            " connected pieces (columns * rows)"));
    if (enable) {
        for (r = [0 : rws - 1])
            for (c = [0 : cols - 1])
                translate([c * pitch_x, -r * pitch_y, 0])
                    children();
    } else {
        children();
    }
}

// Flat breakaway bars between adjacent keycaps in a grid. The default cap
// width (16.4 mm) keeps the bar ends just outside the +/-7.5 mm ULP cutter box
// (7.7 mm from each cap center) while embedding 0.5 mm into standard caps.
module ulp_sprue_layout(
    columns = 4,
    rows = 2,
    pitch_x = 20.0,
    pitch_y = 20.0,
    cap_width_x = 16.4,
    cap_width_y = 16.4,
    bar_width = 2.0,
    bar_height = 0.6,
    z = 0.0,
    embed = 0.5
) {
    cols = max(1, floor(columns));
    rws = max(1, floor(rows));
    assert(cols * rws <= ULP_SPRUE_MAX_PIECES,
        str("sprue grid exceeds maximum of ", ULP_SPRUE_MAX_PIECES,
            " connected pieces (columns * rows)"));
    rod_x = pitch_x - cap_width_x + 2 * embed;
    rod_y = pitch_y - cap_width_y + 2 * embed;

    for (r = [0 : rws - 1])
        for (c = [0 : cols - 1]) {
            if (c < cols - 1 && rod_x > 0) {
                translate([(c + 0.5) * pitch_x, -r * pitch_y, 0])
                    ulp_sprue_flat_x(rod_x, bar_width, bar_height, z);
            }
            if (r < rws - 1 && rod_y > 0) {
                translate([c * pitch_x, -(r + 0.5) * pitch_y, 0])
                    ulp_sprue_flat_y(rod_y, bar_width, bar_height, z);
            }
        }
}

// Repeat children on the sprue grid and add connecting flat bars when enabled.
module ulp_sprue_grid(
    enable = false,
    columns = 4,
    rows = 2,
    pitch_x = 20.0,
    pitch_y = 20.0,
    cap_width_x = 16.4,
    cap_width_y = 16.4,
    bar_width = 2.0,
    bar_height = 0.6,
    z = 0.0,
    embed = 0.5
) {
    ulp_sprue_repeat(
        enable = enable,
        columns = columns,
        rows = rows,
        pitch_x = pitch_x,
        pitch_y = pitch_y
    ) children();

    if (enable) {
        ulp_sprue_layout(
            columns = columns,
            rows = rows,
            pitch_x = pitch_x,
            pitch_y = pitch_y,
            cap_width_x = cap_width_x,
            cap_width_y = cap_width_y,
            bar_width = bar_width,
            bar_height = bar_height,
            z = z,
            embed = embed
        );
    }
}
