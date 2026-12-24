// Bit rack for CNC router bits in their plastic tubes (Shapeoko / Carbide 3D style,
// 1/4" and 1/8" shanks), with a covered spot for spare collets. It hangs on two screws,
// on a wall or inside the machine's enclosure.
//
// The tubes stand in a row of pockets, a bit over half in: lift one straight out, drop
// it back. Every tube stands the same height above the rack: the longer ones sit deeper,
// and the rack steps up round them. Each pocket floor is a narrow ledge, open in the
// middle, so chips fall through. The collets stand narrow end down in holes at the right
// end, under a low flap hinged along its front edge: hook the ridge on top and pull, and
// it flips forward and hangs in front of the rack. Swing it back to close; its own weight
// holds it shut.
//
// Set it up below, or in OpenSCAD's Customizer (Window > Customizer): how many tubes of
// each size, their labels, and the collets. The tubes go left to right: 1/4", then
// V-bits, then 1/8". Measurements are in inches, everything else in mm.
// README.md covers printing and hanging it.

/* [Part] */
// What to show, or to export: rack, rack_labels, flap and flap_label each go to their own STL
part = "preview"; // [preview, preview_open, rack, rack_labels, flap, flap_label]

/* [1/4" shank bits] */
// How many tubes
quarter_count = 4; // [0:30]
// Their labels, left to right, separated by commas; leave one empty for no label, as in 201,,202
quarter_labels = "201,201,202,251";
// The tube, inches: [width across flats, length]
quarter_tube = [0.49, 3.43];

/* [V-bits (large tubes)] */
// How many tubes
vbit_count = 2; // [0:30]
// Their labels, left to right, separated by commas
vbit_labels = "301,302";
// The tube, inches: [width across flats, length]
vbit_tube = [0.71, 2.81];

/* [1/8" shank bits] */
// How many tubes
eighth_count = 7; // [0:30]
// Their labels, left to right, separated by commas
eighth_labels = "PCB,101,102,111,112,121,51629";
// The tube, inches: [width across flats, length]
eighth_tube = [0.49, 2.80];

/* [Collets] */
// How many collets to keep under the flap; 0 for no flap
collet_count = 2; // [0:4]
// Collet, inches: diameter at its widest
collet_width = 0.55;
// Collet, inches: end to end
collet_length = 0.63;
// Collet, inches: diameter of its narrow end
collet_nose_width = 0.40;
// Collet, inches: length of its narrow end, which goes in the hole
collet_nose_length = 0.40;
// Engraved on the flap's top
flap_text = "collets";

/* [Shop mark] */
// Inlay the RDT shop mark (rdt_mark.scad) on the front, under the 1/4" bits' numbers
shop_mark = false;
// Its height, mm; it shrinks to fit if there isn't room
shop_mark_h = 18;

/* [Fit] */
// Pocket clearance round a tube, mm (total)
fit = 0.6;
// How deep the shortest tubes sit, mm; the rest of each tube stands above the rack
pocket_d = 38;

/* [Hidden] */
use <rdt_mark.scad>
IN = 25.4;

// labels: split the comma lists, trim spaces
function _split(s, i=0, cur="", acc=[]) =
  i >= len(s) ? concat(acc, [cur])
  : s[i] == "," ? _split(s, i+1, "", concat(acc, [cur]))
  : _split(s, i+1, str(cur, s[i]), acc);
function _from(s, i=0) = i < len(s) && s[i] == " " ? _from(s, i+1) : i;
function _to(s, j) = j > 0 && s[j-1] == " " ? _to(s, j-1) : j;
function trim(s) = let(a = _from(s), b = _to(s, len(s))) b <= a ? "" : chr([for (k = [a:b-1]) ord(s[k])]);

// every pocket, left to right: [label, kind, [width, length] in mm]
groups = [
  [quarter_count, quarter_labels, quarter_tube, "1/4"],
  [vbit_count,    vbit_labels,    vbit_tube,    "V-bit"],
  [eighth_count,  eighth_labels,  eighth_tube,  "1/8"],
];
tubes = [for (g = groups) let(l = _split(g[1])) for (i = [0:1:g[0]-1])
           [i < len(l) ? trim(l[i]) : "", g[3], g[2] * IN]];
