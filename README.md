# MakeMeULP — Cherry MX ULP keycap profiles

the content of this Repo allows you to export the following Keycaps with an Cherry ULP Mount:
- Subliminal Contradiction
- DES
- Chicago Stenographer
- mnhTTn
- your own (experimental) 

Furthmore, you can adjust the following: 
- Back growth of the spring fin 
- height, with a minimum of 0.5mm vertical thickness
    - this scales across the entire cap, so a 0.5mm SC will have a more shallow dish.
- size and spacing (Choc and MX) for all caps


Sprue support within their own files. 
or seperate scad file for mix and match 

the back growth is in an attempt to make the sound dampening fin easier to print. 
as of now this has not been tested. 

a lot of love goes out to the keycap creators respectively [`NOTICE.md`](NOTICE.md) 


after this point is AI Work, apologies for that. 
---

Independent OpenSCAD project for **Cherry MX Ultra Low Profile (ULP)** keycaps.
It is derived from Pseudoku's original keycap profile code via the
zzeneg/jusdisgi fork lineage (formerly published as PseudonymiCaps), but is now
focused exclusively on Cherry MX ULP profiles rather than the older Kailh
PG1316 work. See [`NOTICE.md`](NOTICE.md) for full attribution and licensing.

## Start here

### Open in OpenSCAD

Open one of the base customizers in `profiles/` with a current OpenSCAD build
(Manifold backend recommended):

- `profiles/ULP_Chicago_Steno.scad` — Chicago Steno family (`Alpha` / `Convex` / `Thumb`; `MX` / `Choc_18x17` / `Choc_17x17`)
- `profiles/ULP_DES.scad` — DES 17×17 ULP profile
- `profiles/ULP_Subliminal_Contradiction.scad` — SC family (`Alpha` / `Convex`; `MX` / `Choc`)
- `profiles/ULP_mnhttn.scad` — mnhTTn keycap with ULP socket cut (`spacing`: `MX` / `Choc`)

Use the Customizer controls for keycap shape, fit, wall presets, print presets,
and optional sprue batches.

### Export headlessly

From the repository root, using the staged watertight exporter:

```bash
nix-shell -p openscad python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.manifold3d --run \
  'python3 tools/export_ulp.py profiles/ULP_mnhttn.scad'
```

With no output path, exports are auto-named into `exports/` from the profile and
meaningful overrides:

```bash
# Single cap (socket-down design orientation)
python3 tools/export_ulp.py profiles/ULP_mnhttn.scad
# -> exports/ULP_mnhttn.stl

# Extreme wall preset + 4x2 sprue grid -> one watertight connected batch
python3 tools/export_ulp.py profiles/ULP_Subliminal_Contradiction.scad \
  --define 'top_wall_mode="0.05mm"' \
  --define sprue_enable=true --define columns=4 --define rows=2
# -> exports/ULP_Subliminal_Contradiction_wall0.05mm_grid4x2.stl

# Explicit output paths still work
python3 tools/export_ulp.py profiles/ULP_DES.scad path/to/out.stl
```

`--output-dir` selects another auto-export directory, and `--orientation
socket-up` / `--orientation tilted --tilt-angle 35` exports print-oriented STLs.

### Convert an arbitrary keycap STL to ULP

Use `tools/ulpify.py` to prepare an arbitrary keycap mesh (hollow shell or
solid blank) and cut the ULP socket through the normal staged exporter:

```bash
# Basic conversion (solidizes a standard hollow shell, output -> exports/)
python3 tools/ulpify.py my_keycap.stl

# Choc spacing + solve height for a 0.5 mm vertical top wall + 4x2 sprue grid
python3 tools/ulpify.py my_keycap.stl --spacing Choc \
  --wall-target 0.5 --sprue 4x2

# Already-solid blank / base on +Z source
python3 tools/ulpify.py source.stl --flip-z --assume-solid

# Print preset and orientation pass-through
python3 tools/ulpify.py my_keycap.stl --print-preset SLA_Tough \
  --orientation socket-up
```

Notes:

- Inputs should be watertight STL/OBJ/PLY (STEP if `gmsh` is installed), with
  the flat base at `z=0` and top toward `+Z`; use `--flip-z` for inverse models
  and `--assume-solid` for exterior-only solids.
