// =============================================================================
// Droneer X501 / X701 — GPS Rear Mount Retaining Bracket Clip
// =============================================================================
// Reverse-engineered from official Droneer product photos of the
// "Droneer X501 / X701 GPS & VTX Antenna Rear Mount Kit" (SKU: C-P423-DG000)
// and calibrated to physical caliper measurement (hole_pitch = 23.25 mm ->
// 12.80 px/mm in flat-lay kit photo, matching M2x5 DIN 912 screw pitch).
//
// Coordinate System:
//   X = 0 : Left-right symmetry plane
//   Y = 0 : Centerline of the two M2 mounting holes
//   -Y    : Toward the retaining crossbar
//   Z = 0 : Flat bottom plane (print directly on build plate, no supports)
//
// Print Recommendations:
//   - Material: PETG, ABS, ASA, or PLA+ (rigid filament recommended)
//   - Orientation: Flat on Z=0 (as modeled), NO supports required
//   - Layer height: 0.12 - 0.16 mm
//   - Perimeters / Infill: 3-4 walls, 100% infill
// =============================================================================

/* [Mounting Holes & Ears] */
// Center-to-center distance between the two M2 shroud bosses (mm, caliper-verified)
hole_pitch          = 23.25;
// Through-hole diameter (2.2 mm = FDM clearance for M2 screw)
hole_dia            = 2.2;
// Outer diameter of the circular mounting ears (OEM ~5.05 mm; 5.3 mm adds FDM wall strength)
ear_od              = 5.3;
// Inner diameter of the raised counterbore cup (fits ~4.0 mm M2 button-head screw)
cbore_id            = 4.2;
// Thickness of the mounting arms (mm) — independent of counterbore depth
arm_thickness       = 1.8;
// Solid floor thickness under each counterbore (Z=0 to bore bottom, mm)
cbore_floor         = 1.0;
// Depth of the cbore_id counterbore pocket (mm, independent of arm_thickness;
// ear boss automatically rises to cbore_floor + cbore_depth when taller than arm_thickness)
cbore_depth         = 2.2;
// Diagonal clearance cut angle on each ear tube, sloping down toward +Y back tip (deg; 0 = none)
ear_cut_angle       = 45;
// Z height at the +Y back tip of the ear tube where the diagonal cut exits (mm; >= cbore_floor)
ear_cut_back_z      = 1.0;

/* [Mounting Arms] */
// Inner clearance gap between left and right arms (fits 20x20 mm GPS + clearance)
arm_inner_gap       = 20.4;
// Width of each straight arm shank (mm)
arm_width           = 3.5;
// Distance from hole center (Y=0) to the inner back wall of the crossbar (mm)
arm_reach           = 8.0;
// Fillet radius where inner arm edge meets the crossbar back wall (mm)
arm_inner_fillet    = 0.8;

/* [Retaining Crossbar] */
// Total height of the crossbar from Z=0 to its flat top face (mm)
bar_height          = 5.4;
// Depth of the crossbar at the left/right full-depth pads (mm)
bar_depth           = 7.2;
// Horizontal run of the sloped inner wall from arm_thickness to bar_height (mm)
bar_inner_slope_run = 3.1;
// Outer corner rounding radius at the front-left / front-right ends of the crossbar (mm)
bar_corner_r        = 1.75;
// Top edge rounding radius around the crossbar top face (mm)
bar_top_fillet      = 0.6;
// Side draft inward per side from base (Z=0) to top (Z=bar_height) (mm)
bar_side_draft      = 0.7;
// Front-to-back side taper per side from arm junction to front face (mm)
bar_front_taper        = 0.7;
// Bottom-front chamfer height from Z=0 up the outer front wall (mm; 0 = square bottom)
bar_bottom_chamfer_h   = 3.4;
// Bottom-front chamfer horizontal setback at Z=0 in +Y (mm; matches h for 45-deg support-free print)
bar_bottom_chamfer_run = 3.4;

/* [Crossbar Center Reliefs] */
// Flat center width of the front outer shallow recess (mm)
outer_notch_flat_w  = 10.2;
// Tapered transition width on each side of the outer recess (mm)
outer_notch_taper_w = 1.5;
// Depth of the front outer shallow recess (mm)
outer_notch_depth   = 0.6;

// Flat center width of the angled top-inner ridge bevel (mm)
inner_bevel_flat_w  = 9.6;
// Tapered triangular wing width on each side of the top-inner bevel (mm)
inner_bevel_taper_w = 1.9;
// Horizontal cutback of the top-inner bevel into the flat top face (mm)
inner_bevel_depth   = 0.8;
// Vertical drop of the top-inner bevel down the sloped inner wall (mm)
inner_bevel_drop    = 1.3;

/* [Quality] */
$fn = 64;

// Derived geometry
half_pitch       = hole_pitch / 2;
arm_inner_x      = arm_inner_gap / 2;
arm_outer_x      = arm_inner_x + arm_width;
bar_y_back       = -arm_reach;
bar_y_front      = -(arm_reach + bar_depth);
ear_total_height = max(arm_thickness, cbore_floor + cbore_depth);
cbore_z_bottom   = ear_total_height - cbore_depth;

