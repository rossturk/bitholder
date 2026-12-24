#!/usr/bin/env python3
"""Export the bit rack's parts from bitholder.scad and pack them into one 3MF for Bambu
Studio, laid out on the plate of a Bambu H2D.

No Bambu application tag on purpose: Bambu then loads it as a model (geometry, parts
and their filament slots) and keeps your own printer and filament settings.

Two objects, each made of two parts that keep their positions:
  bit rack: rack body (filament 1) + numbers (filament 2)
  flap:     flap body (filament 1) + label (filament 2)
An object whose STLs aren't all there is left out: that's how a rack set up with no
collets, and so no flap, comes out.

On the plate, the rack turns to run front to back down the left side, and the flap
sits front right, which keeps the prime tower's default spot clear. It prints each
object's footprint, its margins to the area both nozzles reach, and how far it is from
the prime tower, and warns if the rack is too long for the plate.

Usage:
  python3 make_3mf.py                      export the STLs from bitholder.scad, then pack them
  python3 make_3mf.py -D eighth_count=5    ...passing settings through to OpenSCAD
  python3 make_3mf.py --no-export          pack the STLs already in this folder

It finds OpenSCAD on your PATH, in /Applications on a Mac, or at $OPENSCAD.
Writes bitholder.3mf, and the STLs next to it.
"""
import struct, uuid, zipfile, os, math, sys, shutil, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
BODY, LABEL = 1, 2          # filament slots
# H2D: both nozzles reach X 25-325, Y 0-320. The prime tower's default spot is (165, 250):
# it's 60 wide, and as deep as the purge needs.
BOTH = (25, 325, 0, 320)
RACK_X = BOTH[0] + 15          # the rack's left side, front to back down the plate
FLAP_AT = (285, 45)            # the flap's centre
TOWER = (165, 225, 250, 320)   # where the prime tower goes, at most

OBJECTS = [
    ("bit rack", [("rack", "bitholder_rack.stl", BODY), ("numbers", "bitholder_rack_labels.stl", LABEL)]),
    ("flap",     [("flap", "bitholder_flap.stl", BODY), ("label", "bitholder_flap_label.stl", LABEL)]),
]
IDENTITY = "1 0 0 0 1 0 0 0 1 0 0 0"   # a 3MF transform that leaves a part where it is


def find_openscad():
    """The OpenSCAD program: $OPENSCAD, else `openscad` on the PATH, else the Mac app.
    Exits with a message if there's none."""
    for c in (os.environ.get("OPENSCAD"), shutil.which("openscad"),
              "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD"):
        if c and os.path.exists(c):
            return c
    sys.exit("OpenSCAD not found: install it, or set OPENSCAD to its path")


def export_parts(extra):
    """Export every part in OBJECTS to its STL in this folder, passing `extra` (OpenSCAD
    arguments, such as -D settings) through. Each STL is deleted first, so none is left
    over from an earlier run. A part that comes out empty (the flap, with no collets) is
    not written, and so its object is left out of the 3MF; any other OpenSCAD failure
    stops the script. Uses OpenSCAD's faster Manifold backend if it has one."""
    exe = find_openscad()
    fast = "--backend" in subprocess.run([exe, "--help"], capture_output=True, text=True).stderr
    scad = os.path.join(HERE, "bitholder.scad")
    for _, parts in OBJECTS:
        for _, f, _ in parts:
            out = os.path.join(HERE, f)
            if os.path.exists(out):
                os.remove(out)
            part = f[len("bitholder_"):-len(".stl")]
            cmd = [exe] + (["--backend=manifold"] if fast else []) + ["--export-format", "binstl",
                   "-D", f'part="{part}"'] + extra + ["-o", out, scad]
            r = subprocess.run(cmd, capture_output=True, text=True)
            if r.returncode != 0 and "top level object is empty" not in r.stderr:
                sys.exit(f"OpenSCAD failed on {part}:\n{r.stderr}")
            print(f"exported {f}" if os.path.exists(out) else f"{part}: nothing to export, left out")