assert(len(tubes) > 0, "set at least one tube count above 0");

nc       = round(collet_count);
has_flap = nc > 0;
collet_d = collet_width * IN;
collet_h = collet_length * IN;
nose_d   = collet_nose_width * IN;
nose_l   = collet_nose_length * IN;

// ---------- rack ----------
step_tol   = 1.5;    // tubes within this much of each other in length share a step
floor_t    = 2;      // pocket floor: a ledge the tube stands on
ledge      = 2.5;    // ...this wide; the rest of the floor is open for chips
rib        = 3.5;    // plastic between pockets
step_land  = 3.5;    // where the rack steps, flat top this wide before the lower pocket
end_wall   = 4;      // left end, and the right end when there's no flap
min_wall   = 3;      // least plastic in front of a pocket
pocket_fwd = 1;      // pockets sit this far forward of centre, leaving room behind for the screw slots
chamfer    = 0.8;    // lead-in round each pocket mouth
corner_r   = 3;      // front corners, seen from above
edge_ch    = 1;      // chamfer on the top and bottom edges

// ---------- collet holes and flap, right end ----------
nose_fit   = 0.4;    // hole clearance round a collet's narrow end (total)
nose_extra = 0.5;    // holes this much deeper, so a collet rests on its shoulder
collet_sink = 3;     // chamber depth: the collets' wide heads sit this far down
chamber_rim = 3.5;   // rack top left round the chamber: in front, behind, and to the flap's ends
flap_gap   = 0.6;    // collet head to the flap's inside
flap_wall  = 1.6;
flap_roof  = 1.6;
flap_head  = 1;      // room over the collets
fin_h      = 3;      // ridge on top to pull the flap open
fin_t      = 2.4;
fin_back   = 6;      // ridge's centre, in from the flap's back

// ---------- hinge: a bead along the flap's front, between two ears on the rack ----------
knuckle_r  = 3.5;
hinge_gap  = 0.4;    // bead to the rack's front face
ear_w      = 5;
ear_gap    = 0.3;    // each end of the bead to its ear
ear_drop   = 7;      // ears run this far down the front face
pin_d      = 2.0;    // in the ears: snug on 1.75 mm filament
pin_free   = 2.4;    // in the flap: turns freely
pin_stop   = 1.2;    // the hole stops this short of the right end

// ---------- keyhole slots in the back ----------
head_d     = 8.5;    // screw head, plus clearance
shank_d    = 4.5;
key_slide  = 10;     // the rack slides this far down onto the screws
key_lip    = 2.5;    // plastic between the head and the wall
key_deep   = 3.5;    // channel the head slides in
key_z      = 8;      // entry hole centre, up from the bottom

// ---------- labels ----------
font      = "Liberation Sans:style=Bold";
txt       = 5;
txt_bold  = 0.1;     // strokes thickened this much each side, so the inlays print cleanly
txt_down  = 6.5;     // each number's centre, below the top of its own step
txt_depth = 1;       // the numbers on the front face
top_depth = 0.6;     // the label on the flap's top
label_gap = 5;       // least space between neighbouring numbers; the pockets spread to make it
ear_clear = 2.5;     // the last number stops this far short of the hinge ear

$fn = 64;

// ======================================================================
// Layout: x along the rack from the left end, y from the front face back
// to the wall, z up from the bottom.
// ======================================================================

function sum(v, i=0, acc=0) = i >= len(v) ? acc : sum(v, i+1, acc + v[i]);
function hole_w(it) = it[2][0] + fit;
n     = len(tubes);
// a number's width, from Liberation Sans Bold's character widths (em; 1 em = 1.356 x size)
caps = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
caps_w = [.722,.722,.722,.722,.667,.611,.778,.722,.278,.556,.722,.611,.833,.722,.778,.667,.778,.722,.667,.611,.722,.667,.944,.667,.667,.611];
function adv(c) = let(k = search(c, caps)) (ord(c) >= 48 && ord(c) <= 57) ? 0.556 : (len(k) ? caps_w[k[0]] : 0.6);
function label_w(i) = txt * 1.356 * sum([for (c = tubes[i][0]) adv(c)]) + 2 * txt_bold;
// centre to centre, pocket i to i+1: a rib between the pockets (plus a flat landing
// where the rack steps), and room between the numbers when they share a step
function pitch(i) = top(i) != top(i+1)
  ? hole_w(tubes[i])/2 + rib + step_land + hole_w(tubes[i+1])/2
  : max(hole_w(tubes[i])/2 + rib + hole_w(tubes[i+1])/2, (label_w(i) + label_w(i+1))/2 + label_gap);