- `--spacing keep|MX|Choc` preserves input XY or scales to the standard ULP
  footprints. `--wall-target` computes the Z scale automatically from the cap
  and cutter geometry.
- The scaled footprint must be large enough for the fixed 15 mm ULP socket;
  very low/thin caps may be rejected or warn about thin walls.
- Intermediate solidized blank can be kept with `--keep-blank path.stl`.
- `profiles/ULP_From_STL.scad` is the generic profile used by the script.
- Requires the exporter dependencies plus `rtree` (needed for wall-target ray
  sampling); with Nix add `python3Packages.rtree`.
- Input mesh licensing/provenance remains the user's responsibility.

### Repository map

| Path | Contents |
|---|---|
| `profiles/` | Four main base customizer profiles + `ULP_From_STL.scad` |
| `tests/` | Fit, fin, spring-fin and mixed-batch sprue coupons |
| `libraries/` | Shared ULP helpers/meshes, SC source meshes, scad-utils, etc. |
| `tools/` | Exporter, generic `ulpify.py` converter, wall/collision checks, asset generators |
| `reference/` | local mnhTTn source and reference notes/links |
| `stl/ULP_ThinWall_Test/` | Curated thin-wall test samples (see warning there) |
| `exports/` | Default auto-generated STL output (gitignored) |
| `NOTICE.md` | Provenance, credits and mixed-license details |
| `PRINTING.md` | Material/process presets, orientations and print cautions |

## How this differs from upstream

- Active focus is **Cherry MX ULP** only; the older Kailh PG1316 profile set
  and its cutout assets are referenced via upstream project links rather than
  bundled here.
- The profile families are consolidated into four main customizers in
  `profiles/`; variants/spacings are selected with their Customizer controls or
  `--define` overrides.
- Caps use a **solid subtractive** workflow: cap blank minus ULP socket cutter,
  exported through a staged Manifold pipeline for clean watertight STLs.
- SC profiles use original Pseudoku exterior meshes solidized for subtractive
  cutting; `mnhttn` uses fooker's CC0 source model.
- Added curated Customizer controls, per-row wall/height presets, SC rim/corner
  cutter relief, print material/process presets, print-orientation export,
  built-in sprue grids with low flat bars, and validation tools.
- Added auto-named batch exports (`exports/`) and explicit mixed-license /
  provenance documentation.

## Sources, credits and licensing

This repository combines several separately licensed components:

- Original DES/CS profile lineage: **Pseudoku / Asymplex**, via **zzeneg** and
  **jusdisgi** forks — GPL-3.0 (root `LICENSE`).
- SC exterior meshes in `libraries/SC/`: Pseudoku's Subliminal Contradiction
  release — **CC BY-NC 4.0** (non-commercial; see `libraries/SC/LICENSE.md`).
- `mnhttn` source in `reference/mnhttn/`: fooker/mnhttn — **CC0-1.0**.
- `libraries/scad-utils/`: Oskar Linde — **MIT/BSD**; `threads.scad`: Dan
  Kirshner — **GPL-3.0-or-later**.