def read_stl(path):
    """An STL file, ASCII or binary, as (vertices, faces): each vertex once (matched to
    5 decimal places), each face three vertex indices. Degenerate faces are dropped."""
    d = open(path, "rb").read()
    if d[:5] == b"solid" and b"facet" in d[:400]:
        pts = [tuple(float(x) for x in l.split()[1:4]) for l in d.decode().splitlines() if l.strip().startswith("vertex")]
        tris = [pts[i:i + 3] for i in range(0, len(pts), 3)]
    else:
        n = struct.unpack("<I", d[80:84])[0]
        tris = [[struct.unpack("<3f", d[96 + i * 50 + 12 * k: 108 + i * 50 + 12 * k]) for k in range(3)] for i in range(n)]
    verts, index, faces = [], {}, []
    for t in tris:
        f = []
        for p in t:
            key = tuple(round(c, 5) for c in p)
            if key not in index:
                index[key] = len(verts)
                verts.append(key)
            f.append(index[key])
        if len(set(f)) == 3:
            faces.append(f)
    return verts, faces


def mesh_xml(verts, faces):
    """One mesh as a 3MF <mesh> element."""
    v = "".join(f'<vertex x="{x:.5f}" y="{y:.5f}" z="{z:.5f}"/>' for x, y, z in verts)
    t = "".join(f'<triangle v1="{a}" v2="{b}" v3="{c}"/>' for a, b, c in faces)
    return f"<mesh><vertices>{v}</vertices><triangles>{t}</triangles></mesh>"


def load_objects():
    """[(object name, [(part name, (vertices, faces), filament slot), ...]), ...] for each
    object in OBJECTS whose STLs are all here; the others are left out."""
    loaded = []
    for name, parts in OBJECTS:
        files = [(pname, os.path.join(HERE, f), fil) for pname, f, fil in parts]
        if all(os.path.exists(f) for _, f, _ in files):
            loaded.append((name, [(pname, read_stl(f), fil) for pname, f, fil in files]))
    return loaded


def plan_bounds(meshes):
    """(min x, max x, min y, max y) over all of an object's parts: its footprint, seen
    from above. Height doesn't matter for laying it out."""
    xs = [v[0] for _, (vs, _), _ in meshes for v in vs]
    ys = [v[1] for _, (vs, _), _ in meshes for v in vs]
    return min(xs), max(xs), min(ys), max(ys)


def place(name, meshes):
    """Where an object goes on the plate: turned about its own centre, then that centre
    moved to its spot. The rack turns 90 degrees to run front to back down the left side;
    the flap sits front right as it is. Returns (3MF transform, footprint on the plate as
    (min x, max x, min y, max y))."""
    b = plan_bounds(meshes)
    if name == "bit rack":
        deg, px, py = 90, RACK_X + (b[3] - b[2]) / 2, (BOTH[2] + BOTH[3]) / 2
        if b[1] - b[0] > BOTH[3] - BOTH[2] - 6:
            print(f"warning: the rack is {b[1] - b[0]:.0f} mm long, too long for this plate: use fewer tubes or collets")
    else:
        deg, (px, py) = 0, FLAP_AT
    c0 = ((b[0] + b[1]) / 2, (b[2] + b[3]) / 2)
    co, si = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    tx = px - (c0[0] * co - c0[1] * si)
    ty = py - (c0[0] * si + c0[1] * co)
    pts = [(x * co - y * si + tx, x * si + y * co + ty) for _, (vs, _), _ in meshes for x, y, _ in vs]
    footprint = (min(p[0] for p in pts), max(p[0] for p in pts), min(p[1] for p in pts), max(p[1] for p in pts))
    return f"{co:.6f} {si:.6f} 0 {-si:.6f} {co:.6f} 0 0 0 1 {tx:.4f} {ty:.4f} 0", footprint


def report(name, footprint):
    """Print an object's footprint, its margins to the area both nozzles reach (negative
    is outside it), and how far it is from the prime tower's spot."""
    x0, x1, y0, y1 = footprint
    gx = max(TOWER[0] - x1, x0 - TOWER[1], 0)
    gy = max(TOWER[2] - y1, y0 - TOWER[3], 0)
    print(f"{name}: x {x0:.0f}-{x1:.0f}, y {y0:.0f}-{y1:.0f}; margin to both-nozzle area: "
          f"left {x0 - BOTH[0]:.0f}, right {BOTH[1] - x1:.0f}, front {y0 - BOTH[2]:.0f}, back {BOTH[3] - y1:.0f}; "
          f"prime tower {math.hypot(gx, gy):.0f} away")


NS = ('xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02" '
      'xmlns:BambuStudio="http://schemas.bambulab.com/package/2021" '
      'xmlns:p="http://schemas.microsoft.com/3dmanufacturing/production/2015/06" requiredextensions="p"')