function x_tube(i)  = end_wall + hole_w(tubes[0])/2 + (i == 0 ? 0 : sum([for (j = [0:i-1]) pitch(j)]));
max_hole = max([for (it = tubes) hole_w(it)]);
min_hole = min([for (it = tubes) hole_w(it)]);
// the screw slots go behind narrow pockets: the second from each end, if there are enough
narrow   = [for (i = [0:n-1]) if (hole_w(tubes[i]) < min_hole + 0.01) i];
key_at   = len(narrow) >= 4 ? [narrow[1], narrow[len(narrow) - 2]]
         : len(narrow) >= 2 ? [narrow[0], narrow[len(narrow) - 1]]
         : n >= 2 ? [0, n - 1] : [0];
key_hole = max([for (i = key_at) hole_w(tubes[i])]);

Hb      = floor_t + pocket_d;                               // rack height, at its lowest
stick_up = min([for (it = tubes) it[2][1]]) - pocket_d;     // every tube stands this far up
// each tube's step: the rack's top round it
function raw_top(i) = floor_t + tubes[i][2][1] - stick_up;
function top(i) = min([for (j = [0:len(tubes)-1]) if (abs(raw_top(j) - raw_top(i)) < step_tol) raw_top(j)]);
A       = [-(knuckle_r + hinge_gap), Hb + knuckle_r];       // hinge axis [y, z]
head_up = collet_h - nose_l - collet_sink;                  // a collet's wide head, standing above the rack
flap_h  = max(head_up + flap_head + flap_roof, 2 * knuckle_r);   // above the rack's top; no lower than the hinge bead
// the flap's front top edge is cut back from the top of the hinge bead, so it hangs
// closer to the rack when open
front_ch = max(edge_ch, flap_h - 2 * knuckle_r);

// The axis sits above the rack's top, so as the flap lifts, the bottom of its front
// wall swings back a little: keep the collets clear of that.
y_cup_min = max(flap_wall + flap_gap + collet_d/2,
                A[0] + sqrt(pow(flap_wall - A[0], 2) + pow(knuckle_r, 2)) + 0.4 + collet_d/2);

// depth off the wall: the widest pocket, the screw slots behind the narrow ones, the collets
D = max(2 * (min_wall + max_hole/2 + pocket_fwd),
        2 * (key_lip + key_deep + 2 + key_hole/2 - pocket_fwd),
        has_flap ? y_cup_min + collet_d/2 + flap_gap + flap_wall + 0.5 : 0);
y_pk    = D/2 - pocket_fwd;                                 // pocket centres

// the flap's back stops short of the wall: its bottom edge swings back as it lifts
fb      = A[0] + sqrt(pow(D - 0.3 - A[0], 2) - pow(knuckle_r, 2));

// the collet chamber, front to back: the flap's inside, less a rim of rack top; the
// collets stand in its middle, with the same space between them as round them
ych     = [max(chamber_rim, flap_wall), min(fb - flap_wall, D - chamber_rim)];
y_cup   = max(y_cup_min, (ych[0] + ych[1]) / 2);
cg      = (ych[1] - ych[0] - collet_d) / 2;                 // that space
spread  = collet_d + cg;                                    // collet centre to centre
function cx(k) = (k - (nc - 1) / 2) * spread;               // collet k, from the chamber's middle
flap_l  = (nc - 1) * spread + collet_d + 2 * (cg + chamber_rim);

// flap, left end: a rib past the last pocket (and a little more where that pocket sits
// on a step), and the hinge ear clear of the last number
x0      = max(x_tube(n-1) + hole_w(tubes[n-1])/2 + rib + (top(n-1) > Hb ? 1 : 0),
              x_tube(n-1) + label_w(n-1)/2 + ear_clear + ear_w + ear_gap);