- Cherry MX ULP documents/data sheets/reference CAD: obtained via
  [Keeb Supply's Cherry MX ULP page](https://keeb.supply/products/cherry-mx-ulp);
  **not redistributed in this repo**. Credit to Keeb Supply for hosting and
  Cherry for the source documents; no affiliation or endorsement is implied.

See [`NOTICE.md`](NOTICE.md) and [`reference/README.md`](reference/README.md) for
the full table and links.

# Detailed ULP profile notes


The active profiles in `profiles/` are Cherry MX ULP keycaps with the ULP
socket cut into the bottom.

Base profile customizers (the files to normally open):

- `profiles/ULP_Chicago_Steno.scad` — `variant`: `Alpha` / `Convex` / `Thumb`; `spacing`: `MX` / `Choc_18x17` / `Choc_17x17`
- `profiles/ULP_DES.scad` — DES 17×17 ULP profile
- `profiles/ULP_Subliminal_Contradiction.scad` — `variant`: `Alpha` / `Convex`; `spacing`: `MX` / `Choc`
- `profiles/ULP_mnhttn.scad` — mnhTTn keycap with the ULP socket cut and fit knobs; `spacing`: `MX` / `Choc`

There is only one main customizer per profile family. Use its Customizer
controls or `--define` overrides for variants/spacings, for example:

```bash
# SC Convex, MX spacing
python3 tools/export_ulp.py profiles/ULP_Subliminal_Contradiction.scad \
  --define 'variant="Convex"'

# Chicago Steno Choc 18x17
python3 tools/export_ulp.py profiles/ULP_Chicago_Steno.scad \
  --define 'spacing="Choc_18x17"'

# Chicago Steno 19.05 mx preset
python3 tools/export_ulp.py profiles/ULP_Chicago_Steno.scad
```

Tools and test coupons:

- `PRINTING.md` (material/process presets, orientation guidance, and print cautions)
- `tests/ULP_Fit_Test.scad` (clearance test coupon)
- `tests/ULP_Fin_Test.scad` (side-clip clearance × length coupon)
- `tests/ULP_Spring_Test.scad` (centre spring-fin back-growth coupon, sprued by default; `orientation_repeat` repeats the first growth values upside-down, max 10 blocks total)
- `tests/ULP_Sprue_Keycaps.scad` (batch exported keycap STLs on breakaway sprues)

### Other ULP keycap models

- `reference/mnhttn/mnhttn.stl` and `reference/mnhttn/mnhttn.step` — source geometry of a Cherry MX
  ULP keycap from [fooker/mnhttn](https://github.com/fooker/mnhttn) (CC0-1.0).
  The source model is a solid with its flat base on `+Z`; the flat base is there
  to receive the ULP cut. The folder currently contains one 1u model.
- `profiles/ULP_mnhttn.scad` — subtractive ULP-cut profile for the mnhTTn model. It
  flips the source so the flat base is at `z = 0` and cuts the same ULP socket
  as the other profiles, with the same `ulp_*` and `ulp_spring_*` knobs.
  Export it with `tools/export_ulp.py` like the CS/DES profiles.
  See `reference/mnhttn/README.md` for details.

The upstream Subliminal Contradiction release and reconstruction profiles live
at <https://github.com/pseudoku/Subliminal-Contradiction> (they are not bundled
here). The active ULP SC profile
(`profiles/ULP_Subliminal_Contradiction.scad`) uses
**solid exterior-only base meshes derived from Pseudoku's original SC STL
release** (`libraries/SC/`, CC BY-NC 4.0; see `libraries/SC/README.md` and
`LICENSE.md`) and subtract the ULP socket like `profiles/ULP_mnhttn.scad`. The original
STLs are hollow shells with an MX stem; `tools/build_sc_assets.py` extracts the
complete exterior surface, removes the cavity/stem and adds a flat base at
`z = 0`, preserving the original sculpted dish without reconstruction tuning.
`SC_Convex_2.25u.stl` has no original release file and is kept as a fallback
from the previous parametric reconstruction.

All ULP variants (SC, CS/DES and mnhttn) use the **subtractive** path: a solid
cap minus the ULP socket cutter. The SC profiles no longer use a hollow inner
shell, which removes the air gap between the ULP insert and the cap wall and
gives a continuous flat bottom around the socket. The exporter cleans
residual boolean slivers with a 0.003 mm Manifold simplification pass.

Each ULP profile exposes a compact, curated set of Customizer controls:

| Visible knob | Meaning |
|------|---------|
| `variant` | `profiles/ULP_Chicago_Steno.scad`: `Alpha` / `Convex` / `Thumb`; `profiles/ULP_Subliminal_Contradiction.scad`: `Alpha` / `Convex` |
| `spacing` | `MX` = 19.05 pitch; `Choc_18x17` / `Choc_17x17` in Chicago Steno; `Choc` = 17.4 × 16.4 mm footprint in SC and mnhttn (mnhttn scales exterior X/Y only; socket stays fixed) |
| `keyID` / `homeDot` | row/size selection and original homing-dot exterior where applicable |
| `sprue_enable`, `columns`, `rows`, `pitch_x`, `pitch_y` | built-in batch grid: repeat the cap on a `columns × rows` grid with breakaway bars (default off; max `columns × rows <= 10` pieces per JLCPCB-friendly connected batch) |
| `print_preset` | `MJF_PA12` (default, no change) / `SLA_Tough` (`+0.03 mm` fin clearance) / `FDM` (`+0.12 mm` fin clearance); see `PRINTING.md` |
| `ulp_spring_back_growth` | back-of-spring-fin thickness growth (mm), `0.01 mm` steps |
| `ulp_fin_clearance` | retention side-clip clearance/sizing (mm), `0.01 mm` steps |
| `top_wall_mode` | SC / mnhttn: `Default`, `0.9mm`, `0.8mm`, `0.7mm`, `0.5mm`, `0.4mm`, `0.3mm`, `0.2mm`, `0.1mm`, `0.05mm` automatic vertical top-wall preset (`0.5 mm` and below are extreme experiments) |
| `ulpHeightLift` / `mnhttn_height_trim` | manual height adjustment where supported (mm), `0.01 mm` steps; used when `top_wall_mode = Default` |

Integral socket geometry and internals are locked under `/* [Hidden] */` in the
Customizer (still defined internally so `-D` overrides and exporter modes keep
working): `ulp_fit`, `ulp_z_clearance`, `ulp_fin_thickness`, `ulp_fin_length`,
`ulp_fin_height`, `ulp_post_clearance`, `ulp_spring_enable` (fixed on),
`ulp_spring_back_side` (fixed `+1`), `ulp_spring_back_overlap`,
`ulp_spring_back_root_embed`, `ulp_spring_show`, and `ulp_mode`.

All visible numeric sliders use **0.01 mm steps**. The spring-fin back growth is
the only fin-position-related user control; the fin itself is not moved or
flipped. The four side retention clips are tuned only via
`ulp_fin_clearance`; their thickness/length/height trims are internal defaults
(`0`).

The 19.05 profiles start with `ulp_spring_enable = true` and
`ulp_spring_back_growth = 0.2`. This adds **one continuous swept growth** that
covers the entire back of the centre fin: from the real tip Z (0.20 mm), along
the original fin back curvature, to the root and up to the keycap flat. It is
generated from dense cross-sections of the fin (`libraries/ULP_Spring_Data.scad`)
so it matches the fin's X silhouette and back contour instead of forming a
separate centre bulge.

`ulp_spring_back_growth` accepts any millimetre value; there is no 0.1/0.2
quantization. Use e.g. `0.04`, `0.06`, `0.08`, `0.12`, `0.15`, `0.18`.
The growth is a uniform +Y offset of the fin back at every X and Z: the spring
facing face, tip Z, position and angle stay unchanged. There is no fillet or
designed root transition. The internal overlap (`ulp_spring_back_overlap = 0.08`)
is hidden inside the original fin for a robust volumetric union; the root is
continued at the root footprint to the cap flat and embedded a further
`ulp_spring_back_root_embed = 0.05 mm` into the flat.

`tests/ULP_Spring_Test.scad` prints a 4 × 2 grid of socket-up blocks with growth
values `0.00 / 0.04 / 0.08 / 0.12 / 0.16 / 0.20 / 0.24 / 0.28 mm`. Press a real
switch into each block **from above**. This is the same relative motion as
pressing the cap down onto a mounted switch: the fin enters the switch top
opening first, then reaches the spring. Check for binding or contact marks on
the switch top cover/housing during that insertion, not only when the switch is
fully seated. The fin should contact only the spring.

Because the growth continues at full thickness all the way to the keycap flat,
the switch top opening and spring see more fin material near the base during
insertion. If the switch binds going on, reduce `ulp_spring_back_growth`.

The Cherry interface drawing keeps the rest-position clearance at **0–0.07 mm**
and the end-position clearance at **0.13–0.37 mm**. The fin growth must not
consume those. The `reference/cherry_ulp/Cherry_MX_ULP(1).step` switch model is useful for
a first-pass clearance check, but it is not an official Cherry model; confirm
the final setting with a real switch and contact-marker test.

For advanced FDM fit tuning, `ulp_fit` is hidden from the Customizer but can
still be edited or overridden with `-D ulp_fit=0.05`; alternatively print
`tests/ULP_Fit_Test.scad` first to compare clearance values with a real switch.

`tests/ULP_Fin_Test.scad` prints a 4 × 4 matrix: rows vary `ulp_fin_clearance`,
columns vary `ulp_fin_length`. Each block is a small 17 × 17 × 2 mm socket
coupon. To test fin height instead, replace `fin_length = lengths[col]` with
`fin_height = lengths[col]`.

### CS 19.05 height warning

The Chicago Steno 19x19 minZ profile is very flat. With the ULP socket
subtracted, only ~0.1–0.2 mm of material remains above the socket at the
centre. That is not reliable. The related Cherry ULP Chicago Stenographer repo
labels its minimal-height versions “not reliably printable” and reports 33–66%
of MJF test prints developing holes; its reliable versions add +0.5 mm.

For that reason the CS 19.05 files default to:

```openscad
ulpHeightLift = 1.0; // 0 = minZ (not recommended), 0.5 = minimum, 1.0 = safe
```

The CS 19x19 body is scaled in X/Y by `19.05 / 19.0` to reach 19.05 MX pitch.
The ULP socket itself stays 15 mm and is not scaled.

To compare the three heights on your printer:

```bash
nix-shell -p openscad python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.manifold3d --run \
  './tools/make_cs19_height_test.sh'
```

The ULP socket geometry lives in `libraries/ULP.scad`, with the clean meshes
`libraries/ULP_Insert.stl`, `libraries/ULP_Cutout.stl` and
`libraries/ULP_Keepout.stl`. The insert keeps the functional lower socket
material (clip features, centre post/fin and required clearance/merge rim)
plus one continuous smaller top connection plate with chamfered outer edges:
14×14 mm at `z = 1.35` tapering inward to 11.2×11.2 mm at `z = 1.80`. The
full 15×15 thick top plate above `z ≈ 1.37` is removed; the insert is one
connected watertight piece (`122.57 mm³` vs `148.49 mm³` original).
`ULP_Cutout.stl` is the 15×15 socket cutter from `z = -2.0..1.8`
(`732.43 mm³`), with the below-base keepout block (`z = -2..0`) over the
socket footprint, so no material can remain in the empty switch space below
the cap base. `ULP_Keepout.stl` is that below-base block standalone;
`ulp_keepout()` exposes the same block parametrically. All ULP profiles use
the subtractive `ulp_cutout()` path:

```openscad
difference() {
    keycap(...);       // solid cap
    ulp_cutout();
}
```

Earlier SC versions used a hollow shell plus `ulp_insert()`, leaving a
~0.38 mm gap around the insert and a recursive-render bug; the current
subtractive profiles use `libraries/ULP.scad` instead. Old experimental socket
files are kept local-only under the gitignored `legacy/` folder.

## Breakaway sprues (JLCPCB / MJF batching)

Thin breakaway sprues connect separate parts into **one connected STL** for
MJF/SLS services such as JLCPCB, avoiding separate-part handling fees. The
sprue bars are designed to snap/cut off after printing.

Keycap grids use low flat rectangular bars (`2.0 mm` wide × `0.6 mm` tall,
bottom at `z = 0`, embed `0.5 mm`) so they stay below even the lowest SC cap
tops. The round `ulp_sprue_x/y` helpers (`0.8 mm` radius at `z = 1.0`) remain
for the spring-fin test coupon. Helpers live in `libraries/ULP_Sprue.scad`.
The shared `ulp_sprue_layout` / `ulp_sprue_grid` helpers place the first cap at
the origin and extend rows toward `-Y`, with bar ends just outside the
`±7.5 mm` ULP cutter box.

- **Built-in keycap batches (all four base profiles):** set
  `sprue_enable = true` and choose `columns`, `rows`, `pitch_x`, `pitch_y` in
  the profile Customizer. The default is `sprue_enable = false` so existing
  single-cap exports are unchanged. `columns * rows` is limited to **10**
  connected pieces per batch (JLCPCB-friendly maximum) and enforced by the
  profile/exporter. The exporter renders matching cap, socket, growth, and
  sprue stages for the whole grid and writes one connected, watertight batch
  STL:

  ```bash
  python3 tools/export_ulp.py profiles/ULP_Subliminal_Contradiction.scad \
    --define sprue_enable=true --define columns=4 --define rows=2
  # -> exports/ULP_Subliminal_Contradiction_grid4x2.stl
  ```

  Wrappers accept the same hidden controls, so `--define sprue_enable=true`
  works there too. `pitch_x`/`pitch_y` must exceed the cap footprint; standard
  default `20 mm` pitch is sized for 1u caps. Keep the canonical design
  orientation (socket down, bottom `z=0`) for sprue assembly.
- **Spring-fin test coupon:** `tests/ULP_Spring_Test.scad` connects its 4 × 2 blocks
  by default (`sprue_enable = true`). Set `sprue_enable = false` for separate
  blocks. Set `orientation_repeat = 4` or `5` to add upside-down copies of the
  first 4/5 growth values directly below the first row (capped at 10 blocks
  total) as a print-orientation test.
- **Mixed batches:** `tests/ULP_Sprue_Keycaps.scad` imports exported keycap STLs and
  places them on a grid with sprues between adjacent caps. Export each cap
  first (centered XY, bottom at z = 0, canonical orientation), then edit the
  count-based list:

  ```openscad
  cap_sets = [
      ["cap_r3.stl",  10],
      ["cap_r3_dot.stl", 2],
      ["cap_r2.stl",   8]
  ];
  columns = 5;
  pitch_x = 20;
  pitch_y = 20;
  cap_width_x = 18.4;
  cap_width_y = 18.4;
  ```

  Each `[filename, quantity]` entry is expanded that many times in order.
  For example, 40 identical caps is just `["cap_r3.stl", 40]`.
  Set `cap_width_x` / `cap_width_y` to the actual cap footprint so the rods
  reach the outer walls without entering hollow cavities. Use the current
  OpenSCAD snapshot with the Manifold backend. The flat bars sit on the base
  plane (`z = 0`), clear of the ULP socket and spring fin.

## Printing presets and orientation

See [`PRINTING.md`](PRINTING.md) for recommended orientations and starting
settings for MJF/SLS PA12 nylon, tough resin (SLA/DLP/LCD), and FDM. The
curated `print_preset` dropdown adds a conservative starting retention-fin
clearance offset (`MJF_PA12` = `0`, `SLA_Tough` = `+0.03 mm`, `FDM` =
`+0.12 mm`) on top of the manual `ulp_fin_clearance` knob; it does not silently
change the top wall or socket position.

`tools/export_ulp.py` also accepts `--orientation design` (default canonical
orientation), `--orientation socket-up`, or `--orientation tilted
--tilt-angle 35`. Rotation happens after boolean/cleanup on the finished
watertight mesh, and non-design orientations are re-zeroed at minimum Z and
centered in XY.

## Height / minimum-wall testing

Target minimum top-wall thickness: **1.0 mm**. (SC alpha nominal top
`topthickness = 1.2 mm`, SC convex `2.0 mm`; since the thinnest SC point is
above 1 mm the working floor is 1.0 mm for nylon/MJF/resin.)

Height controls:

- The mesh-based SC profile (`profiles/ULP_Subliminal_Contradiction.scad`; choose
  Alpha/Convex with `variant`) has `ulpHeightLift`: the exterior is
  scaled smoothly in Z about the `z = 0` base plane by
  `(nominal_height + ulpHeightLift) / nominal_height`. The base footprint and
  ULP socket stay fixed, the sidewall transitions smoothly with no shoulder or
  seam, and the dish depth scales with height (shallower when lowered).
- `profiles/ULP_mnhttn.scad` has `mnhttn_height_trim`: smoothly lower the cap by
  scaling the exterior in Z about the base plane by
  `(3.5 - trim) / 3.5`. The base and ULP socket stay fixed, and the dish depth
  scales with height (like the SC mesh profiles).
- SC and mnhttn also have `top_wall_mode`:
  `Default` / `0.9mm` / `0.8mm` / `0.7mm` / `0.5mm` / `0.4mm` / `0.3mm` /
  `0.2mm` / `0.1mm` / `0.05mm`. A numeric mode computes the smooth Z scale from
  calibrated per-keyID minimum top-surface Z (including the SC edge/corner
  relief) so the vertical top wall over the ULP cutter hits the nominal target;
  `Default` uses the manual height control. **`0.5 mm` and below are extreme
  experiments, not functional-use targets** (very fragile, shallow dish). The
  `0.1 / 0.05 mm` presets leave only a thin skin just above socket shine-through
  and are useful mainly for geometry / process-limit studies; verify with
  `0.25 mm` grid checks if you go this low.

Tools:

```bash
# Minimum top-wall thickness (vertical) for an exported cap STL:
python3 tools/check_top_wall.py --min-wall 1.0 cap.stl

# Add local normal-wall measurement and use the final 0.25 mm grid:
python3 tools/check_top_wall.py --grid-step 0.25 --normal --min-wall 1.0 cap.stl

# Export a profile at several height values and report top/normal wall:
python3 tools/sweep_height.py profiles/ULP_mnhttn.scad out/sweep \
  --knob mnhttn_height_trim --values 0.0 0.09 0.20 \
  --grid-step 0.25 --normal

python3 tools/sweep_height.py \
  profiles/ULP_Subliminal_Contradiction.scad out/sc_sweep \
  --knob ulpHeightLift --values -0.95 -1.16 -1.36 \
  --grid-step 0.25 --normal

# Collision check of an exported cap against the switch STEP:
python3 tools/check_collision.py cap.stl --travel 0 0.5 1.0 1.5
python3 tools/check_collision.py cap.stl --rest-z -0.5 --travel 0 0.5 1.0
```

`check_collision.py` requires `gmsh` for STEP input (or pass an STL with
`--switch`), plus `trimesh`, `manifold3d`, `scipy`, `networkx`. Defaults:
rotation `-90°` (cap Y → switch +X), cap center at switch `(0, -5.5)`, rest
cap bottom at switch `z = -0.3`. Contact with the spring is reported as allowed;
collisions with housing/base parts are failures. Tune `--rot`, `--x`, `--y`,
`--rest-z` to your physical assembly datum.

SC Alpha/Convex use an SC-only **outer edge/corner cutter relief** in
`profiles/ULP_Subliminal_Contradiction.scad`: a narrow perimeter frame (`|x| >= 6.9` or
`|y| >= 6.4 mm`, `z = 1.41..1.90 mm`) is subtracted from the SC cutter only.
This leaves extra cap material at the outer rim/corners without changing the
shared ULP insert/cutout meshes, exterior sculpt, retention-fin tops, or the
switch envelope. It keeps the outer corners/edges from being the first wall
breakthrough points at low heights. The shared CS/DES/mnhttn geometry and
collision behavior are unchanged.

Current top-wall findings with the original-mesh SC bases, the restored
chamfered connection plate, and the SC edge/corner relief (grid 0.25 mm,
vertical top wall; local normal-wall sampled at ~0.2 mm):

- SC Alpha default keyID 1: vertical wall ≈ `1.40 mm` (normal ≈ `1.73 mm`)
- SC Convex default keyID 1: vertical wall ≈ `2.05 mm` (normal ≈ `2.51 mm`)
- `mnhttn` at trim `0.0`: vertical wall ≈ `0.90 mm` (normal ≈ `1.35 mm`) —
  below the 1.0 mm guideline; original mnhttn height is accepted as-is

For experimental thinner builds, `stl/ULP_ThinWall_Test/` contains fifteen STLs
covering SC Alpha, SC Convex, and mnhttn at nominal vertical walls `0.9 / 0.8 /
0.7 mm` plus extreme `0.5 / 0.4 mm` samples, with a `summary.json` and
process/material cautions. Regenerate them with:

```bash
nix-shell -p openscad python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.manifold3d --run \
  './tools/make_thin_wall_sweep.sh'
```

The default design target remains **1.0 mm**; the 0.7–0.9 mm sweep is for
material/process testing only (MJF PA12 / tough resin candidates; FDM is not
recommended at these walls). The `0.5 mm` and `0.4 mm` samples are very extreme
geometry/process experiments near the scaling limit, with a significantly
shallower dish, and should not be treated as functional print settings. Keep the
ULP socket position and spring-bump clearances unchanged while testing; verify
with fine `0.25 mm` vertical + normal-wall checks and real prints. The
`top_wall_mode` dropdown also exposes `0.3 / 0.2 / 0.1 / 0.05 mm` geometry-limit
presets for SC and mnhttn; they are not included as STLs in this sweep.

The default exporter cleanup (`--clean-tolerance 0.003`, in mm) simplifies
boolean sliver triangles on the base cap and final result while keeping all
surfaces within 0.003 mm of the original geometry. If simplification would
create a non-manifold result (seen in some tight non-zero fin-clearance cuts),
the exporter keeps the unsimplified watertight mesh instead.

### OpenSCAD requirement

The ULP socket boolean is complex. OpenSCAD
2021.01 with CGAL fails on the direct preview/difference, and the Manifold
backend can preview it but often leaves tiny sliver triangles in the exported
STL. Use a current OpenSCAD development snapshot with the **Manifold** backend
for previewing (2026 snapshots use it by default). In the GUI, set
`Edit -> Preferences -> Advanced -> Backend -> Manifold`.

For a clean, printable STL, use the two-stage exporter:

```bash
nix-shell -p openscad python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.manifold3d --run \
  'python3 tools/export_ulp.py profiles/ULP_Chicago_Steno.scad'
```

The exporter renders the cap (`base`), the raw socket (`raw`) and the swept
spring-fin growth (`growth`) separately, then combines them with Manifold and
subtracts from the cap. It verifies the inputs and writes a watertight result.
`"final"` is for OpenSCAD preview only; `"base"`, `"raw"`, `"growth"` and
`"cutter"` are available modes in the ULP profiles. Use `--define
ulpHeightLift=0.5` (or any fit knob) to override a value without editing the
file. Use `--orientation socket-up` or `--orientation tilted --tilt-angle 35`
to export a print-oriented STL; the default `--orientation design` leaves the
canonical geometry unchanged. The `--add` flag remains for old additive
experiments but is not used by the current subtractive SC/CS/DES/mnhttn
profiles.

### Regenerating the meshes

### Drawing / reference position verification

The ULP socket layout was checked against Cherry's reference files hosted by
[Keeb Supply](https://keeb.supply/products/cherry-mx-ulp) (kept locally in the
gitignored `reference/cherry_ulp/` folder: `ulp_cap.stp`,
`Cherry_MX_ULP(1).step`, and the interface/design-guideline PDFs). The
reference cap transforms into cap
coordinates with:

- `x' = x`
- `y' = z_raw`
- `z' = y_raw + 1.4` (base plane `z = 0`)

Under that datum, the ULP insert matches the reference lower socket layout:
cavity inner boundary about `13.84 × 14.0 mm` (`13.85 ± 0.05` drawing),
central fin/post and the two pairs of retention clips at `x ≈ ±4.3..6.9`,
and the four switch-facing clip tips symmetric at `y ≈ ±6.30` (with wider
shoulders at `y ≈ ±6.58..6.62`). `ulp_fin_trims()` uses those measured
`±6.30` tip faces, so `ulp_fin_clearance` now trims all four retention clips
symmetrically without cutting an internal slot. Keep the drawing spring-bump
targets in mind: rest-position clearance `0–0.07 mm`, end-position
`0.13–0.37 mm`.

The clean ULP socket meshes were generated from the bottom 1.8 mm of a
known-good ULP cap. To regenerate them from a reference cap:

```bash
nix-shell -p openscad python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.manifold3d --run \
  './tools/generate_ulp_assets.sh /path/to/Cherry_CS_r3.stl'
```

The SC solid base meshes in `libraries/SC/` are built from Pseudoku's original
CC BY-NC 4.0 STLs with:

```bash
nix-shell -p python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.rtree python3Packages.manifold3d --run \
  'python3 tools/build_sc_assets.py --out libraries/SC'
```

If `SC_Convex_2.25u.stl` is missing, pass
`--fallback-convex-225 /path/to/solid_2.25u_base.stl` or keep the existing
file in `libraries/SC/`.

