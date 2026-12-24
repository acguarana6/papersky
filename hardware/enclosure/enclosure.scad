// papersky e-ink door display enclosure (v0.2; main design is the 3D Builds model)
// Landscape Waveshare 7.5" panel + Pico 2 W + e-Paper driver HAT +
// TPL5110 + 2x 3xAA holders. Held on a steel door by 8 disc magnets.
//
// Coordinates (assembled): looking at the front, X right, Y up,
// Z from the front face (0) toward the door.
// Every value marked MEASURE should be checked with calipers.
//
// Render one part:  openscad -D 'part="bezel"' -o bezel.stl enclosure.scad
// part = "bezel" | "back" | "assembly"
part = "assembly";

$fn = 32;

// ---------------- panel (Waveshare 7.5" V2 spec sheet)
pw = 170.2;           // panel width            MEASURE
ph = 111.2;           // panel height           MEASURE
pt = 1.2;             // panel thickness        MEASURE
aa_w = 163.2;         // active area width
aa_h = 97.92;         // active area height
aa_x = 3.5;           // active area offset from left edge     MEASURE
aa_y = 10.68;         // active area offset from FPC (bottom) edge MEASURE
fpc_gap = 4;          // room below the panel for the FPC to fold back

// ---------------- shell
clr   = 0.4;          // fit clearance around panel
m     = 8;            // border from panel pocket to outer edge
wall  = 2.4;          // outer wall thickness
face  = 2.0;          // front face thickness
rim_h = 1.2;          // locating rim around the panel
// Wiring: "jumpers" = Pico with soldered male headers + female Dupont
// jumper wires (prototype); "soldered" = wires soldered straight to the Pico.
wiring = "jumpers";
bp    = 2.0;          // back plate thickness
r_out = 5;            // outer corner radius
win_m = 0.5;          // window margin past the active area

// ---------------- hardware
mag_d = 10; mag_t = 3;          // N52 disc magnets 10x3 mm (AJ bought D10x3)
mag_boss_d = mag_d + 4;
screw_pilot = 2.6;              // M3 self-tapping into PLA/PETG
screw_clear = 3.4;
screw_head  = 6.2;              // M3 flat (countersunk) head
boss_d = 7.5;

// ---------------- parts (ASSUMED footprints)            MEASURE all
// 3xAA side-by-side holder, measured by AJ: 58 x 48.3 x 16 mm, wires out an end
holder_l = 58; holder_w = 48.3; batt_h = 16;
holder_fit = 1;                            // gap per side in the cradle
pocket_l = holder_l + 2*holder_fit;        // 60
pocket_w = holder_w + 2*holder_fit;        // 50.3
cradle_t = 1.5; cradle_h = 6;              // cradle wall thickness / height
cradle_arm = 8;                            // each corner bracket arm, from its corner
pico_l = 51; pico_w = 21;                  // Pico 2 W
pico_hole_dx = 11.4; pico_hole_dy = 47.0;
pico_t = 1.0;                              // Pico PCB thickness
// The Pico mounts components-side toward the back plate, header pins toward
// the panel. Standoffs clear the RP2350, wireless module and USB socket.
pico_standoff = 4;                         // MEASURE (tallest part on the Pico's top side + ~1 mm)
hdr_spacer = 2.5;                          // black plastic strip of the header
dupont_l = 14;                             // female Dupont housing length   MEASURE
wire_bend = 5;                             // room for the wire to bend over
pico_stack = pico_standoff + pico_t + hdr_spacer +
             (wiring == "jumpers" ? dupont_l + wire_bend : 0);

// free space behind the panel: the taller of the Pico stack and the 20 mm
// needed by the AA holders and HAT                  MEASURE (tallest part)
depth = max(20, ceil(pico_stack + 1));
hat_l = 65; hat_w = 30.2;                  // e-Paper driver HAT (Pi Zero size)
hat_hole_x = 58; hat_hole_y = 23;          // mounting-hole pattern (AJ: 60.5 x 25.85 over the holes)
hat_standoff = 10;                         // clears the 40-pin socket underneath
hat_standoff_d = 5;
hat_peg_h = 2.5; hat_peg_d = 2.3;          // locating pins into the 2.75 mm holes
tpl_l = 21; tpl_w = 18;                    // TPL5110 breakout

// ---------------- derived
cw = pw + 2*clr;                 // panel pocket
ch = ph + 2*clr + fpc_gap;
W  = cw + 2*m;
H  = ch + 2*m;
D  = face + pt + depth;          // body depth (front face to back rim)
px0 = m + clr;                   // panel origin (bottom-left)
py0 = m + clr + fpc_gap;

