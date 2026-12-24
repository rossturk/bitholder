# bitholder

A wall rack for CNC router bits that come in square plastic tubes, like the ones in a
Shapeoko / Carbide 3D endmill starter set, with a covered spot for your spare collets.
It's parametric, built in OpenSCAD: set how many tubes of each size, label each one, and
print it. It hangs on two screws, on a wall or inside the machine's enclosure.

![The rack, loaded, with the collet flap open](images/bitholder.png)

- **Tubes stand upright**, a bit over half in: lift one straight out, drop it back.
  Every tube stands the same height above the rack, about 33 mm; the longer 1/4" tubes
  sit deeper, and the rack steps up round them.
- **Labels** go under each pocket, inlaid in a second color.
- **Chips fall through**: each pocket floor is a narrow ledge, open in the middle.
- **Collets** stand narrow end down in a shallow chamber at the right end, under a flap
  that flips forward and hangs in front of the rack. Its own weight holds it shut.
- **Two parts, no supports**: the rack and the flap. The hinge pin is a piece of 1.75 mm
  filament.

## Set it up

Open `bitholder.scad` in [OpenSCAD](https://openscad.org) and open the Customizer
(Window > Customizer), or edit the settings at the top of the file. Tubes go left to
right: 1/4", then V-bits, then 1/8".

| Setting | Default | What it does |
|---|---|---|
| `quarter_count` | 4 | how many 1/4" shank tubes |
| `quarter_labels` | `201,201,202,251` | their labels, left to right |
| `vbit_count` | 2 | how many large tubes (Carbide 3D's V-bits) |
| `vbit_labels` | `301,302` | |
| `eighth_count` | 7 | how many 1/8" shank tubes |
| `eighth_labels` | `PCB,101,102,111,112,121,51629` | |
| `collet_count` | 2 | collets under the flap, 0 to 4; 0 drops the flap |
| `flap_text` | `collets` | engraved on the flap |
| `shop_mark` | `false` | inlay the RDT shop mark under the 1/4" bits' numbers |
| `shop_mark_h` | 18 | its height in mm; it shrinks to fit if there isn't room |

**Labels** are comma-separated. Leave one empty for a pocket with no label (`201,,202`).
If there are fewer labels than tubes, the rest are blank.

**Tube sizes** are in inches, `[width across flats, length]`, measured from Carbide 3D
tubes: 1/4" `[0.49, 3.43]`, 1/8" `[0.49, 2.80]`, V-bit `[0.71, 2.81]`. Bits from another
maker may come in different tubes: measure yours. Any group can hold any tube size, so
the V-bit group works for other large tubes too.

**Collet sizes** are also in inches, measured from Makita RT0701 collets: 0.55" at the
widest, 0.63" end to end, and a narrow end 0.40" across and 0.40" long. The narrow end
goes in a hole and the collet rests on its shoulder. Measure yours if your router is
different.

**Shop mark**: off unless you set `shop_mark` to `true`. The mark comes from
`rdt_mark.scad`: to use your own, replace the polygon in that file with your mark's
outline.

**Fit**: `fit` is the clearance round each tube (0.6 mm in total). Raise it if tubes
stick, lower it if they rattle. `pocket_d` (38 mm) sets how deep the shortest tubes sit.

After a render, the OpenSCAD console shows the rack's size, the screw spacing and the
hinge pin's length.

## Print it

Export each part to its own STL by setting `part` to `rack`, `rack_labels`, `flap` and
`flap_label` in turn. Each part is already in its printing position.

- **Rack**: bottom on the bed. With the default tubes it's about 296 mm long, so it
  needs a big bed (it runs front to back on a Bambu H2D). For a smaller bed, use fewer
  tubes.
- **Flap**: open side on the bed. Its roof bridges the cavity.
- **Labels**: load `rack_labels` (the numbers and the shop mark) and `flap_label` as
  parts of the rack and the flap, set to a second filament. Leave them out for plain
  engraving.
- **No supports.** 15% infill is plenty.

### Bambu Studio

`make_3mf.py` exports the STLs and packs them into `bitholder.3mf`, ready to open: two
objects, with the labels already set to filament 2. Settings pass through to OpenSCAD:

```
python3 make_3mf.py
python3 make_3mf.py -D eighth_count=5 -D 'eighth_labels="101,102,111,112,121"'
```

It's laid out for a Bambu H2D, with the rack front to back down the left side and the
prime tower's usual spot left clear. It finds OpenSCAD on your PATH, in /Applications on
a Mac, or at `$OPENSCAD`.

Bambu Studio says the file "is not from Bambu Lab" and loads geometry and colors only.
That's expected: your printer and filament settings stay as they are.

## Hang it

1. Drive two pan-head wood screws (#8 or M4, heads about 8 mm across), level, at the
   screw spacing the console shows (about 182 mm by default). Leave each head about
   3 mm off the wall.
2. Hang the rack over the heads and slide it down about 10 mm.
3. Leave about 9 cm clear above the rack to lift the longest tubes out. Inside an
   enclosure, keep it out of the gantry's path.

**Hinge**: cut a straight piece of 1.75 mm filament to the pin length the console shows
(about 53 mm by default). Push it in from the left, through the left ear and the flap,
and into the right ear. If it walks out over time, add a drop of CA glue at the left end.

## Files

- `bitholder.scad`: the design
- `make_3mf.py`: exports the STLs and builds the Bambu Studio 3MF
- `rdt_mark.scad`: the RDT shop mark's outline
- `bitholder_*.stl`, `bitholder.3mf`: the default rack, ready to print

## License

MIT: see [LICENSE](LICENSE). The exception is `rdt_mark.scad`, whose outlines are three
glyphs from [LINE Seed JP](https://github.com/line/seed) by LY Corporation, under the SIL
Open Font License 1.1.