x1      = x0 + flap_l;                                      // flap, right end
W       = has_flap ? x1 + ear_gap + ear_w                   // rack length
                   : x_tube(n-1) + hole_w(tubes[n-1])/2 + end_wall;
x_cup   = (x0 + x1) / 2;
ears    = [x0 - ear_gap - ear_w, x1 + ear_gap];             // left edge of each ear
pin_len = W - pin_stop - ears[0];

keys    = [for (i = key_at) x_tube(i)];
echo(str("rack ", W, " x ", D, " x ", Hb, " to ", max([for (i = [0:n-1]) top(i)]), " mm tall, tubes stand ",
         stick_up, " mm up", has_flap ? str("; plus ", -A[0] + knuckle_r, " mm of hinge in front") : "",
         len(keys) > 1 ? str("; screw spacing ", keys[1] - keys[0], " mm") : "; one screw"));
if (has_flap) echo(str("flap ", flap_l, " x ", fb - A[0] + knuckle_r, " x ", flap_h, " mm, ridge ", fin_h,
         " mm on top; pin ", pin_len, " mm; collet heads stand ", head_up, " mm up; chamber ", (nc - 1) * spread + collet_d + 2*cg, " x ", ych[1] - ych[0], " x ", collet_sink, " mm deep, ", cg, " mm round", nc > 1 ? " and between" : "", " the collets"));

// ======================================================================
// Rack
// ======================================================================

// plan: front corners rounded, except the right one when the hinge ear goes there
module rack_plan() {
  hull() {
    translate([corner_r, corner_r]) circle(r=corner_r);
    if (has_flap) translate([W - 1, 0]) square([1, 1]);
    else translate([W - corner_r, corner_r]) circle(r=corner_r);
    translate([0, D - 1]) square([W, 1]);
  }
}

// a length of the rack from x = a to b, h tall, its top and bottom edges chamfered
module block(a, b, h) {
  hull() {
    linear_extrude(h) offset(delta=-edge_ch) section(a, b);
    translate([0, 0, edge_ch]) linear_extrude(h - 2*edge_ch) section(a, b);
  }
}
module section(a, b) { intersection() { rack_plan(); translate([a, -1]) square([b - a, D + 2]); } }

// where the rack steps between pockets i and i+1: the taller side keeps a whole rib,
// the lower side a landing
function pocket_l(i) = x_tube(i) - hole_w(tubes[i])/2;
function pocket_r(i) = x_tube(i) + hole_w(tubes[i])/2;
function step_x(i) = top(i) > top(i+1) ? pocket_r(i) + rib : pocket_l(i+1) - rib;
// runs of pockets on one step: [first, last]
starts = [for (i = [0:n-1]) if (i == 0 || top(i) != top(i-1)) i];
runs   = [for (k = [0:len(starts)-1]) [starts[k], k == len(starts)-1 ? n-1 : starts[k+1] - 1]];

// the shop mark: on the front of the first step (the 1/4" bits, by default), centred
// under its pockets, and in the middle of the face between their numbers and the bottom
mark_gap = 4;
mark_run = runs[0];
mark_x   = (x_tube(mark_run[0]) + x_tube(mark_run[1])) / 2;
mark_lo  = edge_ch + mark_gap;
mark_hi  = top(mark_run[0]) - txt_down - txt/2 - mark_gap;
mark_h   = shop_mark ? max(0, min(shop_mark_h, mark_hi - mark_lo,
                                  (pocket_r(mark_run[1]) - pocket_l(mark_run[0]) - 2) / rdt_mark_aspect())) : 0;
mark_z   = (mark_lo + mark_hi) / 2;
if (shop_mark) echo(str("shop mark ", mark_h * rdt_mark_aspect(), " x ", mark_h, " mm"));

// the rack's body: full length at the lowest height, stepped up round the longer tubes
module body() {
  block(0, W, Hb);
  for (r = runs) if (top(r[0]) > Hb)
    block(r[0] == 0 ? 0 : step_x(r[0] - 1), r[1] == n-1 ? (has_flap ? x0 - 1 : W) : step_x(r[1]), top(r[0]));
}