boss_pos = [[m-3.5, m-3.5], [W-m+3.5, m-3.5], [m-3.5, H-m+3.5], [W-m+3.5, H-m+3.5]];

// component layout, in front-view XY
// battery pockets (bottom-left inner corner of each pocket)
cradle_x0 = W/2 - 89.6 + 1.5;
cradle_cy = 71.25;
batt1 = [cradle_x0,                cradle_cy - pocket_w/2];
batt2 = [cradle_x0 + pocket_l + 6, cradle_cy - pocket_w/2];
pico_c = [W - m - 34, H - wall - 1 - pico_l/2];   // USB end at the top wall
hat_c  = [W/2 - 8, m + 4 + hat_w/2];
tpl_c  = [W - m - 12, m + 34];
mag_pos = [[m+6, m+4], [m+32, m+4], [W-m-40, m+4], [W-m-6, m+4],
           [m+6, H-m-4], [m+42, H-m-4], [m+87, H-m-4], [W-m-6, H-m-4]];

module rrect(w, h, r, t) {
    linear_extrude(t) offset(r) offset(-r) square([w, h]);
}

module bezel() {
    difference() {
        union() {
            // outer shell
            difference() {
                rrect(W, H, r_out, D);
                translate([wall, wall, face]) rrect(W-2*wall, H-2*wall, r_out-wall, D);
            }
            // locating rim around the panel
            translate([m-1.2, m-1.2, face])
                difference() {
                    cube([cw+2.4, ch+2.4, rim_h]);
                    translate([1.2, 1.2, -1]) cube([cw, ch, rim_h+2]);
                }
            // screw bosses
            for (p = boss_pos) translate([p[0], p[1], face]) cylinder(d=boss_d, h=D-face);
        }
        // display window, chamfered toward the viewer
        wx = px0 + aa_x - win_m; wy = py0 + aa_y - win_m;
        ww = aa_w + 2*win_m;     wh = aa_h + 2*win_m;
        hull() {
            translate([wx, wy, face-0.01]) cube([ww, wh, 0.02]);
            translate([wx-1.2, wy-1.2, -0.01]) cube([ww+2.4, wh+2.4, 0.02]);
        }
        // pilot holes
        for (p = boss_pos) translate([p[0], p[1], D-12]) cylinder(d=screw_pilot, h=13);
        // USB slot in the top wall for programming without opening the case.
        // The socket sits on the Pico's back-facing side, so the slot is a
        // notch open at the back rim; the back plate closes it.
        translate([pico_c[0]-7, H-wall-1, D-pico_standoff-pico_t-6]) cube([14, wall+2, pico_standoff+pico_t+7]);
    }
}

