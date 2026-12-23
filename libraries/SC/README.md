# Solidized Subliminal Contradiction base meshes

These STL assets are solid, flat-bottomed exterior-only blanks derived from
Pseudoku's original **Subliminal Contradiction** STL release:

- Source: <https://github.com/pseudoku/Subliminal-Contradiction>
- License: **CC BY-NC 4.0** (see `LICENSE.md` in this directory)
- Original author: Pseudoku / Asymplex

The original STLs are hollow keycap shells with an MX stem protruding below
`z = 0`. For the ULP subtractive profiles we need a solid flat-bottomed blank
at `z = 0` that can be cut with `ulp_cutout()`. `tools/build_sc_assets.py`
selects the complete outer surface (top dish, outer side walls, optional
homing dots), discards the inner cavity and MX stem, and closes the outer
footprint boundary with a flat bottom cap at `z = 0`. The outer sculpted
surface is preserved from the original mesh; no reshape/tuning is applied.

| Asset | Original source | Intended profile/key |
|---|---|---|
| `SC_Alpha_R3_Home.stl` | `STL/1u Row 3.stl` | alpha keyID 0 |
| `SC_Alpha_R3_Home_Dots.stl` | `STL/1u Row 3 Homing dots.stl` | alpha keyID 0 homing dots |
| `SC_Alpha_R2.stl` | `STL/1u Row 2.stl` | alpha keyID 1 |
| `SC_Alpha_R4.stl` | `STL/1u Row 4.stl` | alpha keyID 2 |
| `SC_Alpha_R3_Uniform.stl` | `STL/1u Uniform.stl` | flat / uniform alpha |
| `SC_Alpha_R2_Reach.stl` | `STL/1u Row 2 Left Reachy.stl` | alpha keyID 4 |
| `SC_Alpha_R3_Reach.stl` | `STL/1u Row 3 Left Reachy.stl` | alpha keyID 5 |
| `SC_Alpha_R4_Reach.stl` | `STL/1u Row 4 Left Reachy.stl` | alpha keyID 6 |
| `SC_Convex_1.00u_Slanted.stl` | `STL/Convex 1.00u Slanted Right.stl` | convex keyID 0 |
| `SC_Convex_1.00u.stl` | `STL/Convex 1.00u.stl` | convex keyID 1 |
| `SC_Convex_1.25u.stl` | `STL/Convex 1.25u.stl` | convex keyID 2 |
| `SC_Convex_1.50u.stl` | `STL/Convex 1.50u.stl` | convex keyID 3 |
| `SC_Convex_1.75u.stl` | `STL/Convex 1.75u.stl` | convex keyID 4 |
| `SC_Convex_2.00u.stl` | `STL/Convex 2.00u.stl` | convex keyID 5 |
| `SC_Convex_2.25u.stl` | parametric reconstruction fallback | convex keyID 6 |

`SC_Convex_2.25u.stl` has no source in the original release and is generated
from the previous parametric reconstruction as a fallback.

Rebuild the solidized assets with:

```bash
nix-shell -p python3Packages.trimesh python3Packages.scipy \
  python3Packages.networkx python3Packages.rtree python3Packages.manifold3d \
  --run 'python3 tools/build_sc_assets.py --out libraries/SC'
```

If `SC_Convex_2.25u.stl` is missing, pass
`--fallback-convex-225 /path/to/solid_2.25u_base.stl` or keep the existing
fallback file in place.