// =============================================================================
// Modules
// =============================================================================

module mirror_x() {
    children();
    mirror([1, 0, 0]) children();
}

// Helper: compute crossbar slice parameters at height z with horizontal inset
function _bar_y_back(z, inset) =
    let(slope_t = max(0, (z - arm_thickness) / (bar_height - arm_thickness)))
    bar_y_back - bar_inner_slope_run * slope_t - inset;

function _bar_y_front(z, inset) =
    let(
        t = z / bar_height,
        y_upper = bar_y_front + 0.35 * t,
        y_at_ch = bar_y_front + 0.35 * (bar_bottom_chamfer_h / bar_height),
        y_base  = (bar_bottom_chamfer_h > 0 && z < bar_bottom_chamfer_h)
            ? y_at_ch + bar_bottom_chamfer_run * (1 - z / bar_bottom_chamfer_h)
            : y_upper
    )
    y_base + inset;

function _bar_w_back(z, inset) =
    let(t = z / bar_height)
    arm_outer_x - bar_side_draft * t - inset;

function _bar_w_front(z, inset) =
    let(t = z / bar_height)
    arm_outer_x - bar_front_taper - bar_side_draft * t - inset;

// Convex right-side pad slice (X >= outer_notch_flat_w/2)
// Splitting the crossbar into 3 convex pieces (left pad, right pad, center bridge)
// preserves the concave front notch while wrapping the top edge fillet continuously.
module bar_pad_right_2d(z, inset_xy = 0) {
    yb = _bar_y_back(z, inset_xy);
    yf = _bar_y_front(z, inset_xy);
    wb = _bar_w_back(z, inset_xy);
    wf = _bar_w_front(z, inset_xy);

    r_front = max(0.25, bar_corner_r - inset_xy);
    r_back  = max(0.25, 0.7 - inset_xy * 0.45);
    r_notch = max(0.25, 0.8 - inset_xy * 0.5);

    x_notch_in  = outer_notch_flat_w / 2 + inset_xy * 0.35;
    x_notch_out = outer_notch_flat_w / 2 + outer_notch_taper_w + inset_xy * 0.35;
    y_notch     = yf + outer_notch_depth;

    hull() {
        translate([x_notch_in,   yb - r_back])       circle(r = r_back);
        translate([wb - r_back,  yb - r_back])       circle(r = r_back);
        translate([wf - r_front, yf + r_front])      circle(r = r_front);
        translate([x_notch_out,  yf + r_notch])      circle(r = r_notch);
        translate([x_notch_in,   y_notch + r_notch]) circle(r = r_notch);
    }
}

// Convex center bridge slice (spans cleanly across the shallow outer notch)
module bar_center_2d(z, inset_xy = 0) {
    yb = _bar_y_back(z, inset_xy);
    yf = _bar_y_front(z, inset_xy) + outer_notch_depth;
    r_c = max(0.25, 0.7 - inset_xy * 0.4);
    half_w = outer_notch_flat_w / 2 + 1.2;

    hull() {
        translate([-half_w, yb - r_c]) circle(r = r_c);
        translate([ half_w, yb - r_c]) circle(r = r_c);
        translate([-half_w, yf + r_c]) circle(r = r_c);
        translate([ half_w, yf + r_c]) circle(r = r_c);
    }
}

// Loft each convex crossbar sub-volume from Z=0 to Z=bar_height with bottom chamfer & top fillet
module loft_bar_piece(piece_id) {
    z_fillet_start = bar_height - bar_top_fillet;
    z_ch = min(max(0, bar_bottom_chamfer_h), z_fillet_start);
    z_arm = min(arm_thickness, z_fillet_start);
    z_lo = min(z_arm, z_ch);
    z_hi = max(z_arm, z_ch);

    module slice(z, inset) {
        if (piece_id == 0) bar_center_2d(z, inset);
        else if (piece_id == 1) bar_pad_right_2d(z, inset);
        else mirror([1, 0, 0]) bar_pad_right_2d(z, inset);
    }

    // Piecewise-linear loft breaking cleanly at z_arm (inner slope start) & z_ch (bottom chamfer top)
    if (z_lo > 0.01) {
        hull() {
            translate([0, 0, 0])    linear_extrude(0.01) slice(0, 0);
            translate([0, 0, z_lo]) linear_extrude(0.01) slice(z_lo, 0);
        }
    }
    if (z_hi - z_lo > 0.01) {
        hull() {
            translate([0, 0, z_lo]) linear_extrude(0.01) slice(z_lo, 0);
            translate([0, 0, z_hi]) linear_extrude(0.01) slice(z_hi, 0);
        }
    }
    if (z_fillet_start - z_hi > 0.01) {
        hull() {
            translate([0, 0, z_hi])           linear_extrude(0.01) slice(z_hi, 0);
            translate([0, 0, z_fillet_start]) linear_extrude(0.01) slice(z_fillet_start, 0);
        }
    }

