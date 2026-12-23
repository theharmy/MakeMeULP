#!/usr/bin/env python3
"""Export a profile at several height values and check minimum top-wall thickness.

Example:
    python3 tools/sweep_height.py \
        profiles/ULP_mnhttn.scad out/height_sweep \
        --knob mnhttn_height_trim --values 0.0 0.15 0.30

    python3 tools/sweep_height.py \
        profiles/ULP_Subliminal_Contradiction.scad out/sc_sweep \
        --knob ulpHeightLift --values -0.95 -1.16 -1.36 \
        --grid-step 0.25 --normal

Requires the same Python/OpenSCAD environment as tools/export_ulp.py (plus
rtree for wall sampling).
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

# Allow importing check_top_wall from the same tools dir.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_top_wall import measure_top_wall, measure_normal_wall  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("profile", type=Path)
    ap.add_argument("outdir", type=Path)
    ap.add_argument("--knob", required=True,
                    help="profile variable to override (ulpHeightLift or mnhttn_height_trim)")
    ap.add_argument("--values", type=float, nargs="+", required=True)
    ap.add_argument("--add", action="store_true",
                    help="additive profile (SC); pass through to export_ulp.py")
    ap.add_argument("--min-wall", type=float, default=1.0)
    ap.add_argument("--grid-step", type=float, default=0.5)
    ap.add_argument("--normal", action="store_true",
                    help="also measure local normal wall and require both to pass")
    ap.add_argument("--normal-sample-step", type=float, default=0.2)
    ap.add_argument("--normal-min-z", type=float, default=1.82)
    ap.add_argument("--openscad", default=None)
    ap.add_argument("--base-stl", type=Path, default=None,
                    help="optional pre-rendered base passed through to export_ulp.py")
    args = ap.parse_args()

    profile = args.profile.resolve()
    if not profile.is_file():
        raise SystemExit(f"profile not found: {profile}")
    args.outdir.mkdir(parents=True, exist_ok=True)

    exporter = Path(__file__).resolve().parent / "export_ulp.py"
    results = []
    for val in args.values:
        tag = f"{val:+0.2f}".replace("+", "").replace("-", "m")
        out = args.outdir / f"{profile.stem}_{args.knob}_{tag}.stl"
        cmd = [sys.executable, str(exporter)]
        if args.add:
            cmd.append("--add")
        if args.openscad:
            cmd.extend(["--openscad", args.openscad])
        if args.base_stl:
            cmd.extend(["--base-stl", str(args.base_stl)])
        cmd.extend(["--define", f"{args.knob}={val}", str(profile), str(out)])
        print("\n=== export", args.knob, val)
        r = subprocess.run(cmd)
        if r.returncode != 0:
            print(f"export failed for {val}")
            results.append((val, out, None, False))
            continue
        wall = measure_top_wall(out, args.grid_step, 0.05)
        normal_wall = (measure_normal_wall(out, sample_step=args.normal_sample_step,
                                           min_top_z=args.normal_min_z)
                       if args.normal else None)
        ok = wall["min_wall"] >= args.min_wall
        if normal_wall is not None:
            ok = ok and normal_wall["min_wall"] >= args.min_wall
        results.append((val, out, wall["min_wall"],
                        None if normal_wall is None else normal_wall["min_wall"], ok))
        normal_s = ""
        if normal_wall is not None:
            normal_s = (f"; normal {normal_wall['min_wall']:.3f} mm at "
                        f"({normal_wall['min_x']:.2f},{normal_wall['min_y']:.2f})")
        print(f"top wall: {wall['min_wall']:.3f} mm at "
              f"({wall['min_x']:.2f},{wall['min_y']:.2f}){normal_s} -> "
              + ("PASS" if ok else "FAIL"))

    print("\n=== summary")
    print(f"style='{args.knob}', required top wall >= {args.min_wall:.2f} mm")
    for val, out, wall, normal_wall, ok in results:
        wall_s = "export-failed" if wall is None else f"{wall:.3f} mm"
        normal_s = "" if normal_wall is None else f" / normal {normal_wall:.3f} mm"
        print(f"  {val:+.2f}: {wall_s}{normal_s}  {'PASS' if ok else 'FAIL'}  {out.name}")

    return 0 if any(r[4] for r in results) else 1


if __name__ == "__main__":
    sys.exit(main())