REL = "http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"
XML = '<?xml version="1.0" encoding="UTF-8"?>\n'


def write_3mf(loaded, transforms, out):
    """Write the 3MF: each object's parts as meshes in their own model file, an object
    in the root model made of those parts and placed by its transform, and Bambu's
    model_settings.config naming each part and setting its filament slot."""
    obj_models, root_objects, build_items, settings_objects, plate_items = [], [], [], [], []
    next_id = 1
    for k, (name, meshes) in enumerate(loaded):
        part_ids, sub = [], []
        for pname, (vs, fs), fil in meshes:
            pid = next_id; next_id += 1
            part_ids.append((pid, pname, fil, len(fs)))
            sub.append(f'<object id="{pid}" p:UUID="{uuid.uuid4()}" type="model">{mesh_xml(vs, fs)}</object>')
        oid = next_id; next_id += 1
        path = f"/3D/Objects/object_{k + 1}.model"
        obj_models.append((path, sub))
        comps = "".join(f'<component p:path="{path}" objectid="{pid}" p:UUID="{uuid.uuid4()}" transform="{IDENTITY}"/>'
                        for pid, *_ in part_ids)
        root_objects.append(f'<object id="{oid}" p:UUID="{uuid.uuid4()}" type="model"><components>{comps}</components></object>')
        build_items.append(f'<item objectid="{oid}" p:UUID="{uuid.uuid4()}" transform="{transforms[k]}" printable="1"/>')
        parts_xml = "".join(
            f'<part id="{pid}" subtype="normal_part"><metadata key="name" value="{pname}"/>'
            f'<metadata key="matrix" value="1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1"/>'
            f'<metadata key="extruder" value="{fil}"/><mesh_stat face_count="{nf}" edges_fixed="0" degenerate_facets="0" facets_removed="0" facets_reversed="0" backwards_edges="0"/></part>'
            for pid, pname, fil, nf in part_ids)
        settings_objects.append(f'<object id="{oid}"><metadata key="name" value="{name}"/><metadata key="extruder" value="{BODY}"/>{parts_xml}</object>')
        plate_items.append(f'<model_instance><metadata key="object_id" value="{oid}"/><metadata key="instance_id" value="0"/><metadata key="identify_id" value="{100 + k}"/></model_instance>')

    root = (f'{XML}<model unit="millimeter" xml:lang="en-US" {NS}>'
            '<metadata name="BambuStudio:3mfVersion">1</metadata>'
            '<metadata name="Title">bit rack</metadata>'
            f'<resources>{"".join(root_objects)}</resources>'
            f'<build p:UUID="{uuid.uuid4()}">{"".join(build_items)}</build></model>')
    model_rels = (f'{XML}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
                  + "".join(f'<Relationship Target="{p}" Id="rel-{i + 1}" Type="{REL}"/>' for i, (p, _) in enumerate(obj_models))
                  + '</Relationships>')
    settings = (f'{XML}<config>' + "".join(settings_objects)
                + '<plate><metadata key="plater_id" value="1"/><metadata key="plater_name" value=""/>'
                '<metadata key="locked" value="false"/>' + "".join(plate_items) + '</plate></config>')
    content_types = (f'{XML}<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
                     '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
                     '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>'
                     '<Default Extension="png" ContentType="image/png"/>'
                     '<Default Extension="config" ContentType="text/xml"/></Types>')
    rels = (f'{XML}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            f'<Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="{REL}"/></Relationships>')

    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", content_types)
        z.writestr("_rels/.rels", rels)
        z.writestr("3D/3dmodel.model", root)
        z.writestr("3D/_rels/3dmodel.model.rels", model_rels)
        for path, sub in obj_models:
            z.writestr(path.lstrip("/"), f'{XML}<model unit="millimeter" xml:lang="en-US" {NS}>'
                       f'<metadata name="BambuStudio:3mfVersion">1</metadata><resources>{"".join(sub)}</resources><build/></model>')
        z.writestr("Metadata/model_settings.config", settings)


def main(args):
    if "--no-export" in args:
        args.remove("--no-export")
    else:
        export_parts(args)
    loaded = load_objects()
    transforms = []
    for name, meshes in loaded:
        transform, footprint = place(name, meshes)
        transforms.append(transform)
        report(name, footprint)
    out = os.path.join(HERE, "bitholder.3mf")
    write_3mf(loaded, transforms, out)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1:])
