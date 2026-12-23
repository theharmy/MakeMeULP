# ULP thin top-wall height test sweep

Fifteen ready-to-print cap STLs for testing how thin the top wall can reliably
go. All samples use the current fixed geometry (including the corrected
symmetric retention-fin definition and the SC-only outer edge/corner cutter
relief) and the normal ULP socket cut.

Generated with `tools/make_thin_wall_sweep.sh`. The standard sweep values target
vertical top walls `0.9 / 0.8 / 0.7 mm`; the very-low-wall experimental targets
`0.5 / 0.4 mm` use `top_wall_mode` on the SC/mnhttn base profiles.

| File | Profile | Height knob | Vertical top wall |
|---|---|---|---|
| `sc_alpha_wall090.stl` | SC Alpha (default keyID 1) | `ulpHeightLift = -0.95` | 0.900 mm |
| `sc_alpha_wall080.stl` | SC Alpha (default keyID 1) | `ulpHeightLift = -1.16` | 0.800 mm |
| `sc_alpha_wall070.stl` | SC Alpha (default keyID 1) | `ulpHeightLift = -1.36` | 0.700 mm |
| `sc_convex_wall090.stl` | SC Convex (default keyID 1) | `ulpHeightLift = -1.62` | 0.900 mm |
| `sc_convex_wall080.stl` | SC Convex (default keyID 1) | `ulpHeightLift = -1.76` | 0.800 mm |
| `sc_convex_wall070.stl` | SC Convex (default keyID 1) | `ulpHeightLift = -1.90` | 0.700 mm |
| `mnhttn_wall090.stl` | mnhttn | `mnhttn_height_trim = 0.00` | 0.900 mm |
| `mnhttn_wall080.stl` | mnhttn | `mnhttn_height_trim = 0.09` | 0.800 mm |
| `mnhttn_wall070.stl` | mnhttn | `mnhttn_height_trim = 0.20` | 0.700 mm |
| `sc_alpha_wall050.stl` | SC Alpha (default keyID 1) | `top_wall_mode = "0.5mm"` | 0.500 mm |
| `sc_alpha_wall040.stl` | SC Alpha (default keyID 1) | `top_wall_mode = "0.4mm"` | 0.400 mm |
| `sc_convex_wall050.stl` | SC Convex (default keyID 1) | `top_wall_mode = "0.5mm"` | 0.500 mm |
| `sc_convex_wall040.stl` | SC Convex (default keyID 1) | `top_wall_mode = "0.4mm"` | 0.400 mm |
| `mnhttn_wall050.stl` | mnhttn | `top_wall_mode = "0.5mm"` | 0.500 mm |
| `mnhttn_wall040.stl` | mnhttn | `top_wall_mode = "0.4mm"` | 0.400 mm |

Both metrics are reported in `summary.json`:

- **vertical wall**: measured by `tools/check_top_wall.py` at 0.25 mm XY grid
  with 0.05 mm Z steps (the conservative printed-column wall over the socket)
- **normal wall**: local ray thickness along outward top-surface normal
  (`--normal`), sampled at ~0.2 mm spacing on the exterior top surface

The `0.7-0.9 mm` walls are experimental process tests; `0.5 mm` and `0.4 mm` are
**very extreme experiments** (near the geometric limit of the current exterior
scaling, with a noticeably shallower dish):

- MJF PA12 / tough resin may survive `0.8-0.9 mm`; `0.7 mm` is experimental
- **`0.5 / 0.4 mm` is not a functional-use target** — expect pinholes, light
  bleed, flex, or immediate breakthrough; test only as a print-process curiosity
  with careful resin/MJF handling
- FDM is not recommended below `1.0 mm`, and not at all for `0.4-0.9 mm`
- Check for pinholes, light bleed, flex, and wear/breakthrough above the switch
  on real prints before using any value below the 1.0 mm default guideline
- Keep the ULP socket position and spring-bump/switch clearances unchanged; only
  height is reduced via the smooth height scaling (so dish depth also scales)

`top_wall_mode = "Default"` keeps manual `ulpHeightLift` / `mnhttn_height_trim`
control; the numerical presets override the manual height value.

## Licensing / provenance

These are generated test artifacts derived from the source assets:

- SC-derived STLs (`sc_*`) are adapted from Pseudoku's Subliminal Contradiction
  meshes and remain **CC BY-NC 4.0** (non-commercial; see
  `../../libraries/SC/LICENSE.md`).
- `mnhttn_*` STLs are derived from the CC0-1.0 fooker/mnhttn model.
- The ULP socket geometry/helper code is documented in `../../NOTICE.md`.

See `../../NOTICE.md` for the complete component/license table.