// outline round the collets' heads
module heads_2d(grow=0) {
  hull() for (k = [0:1:nc-1]) translate([cx(k), 0]) circle(d=collet_d + 2*grow);
}

module pocket(i) {
  it = tubes[i];
  S = hole_w(it);
  translate([-S/2, -S/2, floor_t]) cube([S, S, top(i) - floor_t + 1]);
  // open floor inside the ledge
  translate([-(S/2 - ledge), -(S/2 - ledge), -1]) cube([S - 2*ledge, S - 2*ledge, floor_t + 2]);
  // lead-in round the mouth
  translate([0, 0, top(i)]) hull() {
    linear_extrude(0.01) square(S + 2*chamfer, center=true);
    translate([0, 0, -chamfer]) linear_extrude(0.01) square(S, center=true);
  }
}

// the chamber, seen from above, round (x_cup, y_cup): the same space all round the collets
module chamber_2d() { heads_2d(cg); }
// a shallow chamber under the flap, and in its floor a hole for each collet's narrow
// end; a lead-in round each mouth
module collet_holes() {
  d = nose_d + nose_fit;
  zf = Hb - collet_sink;                      // the chamber floor: the collets' shoulders rest here
  for (k = [0:1:nc-1]) translate([cx(k), 0, 0]) {
    translate([0, 0, zf - nose_l - nose_extra]) cylinder(d=d, h=nose_l + nose_extra + 1);
    translate([0, 0, zf - chamfer]) cylinder(d1=d, d2=d + 2*chamfer + 0.02, h=chamfer + 0.01);
  }
  translate([0, 0, zf]) linear_extrude(collet_sink + 1) chamber_2d();
  hull() {
    translate([0, 0, Hb - chamfer]) linear_extrude(0.01) chamber_2d();
    translate([0, 0, Hb]) linear_extrude(0.01) offset(r=chamfer) chamber_2d();
  }
}

// keyhole: enter at the bottom, slide down so the shank rides up the slot
module keyhole(x) {
  translate([x, D, key_z]) {
    translate([0, -key_lip - key_deep, 0]) rotate([-90, 0, 0]) cylinder(d=head_d, h=key_lip + key_deep + 1);
    hull() for (z = [0, key_slide])
      translate([0, -key_lip - key_deep, z]) rotate([-90, 0, 0]) cylinder(d=head_d, h=key_deep);
    hull() for (z = [0, key_slide])
      translate([0, -key_lip - 0.01, z]) rotate([-90, 0, 0]) cylinder(d=shank_d, h=key_lip + 1);
  }
}

// pocket i's number on the front face, under it, txt_depth deep; extra pokes it out
// past the face, for cutting
module label(i, extra=0) {
  translate([x_tube(i), txt_depth, top(i) - txt_down]) rotate([90, 0, 0])
    linear_extrude(txt_depth + extra) offset(delta=txt_bold)
      text(tubes[i][0], size=txt, font=font, halign="center", valign="center");
}
// the shop mark, inlaid like the numbers
module mark(extra=0) {
  if (mark_h > 0)
    translate([mark_x, txt_depth, mark_z]) rotate([90, 0, 0])
      linear_extrude(txt_depth + extra) offset(delta=txt_bold) rdt_mark(mark_h);
}
module rack_labels() { for (i = [0:n-1]) label(i); mark(); }

// the flap's label, on its top
module top_label(extra=0) {
  translate([x_cup, (front_ch + fb - fin_back - fin_t/2) / 2, Hb + flap_h - top_depth])
    linear_extrude(top_depth + extra) offset(delta=txt_bold)
      text(flap_text, size=txt, font=font, halign="center", valign="center");
}

// extrude a [y, z] profile along x, from x to x + len
module along_x(x, len) { translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(len) children(); }

// ear: round the axis, run down into the front face
module ear_2d() {
  hull() {
    translate(A) circle(r=knuckle_r);
    translate([-0.01, Hb - ear_drop]) square([1, ear_drop - 0.5]);
  }
}

module pin_hole(x, len, d) { translate([x, A[0], A[1]]) rotate([0, 90, 0]) cylinder(d=d, h=len); }