module back() {
    // modelled in assembled coordinates: inner face at z = D, outer at D+bp
    difference() {
        union() {
            translate([0, 0, D]) rrect(W, H, r_out, bp);
            // alignment lip inside the walls
            translate([wall+0.3, wall+0.3, D-2])
                difference() {
                    rrect(W-2*wall-0.6, H-2*wall-0.6, r_out-wall, 2);
                    translate([1.2, 1.2, -1]) rrect(W-2*wall-3, H-2*wall-3, r_out-wall, 4);
                    // notch the lip around bosses and the USB slot
                    for (p = boss_pos) translate([p[0]-wall-0.3, p[1]-wall-0.3, -1]) cylinder(d=boss_d+1, h=5);
                    translate([pico_c[0]-8-wall-0.3, H-2*wall-5, -1]) cube([16, 6, 5]);
                }
            // magnet bosses
            for (p = mag_pos) translate([p[0], p[1], D-(mag_t+0.6-bp)]) cylinder(d=mag_boss_d, h=mag_t+0.6-bp+0.01);
            // battery cradles: four open L-shaped corner brackets per pocket,
            // so wires can leave from any edge
            for (b = [batt1, batt2], cx = [0, 1], cy = [0, 1])
                translate([b[0] + cx*pocket_l, b[1] + cy*pocket_w, D-cradle_h])
                    mirror([cx, 0, 0]) mirror([0, cy, 0]) {
                        translate([-cradle_t, -cradle_t, 0]) cube([cradle_arm+cradle_t, cradle_t, cradle_h]);
                        translate([-cradle_t, -cradle_t, 0]) cube([cradle_t, cradle_arm+cradle_t, cradle_h]);
                    }
            // driver HAT standoffs with locating pins (socket side down)
            for (dx = [-hat_hole_x/2, hat_hole_x/2], dy = [-hat_hole_y/2, hat_hole_y/2])
                translate([hat_c[0]+dx, hat_c[1]+dy, D-hat_standoff]) {
                    cylinder(d=hat_standoff_d, h=hat_standoff+0.01);
                    translate([0,0,-hat_peg_h]) cylinder(d=hat_peg_d, h=hat_peg_h+0.01);
                }
            // Pico standoffs with locating pegs (long side vertical, USB up)
            for (dx = [-pico_hole_dx/2, pico_hole_dx/2], dy = [-pico_hole_dy/2, pico_hole_dy/2])
                translate([pico_c[0]+dx, pico_c[1]+dy, D-pico_standoff]) {
                    cylinder(d=4.5, h=pico_standoff+0.01);
                    translate([0,0,-pico_t-1]) cylinder(d=1.8, h=pico_t+1.01);
                }
            // corner guides for the TPL5110 (stick down with foam tape)
            for (c = [[tpl_c, tpl_l, tpl_w]])
                translate([c[0][0]-c[1]/2-1.2, c[0][1]-c[2]/2-1.2, D-2])
                    difference() {
                        cube([c[1]+2.4, c[2]+2.4, 2]);
                        translate([1.2, 1.2, -1]) cube([c[1], c[2], 4]);
                        translate([4, -1, -1]) cube([c[1]-5.6, c[2]+5, 4]);
                        translate([-1, 4, -1]) cube([c[1]+5, c[2]-5.6, 4]);
                    }
        }
        // magnet pockets, open to the door side so magnets touch the steel
        for (p = mag_pos) translate([p[0], p[1], D+bp-mag_t-0.1]) cylinder(d=mag_d+0.3, h=mag_t+1);
        // countersunk screw holes
        for (p = boss_pos) translate([p[0], p[1], D-3]) {
            cylinder(d=screw_clear, h=10);
            translate([0, 0, 3+bp-1.7]) cylinder(d1=screw_clear, d2=screw_head, h=1.71);
        }
    }
}

module ghosts() {
    color("white", 0.9) translate([px0, py0, face]) cube([pw, ph, pt]);
    color("black") translate([px0+aa_x, py0+aa_y, face-0.05]) cube([aa_w, aa_h, 0.1]);
    for (b = [batt1, batt2]) color("orange", 0.8) translate([b[0]+holder_fit, b[1]+holder_fit, D-batt_h]) cube([holder_l, holder_w, batt_h]);
    pz = D - pico_standoff - pico_t;     // Pico PCB, front face
    color("green", 0.8) translate([pico_c[0]-pico_w/2, pico_c[1]-pico_l/2, pz]) cube([pico_w, pico_l, pico_t]);
    // header strips and (when wiring == "jumpers") Dupont housings, toward the panel
    hdr_h = hdr_spacer + (wiring == "jumpers" ? dupont_l : 0);
    for (sx = [-1, 1]) color("black", 0.8)
        translate([pico_c[0]+sx*(pico_w/2-1.3)-1.3, pico_c[1]-pico_l/2+0.5, pz-hdr_h]) cube([2.6, pico_l-1, hdr_h]);
    color("purple", 0.8) translate([hat_c[0]-hat_l/2, hat_c[1]-hat_w/2, D-hat_standoff-1.6]) cube([hat_l, hat_w, 1.6]);
    color("black", 0.8) translate([hat_c[0]-25.5, hat_c[1]+hat_w/2-6, D-hat_standoff]) cube([51, 5, hat_standoff-0.5]);   // 40-pin socket
    color("blue", 0.8) translate([tpl_c[0]-tpl_l/2, tpl_c[1]-tpl_w/2, D-4]) cube([tpl_l, tpl_w, 4]);
    for (p = mag_pos) color("silver") translate([p[0], p[1], D+bp-mag_t]) cylinder(d=mag_d, h=mag_t);
}

if (part == "bezel") bezel();                                    // prints face down as modelled
else if (part == "back") translate([0, H, D+bp]) rotate([180, 0, 0]) back();   // outer face down
else if (part == "ghosts") ghosts();
else if (part == "assembly") { color("dimgray") bezel(); color("gainsboro") back(); ghosts(); }

echo(str("Outer size: ", W, " x ", H, " x ", D+bp, " mm (wiring = ", wiring, ")"));
