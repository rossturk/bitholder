# root — sanity assessment

11 of 11 read · 0 unpredicted

Each entry below is one **reading**, of a function or of a whole file. An
agent was given its name, signature, neighboring names and comments — never
its body — and wrote down what it expected to find. Then it opened the file.
The gap between the two is the finding. A file's own entry is titled `the file
itself` and asks whether the header at the top describes what is actually in
there.

`read at` is a hash of the body as it was when the reading was made. When it
stops matching the code, the reading is marked STALE and goes back in the
queue.

What this is and how to add to it: [README.md](README.md)

## make_3mf.py

### the file itself
- spec 3 · read at `065c3f2a0dfb` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:03Z · by ross@rossturk.com · cold reading · reading 1 of its run
- expected: A script that finds OpenSCAD, exports each part of bitholder.scad to STL, reads the STLs into meshes, and assembles a 3MF with two objects (rack and flap), each with two parts/filament slots. It computes bounds, places objects on the H2D plate, prints a report, and writes the zip/XML. main orchestrates; missing STLs drop an object.
- found: Script exports STL parts from OpenSCAD (deleting old ones, tolerating empty parts), reads STLs, rotates/places rack and flap on an H2D plate with margin/prime-tower reporting, and writes a Bambu-style 3MF with per-part filament slots.
- predicted: most · documented: full · derivable: no · legible: most · trap: no

### `find_openscad`
- spec 3 · read at `b4a5eee2d171` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:02Z · by ross@rossturk.com · cold reading · reading 1 of its run
- expected: Checks the OPENSCAD environment variable, then shutil.which("openscad"), then the Mac app path /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD if it exists. If none found, exits via sys.exit with a message. Returns the path string. Not test code.
- found: Iterates candidates ($OPENSCAD, which("openscad"), Mac app path), returns the first that exists, else sys.exit with a message.
- predicted: full · documented: none · derivable: yes · legible: full · trap: no · test: no

### `export_parts`
- spec 3 · read at `765b9db1d7ab` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:02Z · by ross@rossturk.com · cold reading · reading 1 of its run
- expected: Loops over the OBJECTS parts, deletes any existing STL, runs openscad via subprocess with -o stl and -D part selection plus extra args (and manifold backend if available), skips empty output without writing, and exits on other failures. Not test code; it's production script logic.
- found: Finds openscad, detects Manifold backend support via --help, then for each part in OBJECTS deletes the old STL, derives the part name from the filename, runs openscad with -D part=..., and tolerates only the 'top level object is empty' failure; otherwise exits. Prints whether exported or left out.
- predicted: most · documented: full · derivable: no · legible: full · trap: no · test: no

### `read_stl`
- spec 3 · read at `a0f7ebb23d26` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:02Z · by ross@rossturk.com · cold reading · reading 1 of its run
- expected: Reads the file bytes, detects binary vs ASCII STL (probably by checking the size matches 84+50*n header count), parses triangles with struct or text split. Dedupes vertices via a dict keyed on coordinates rounded to 5 decimals, builds faces as index triples, skips faces with repeated indices. Returns (vertices, faces). Not test code.
- found: Reads STL, detects ASCII (starts with "solid" and "facet" in first 400 bytes) vs binary (struct unpack of count and 50-byte records), dedupes vertices rounded to 5 places, drops faces with repeated indices, returns (verts, faces).
- predicted: full · documented: none · derivable: yes · legible: full · trap: no · test: no

### `mesh_xml`
- spec 3 · read at `90729ce94fb6` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:02Z · by ross@rossturk.com · cold reading · reading 1 of its run
- expected: Builds a 3MF <mesh> XML string: a <vertices> block with one <vertex x y z/> per vert, and a <triangles> block with one <triangle v1 v2 v3/> per face, wrapped in <mesh>. Likely uses an f-string with join and formatted floats; returns a string.
- found: Builds a 3MF mesh element string with vertices formatted to 5 decimals and triangles from face index triples.
- predicted: full · documented: none · derivable: yes · legible: full · trap: no · test: no

### `load_objects`
- spec 3 · read at `8cd8c6d2a4ab` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:07Z · by ross@rossturk.com · cold reading · reading 2 of its run
- expected: Iterates over a module-level OBJECTS table; for each object, checks that every part's STL file exists in an output dir, and if so reads each with read_stl and builds (name, [(part, mesh, slot)]) entries. Objects with missing files are skipped. Returns the list. Not test code.
- found: For each object in OBJECTS, resolves part STL paths against HERE; if all exist, reads them with read_stl and appends (name, [(part, mesh, filament)]). Objects with missing files are skipped.
- predicted: full · documented: none · derivable: yes · legible: full · trap: no · test: no

### `plan_bounds`
- spec 3 · read at `afacf965bb45` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:07Z · by ross@rossturk.com · cold reading · reading 2 of its run
- expected: Takes an object's meshes (list of (verts, faces) parts), gathers all vertices, and returns a tuple (min x, max x, min y, max y) via min/max over the x and y coordinates.
- found: Returns (minx, maxx, miny, maxy) over all vertices of all parts; meshes are 3-tuples whose middle element is (verts, faces).
- predicted: most · documented: full · derivable: no · legible: full · trap: no · test: no

### `place` — LEGIBLE SOME
- spec 3 · read at `fbfe32cb27b4` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:08Z · by ross@rossturk.com · cold reading · reading 2 of its run
- expected: Computes the bounding box of the meshes' vertices, its centre, applies a 90 degree rotation for "rack" (none for flap), then translates the centre to a plate position (left side for rack, front right for flap). Returns a 3MF transform string of 12 numbers and the rotated footprint bounds. Not test code.
- found: Takes plan bounds, picks rotation and target centre (rack: 90 degrees, x at RACK_X plus half the bounds' y extent, y centred in BOTH, with a too-long warning; flap: 0 degrees at FLAP_AT). Computes the translation so the rotated centre lands on the target, transforms all vertices to get the footprint, and returns a 3MF transform string plus the footprint.
- predicted: most · documented: most · derivable: no · legible: some · trap: no · test: no

### `report`
- spec 3 · read at `2cd36cf707d7` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:10Z · by ross@rossturk.com · warm reading · reading 2 of its run
- expected: Unpacks the footprint tuple and prints one line with the name, x and y extents, margins to the both-nozzle area (left/right/front/back relative to BOTH), and the distance to the prime tower rectangle computed with hypot of the x and y gaps (zero when overlapping). Not test code.
- found: Prints footprint extents, margins to the BOTH area, and the rectangle-to-rectangle distance to the prime tower (hypot of axis gaps, 0 if overlapping).
- predicted: full · documented: full · derivable: no · legible: full · trap: no · test: no
- note: I had read the whole file in task 1, so this reading is warm.

### `write_3mf` — LEGIBLE SOME
- spec 3 · read at `1d6c4504d0ee` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:13Z · by ross@rossturk.com · cold reading · reading 3 of its run
- expected: Opens a zip at out; writes [Content_Types].xml and _rels/.rels, one 3D/Objects/object_N.model per object containing mesh_xml for each part, a root 3D/3dmodel.model with component objects referencing those files and build items with the transform strings, and Metadata/model_settings.config XML naming parts and extruder slots. Not test code.
- found: Builds 3MF XML strings per object (part meshes in per-object model files, root model with components and build items using transforms, Bambu model_settings.config with names/extruders/plate instances) and zips them with content types and rels. Part ids, UUIDs, and a fixed identify_id of 100+k are generated; all parts get identity transforms.
- predicted: most · documented: full · derivable: no · legible: some · trap: no · test: no

### `main`
- spec 3 · read at `083139f3b84e` · commit `936d92b` · read by claude-sonnet-5-5 · asked for sonnet · via claude · when 2026-12-24T20:20:07Z · by ross@rossturk.com · cold reading · reading 2 of its run
- expected: Finds OpenSCAD, exports the parts to STLs in a temp dir, loads the objects, plans bounds, places them on the plate, reports, and writes the 3MF to the output path from args. Not test code.
- found: Optionally skips export via --no-export flag (else export_parts(args)), loads objects, places each and reports its footprint, then writes bitholder.3mf next to the script. No find_openscad call here, no temp dir, output path fixed.
- predicted: most · documented: none · derivable: yes · legible: full · trap: no · test: no