module rack() {
  difference() {
    union() {
      body();
      if (has_flap) for (x = ears) along_x(x, ear_w) ear_2d();
    }
    for (i = [0:n-1]) translate([x_tube(i), y_pk, 0]) pocket(i);
    if (has_flap) translate([x_cup, y_cup, 0]) collet_holes();
    for (i = [0:n-1]) label(i, 0.01);
    mark(0.01);
    for (x = keys) keyhole(x);
    if (has_flap) pin_hole(ears[0] - 1, W - pin_stop - ears[0] + 1, pin_d);
  }
}

// ======================================================================
// Flap, closed: open side down on the rack's top
// ======================================================================

module flap_part() {
  difference() {
    union() {
      translate([x0, 0, Hb]) difference() {
        // box, top edges chamfered
        hull() {
          linear_extrude(flap_h - edge_ch) square([flap_l, fb]);
          linear_extrude(flap_h) offset(delta=-edge_ch) square([flap_l, fb]);
        }
        // front top edge cut back
        translate([-1, 0, 0]) rotate([90, 0, 90]) linear_extrude(flap_l + 2)
          polygon([[-1, flap_h - front_ch - 1], [front_ch + 1, flap_h + 1], [-1, flap_h + 1]]);
      }
      // hinge bead along the front
      along_x(x0, flap_l) hull() {
        translate(A) circle(r=knuckle_r);
        translate([A[0], Hb]) square([-A[0] + 0.01, 2 * knuckle_r]);
      }
      // ridge to pull it open
      translate([x_cup - flap_l * 0.3, fb - fin_back, Hb + flap_h - 0.01]) hull() {
        translate([0, -fin_t/2, 0]) cube([flap_l * 0.6, fin_t, 0.01]);
        translate([0, 0, fin_h - fin_t/2]) rotate([0, 90, 0]) cylinder(d=fin_t, h=flap_l * 0.6);
      }
    }
    // inside: round the collets, out to the flap's front and back walls, its front top
    // edge cut back to keep the wall whole under the cut-back outside
    difference() {
      translate([0, 0, Hb - 1]) linear_extrude(flap_h - flap_roof + 1) hull() {
        translate([x_cup, flap_wall + collet_d/2 + cg]) heads_2d(cg);
        translate([x_cup, max(flap_wall, fb - flap_wall - collet_d - 2*cg) + collet_d/2 + cg]) heads_2d(cg);
      }
      let(zb = Hb + flap_h - front_ch - flap_wall * sqrt(2))
        along_x(x0 - 1, flap_l + 2) polygon([[-1, zb - 1], [fb + 1, zb + fb + 1], [-1, zb + fb + 1]]);
    }
    top_label(0.01);
    pin_hole(x0 - 1, flap_l + 2, pin_free);
  }
}

// flap opened by b degrees about the hinge
module about_hinge(b) { translate([0, A[0], A[1]]) rotate([b, 0, 0]) translate([0, -A[0], -A[1]]) children(); }
module flap_open(b) { about_hinge(b) flap_part(); }

// Preview only: tubes and collets in place
module contents() {
  for (i = [0:n-1]) let(it = tubes[i], w = it[2][0])
    translate([x_tube(i) - w/2, y_pk - w/2, floor_t]) cube([w, w, it[2][1]]);
  if (has_flap) for (k = [0:1:nc-1]) translate([x_cup + cx(k), y_cup, Hb - collet_sink - nose_l]) {
    cylinder(d=nose_d, h=nose_l);
    translate([0, 0, nose_l]) cylinder(d=collet_d, h=head_up);
  }
}

open_angle = 262;    // preview: hanging in front, resting on the rack

if (part == "rack") rack();
if (part == "rack_labels") rack_labels();
if (part == "flap" && has_flap) translate([0, 0, -Hb]) flap_part();      // open side on the bed
if (part == "flap_label" && has_flap) translate([0, 0, -Hb]) top_label();
if (part == "preview" || part == "preview_open") {
  color("goldenrod") rack();
  color("black") rack_labels();
  color("white", 0.8) contents();
  if (has_flap) {
    if (part == "preview") { color("lightsteelblue", 0.6) flap_part(); color("black") top_label(); }
    else about_hinge(open_angle) { color("lightsteelblue", 0.9) flap_part(); color("black") top_label(); }
  }
}
