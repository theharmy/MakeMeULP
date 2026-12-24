# Printing ULP keycaps

These are conservative **starting points**, not guarantees across printers,
materials, or finishing workflows. Always verify socket fit with
`tests/ULP_Fin_Test.scad` and a real switch before printing a batch.

The default top-wall target remains **1.0 mm**. The `0.7 / 0.8 / 0.9 mm` sweep
is experimental process testing; `0.5 / 0.4 mm` (`top_wall_mode`) is an extreme
experiment near the geometry limit, `0.3 / 0.2 mm` are ultra-thin, and
`0.1 / 0.05 mm` are essentially socket-shine-through limit tests rather than
functional-use targets.

## Material / process presets

All four base profiles expose the same compact Customizer control:

```openscad
print_preset = "MJF_PA12"; // [MJF_PA12, SLA_Tough, FDM]
```

The preset adds a starting offset to the four retention-fin switch-facing
faces. It is **additive** with the manual `ulp_fin_clearance` knob:

| Preset | Process / material | Fin clearance offset | Top-wall guidance | Orientation notes |
|---|---|---|---|---|
| `MJF_PA12` | MJF / SLS PA12 nylon | `+0.00 mm` (default, no geometry change) | `1.0 mm` design target; `0.8–0.9 mm` experimental; `0.7 mm` and below highly experimental | Socket-up so the cavity opens upward for powder evacuation; no supports; standard sprue grids work well (`1.6 mm` rods) |
| `SLA_Tough` | Tough SLA / DLP / LCD resin | `+0.03 mm` starting clearance | `1.0 mm` default; `0.8 mm` may work depending on resin/printer; thinner is experimental | Supports required; socket-up vertical or tilted about X by ~30–45° to avoid suction-cup / resin trapping and help drainage. Keep supports off the visible dish where possible; cure thoroughly and check for light bleed |
| `FDM` | PLA / PETG / ABS FDM | `+0.12 mm` starting clearance | `1.2 mm` minimum recommended; `1.0 mm` absolute floor; thinner walls are not recommended | Print socket-up or tilted ~30–45° with supports, or canonical socket-down with supports that can be removed cleanly from the cavity. Avoid supports on the visible dish where possible. Use small layers (`0.08–0.12 mm`), tune fit with `tests/ULP_Fin_Test.scad`, and consider thicker flat sprue bars (`sprue_width` / `sprue_height` in `tests/ULP_Sprue_Keycaps.scad`) because thin FDM bars snap easily |

The preset only changes retention-fin clearance. It does **not** silently
change the top wall, height, or socket position. Select `top_wall_mode` (SC and
mnhttn) or the height controls separately if you deliberately want a thinner
wall.

- `tests/ULP_Fin_Test.scad` is the quickest way to compare fin clearance values.
- `ulp_fin_clearance` remains available in the base profiles; its value is
  added on top of the preset offset. For example, `FDM` plus
  `ulp_fin_clearance = 0.03` gives an effective `+0.15 mm` offset.
- Standard MJF/SLS keycap sprues use low flat bars (`2.0 × 0.6 mm`, bottom at
  `z = 0`), clear of the ULP cutter and low enough for even the thinnest SC
  caps. All four base profiles have built-in `sprue_enable` / `columns` /
  `rows` / `pitch_x` / `pitch_y` grid controls and `tools/export_ulp.py`
  exports the connected grid directly. Keep each connected sprue batch at
  **10 pieces maximum** (JLCPCB-friendly limit). The spring-fin test coupon
  still uses round rods and supports `orientation_repeat` for flipped-block
  print-orientation comparisons. For resin/FDM, test a small batch first and
  make sure supports/cleanup do not damage the socket or fins.

## Print orientation export

The canonical design orientation is:

- cap centered at X/Y = 0
- flat base at `z = 0`
- ULP socket/cavity opening downward (`-Z`)

`tools/export_ulp.py` can rotate the finished watertight STL into a print
orientation **after** the boolean/cleanup stage (geometry, socket dimensions,
and wall thickness are unchanged):

```bash
# Canonical design orientation (default; bottom at z=0, socket down)
python3 tools/export_ulp.py profiles/ULP_mnhttn.scad
# -> exports/ULP_mnhttn.stl

# Socket opens upward; re-zeroed min Z and centered XY
python3 tools/export_ulp.py --orientation socket-up profiles/ULP_mnhttn.scad
# -> exports/ULP_mnhttn_socket-up.stl

# Tilt around X by a chosen angle, then re-zero min Z / center XY
python3 tools/export_ulp.py --orientation tilted --tilt-angle 35 \
  profiles/ULP_mnhttn.scad
# -> exports/ULP_mnhttn_tilt35.stl
```

Orientation modes:

- `design` — unchanged canonical geometry, used for wall/collision checks and
  `tests/ULP_Sprue_Keycaps.scad` (which expects cap bottoms near `z = 0`).
- `socket-up` — 180° rotation about X so the cavity opens upward; good for
  MJF powder evacuation and vertical resin draining.
- `tilted` — rotation about X by `--tilt-angle` degrees (default `35`),
  re-zeroed to minimum Z; useful for resin/FDM support setups.

The exporter re-centers the XY bounding box and places minimum Z at 0 for
non-design orientations. Do not feed already-rotated STLs into
`tests/ULP_Sprue_Keycaps.scad`; keep the canonical design orientation for sprue
assembly and rotate only for slicing if needed.