    // Smooth quarter-round top fillet (z_fillet_start .. bar_height)
    steps_fillet = 4;
    for (i = [0 : steps_fillet - 1]) {
        a0 = 90 * i / steps_fillet;
        a1 = 90 * (i + 1) / steps_fillet;
        z0 = z_fillet_start + bar_top_fillet * sin(a0);
        z1 = z_fillet_start + bar_top_fillet * sin(a1);
        in0 = bar_top_fillet * (1 - cos(a0));
        in1 = bar_top_fillet * (1 - cos(a1));
        hull() {
            translate([0, 0, z0]) linear_extrude(0.01) slice(z0, in0);
            translate([0, 0, z1]) linear_extrude(0.01) slice(z1, in1);
        }
    }
}

module crossbar_body() {
    union() {
        loft_bar_piece(0); // center bridge
        loft_bar_piece(1); // right pad
        loft_bar_piece(2); // left pad
    }
}

// Pointed-end angled center bevel along the top-inner ridge
module inner_center_bevel_cutter() {
    y_ridge = bar_y_back - bar_inner_slope_run;
    w_flat  = inner_bevel_flat_w;
    w_tip   = inner_bevel_flat_w + 2 * inner_bevel_taper_w;

    hull() {
        // Bottom edge on sloped inner wall
        translate([0, y_ridge + 1.1, bar_height - inner_bevel_drop])
            cube([w_flat, 0.02, 0.02], center = true);
        // Top-back edge on flat top face
        translate([0, y_ridge - inner_bevel_depth - bar_top_fillet * 0.4, bar_height + 0.05])
            cube([w_flat, 0.02, 0.02], center = true);
        // Pointed left & right tips on the top-inner ridge
        translate([0, y_ridge + 0.2, bar_height - 0.18])
            cube([w_tip, 0.02, 0.02], center = true);
        // Upper clearance spine
        translate([0, y_ridge + 2.0, bar_height + 2.0])
            cube([w_tip, 0.02, 0.02], center = true);
    }
}

// Mounting arm + circular ear boss (counterbore & through-hole subtracted at assembly level)
module mounting_arm_right() {
    ear_r      = ear_od / 2;
    x_bar_join = arm_outer_x - bar_side_draft * (arm_thickness / bar_height) - 0.25;

    union() {
        // Straight arm shank (height = arm_thickness)
        linear_extrude(arm_thickness) {
            // Outer edge blends cleanly from outer ear tangent into crossbar outer wall
            // Inner edge stays straight at X = arm_inner_x up to the circular ear
            polygon([
                [arm_inner_x,        0],
                [half_pitch + ear_r, 0],
                [x_bar_join,         bar_y_back - 1.8],
                [arm_inner_x,        bar_y_back - 1.8]
            ]);
        }

        // Circular ear boss (height independent of arm_thickness: cbore_floor + cbore_depth)
        translate([half_pitch, 0, 0])
            cylinder(r = ear_r, h = ear_total_height);
    }
}

// Smooth inner corner fillet between each arm and the crossbar back wall
module arm_corner_fillet_right() {
    r = arm_inner_fillet;
    translate([arm_inner_x, bar_y_back, 0])
        linear_extrude(arm_thickness)
            difference() {
                translate([-r, -0.3]) square([r + 0.3, r + 0.3]);
                translate([-r, r]) circle(r = r);
            }
}

// =============================================================================
// Complete Assembly
// =============================================================================

module droneer_x501_gps_clip() {
    difference() {
        union() {
            // Sculpted crossbar with center top-inner bevel
            difference() {
                crossbar_body();
                inner_center_bevel_cutter();
            }

            // Left & right mounting arms + ears
            mirror_x() {
                mounting_arm_right();
                arm_corner_fillet_right();
            }
        }

        // M2 mounting through-holes, independent counterbores & +Y ear tube clearance cuts
        mirror_x() {
            // Through-hole
            translate([half_pitch, 0, -1])
                cylinder(d = hole_dia, h = ear_total_height + 2);
            // Counterbore pocket (depth = cbore_depth, floor at Z = cbore_z_bottom)
            if (cbore_depth > 0) {
                translate([half_pitch, 0, cbore_z_bottom])
                    cylinder(d = cbore_id, h = cbore_depth + 2);
            }
            // Diagonal clearance cut on ear tube sloping down toward +Y (clears chassis wall)
            if (ear_cut_angle > 0) {
                ear_r = ear_od / 2;
                cut_w = ear_od + 2.0;
                cut_d = ear_od * 3.0;
                cut_h = ear_total_height + ear_od + 4.0;
                translate([half_pitch, ear_r, ear_cut_back_z])
                    rotate([-ear_cut_angle, 0, 0])
                        translate([-cut_w / 2, -cut_d / 2, 0])
                            cube([cut_w, cut_d, cut_h]);
            }
            // Subtle bottom chamfer for clean first-layer elephant-foot clearance
            translate([half_pitch, 0, -0.05])
                cylinder(d1 = hole_dia + 0.4, d2 = hole_dia, h = 0.3);
        }
    }
}

droneer_x501_gps_clip();
