# mnhTTn keycaps

Cherry MX ULP keycap from fooker's [mnhTTn](https://github.com/fooker/mnhttn)
keyboard project.

Files:

- `mnhttn.stl` — binary STL of one solid keycap model
- `mnhttn.step` — STEP solid of the same model (`Keycaps(1).step`)

Attribution / license: upstream `fooker/mnhttn` keycaps are released under
**CC0-1.0**.

Notes:

- The folder currently contains one keycap model. The upstream repository also
  has a multi-key `keycaps/Keycaps - Bundle.stl` asset if you need the whole
  mnhTTn set.
- The source model is a solid with its flat base on the `+Z` side (top surface
  toward `-Z`). The flat base is intended to receive the ULP socket cut.
- `../../profiles/ULP_mnhttn.scad` is the usable keycap profile: it rotates the
  source so the flat base is at `z = 0`, then subtracts the same ULP socket used
  by the parametric profiles. It exposes the same `ulp_*` and `ulp_spring_*` fit
  knobs (including the spring-fin back growth, overlap and root embed).
- `spacing = "MX"` (default) keeps the original 18.05 mm square footprint;
  `spacing = "Choc"` scales the exterior X/Y only to the 17.4 × 16.4 mm Choc
  footprint while keeping the ULP socket fixed and the base at `z = 0`.
  Example export:
  `python3 ../../tools/export_ulp.py ../../profiles/ULP_mnhttn.scad --define 'spacing="Choc"'`
  → `exports/ULP_mnhttn_Choc.stl`.
- `mnhttn_height_trim` smoothly lowers the cap by scaling the exterior in Z
  about the z = 0 base plane by `(3.5 - trim) / 3.5`. The base and ULP socket
  stay fixed, sidewall transitions scale smoothly, and the dish depth scales
  with height. With the restored continuous connection plate, the stock
  mnhttn measures ~0.90 mm minimum vertical top wall at a 0.5 mm grid, below
  the 1.0 mm target; trimming lowers it further, so do not trim downward if
  the 1.0 mm wall floor is required. The original mnhttn height is accepted
  as-is. `top_wall_mode` (`Default` / `0.9mm` / `0.8mm` / `0.7mm` / `0.5mm` /
  `0.4mm` / `0.3mm` / `0.2mm` / `0.1mm` / `0.05mm`) automatically solves the
  smooth Z scale for a requested vertical top wall (`0.5 mm` and below are
  extreme experiments; `Default` uses the manual `mnhttn_height_trim`). The Customizer exposes only `print_preset`
  (`MJF_PA12` / `SLA_Tough` / `FDM`), `spacing` (`MX` / `Choc`),
  `top_wall_mode`, `mnhttn_height_trim`, `ulp_spring_back_growth`, and
  `ulp_fin_clearance` (0.01 mm steps);
  socket/fin geometry internals are hidden and locked. See `../../PRINTING.md`
  for material/process recommendations and orientation guidance.
- Export with the standard two-stage tool, just like the CS/DES profiles:

  ```bash
  python3 ../../tools/export_ulp.py ../../profiles/ULP_mnhttn.scad
  ```

  (`ULP_mnhttn.scad` also supports `ulp_mode = "base"` and `"cutter"` for the
  exporter/preview.)
