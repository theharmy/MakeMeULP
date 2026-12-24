#!/usr/bin/env python3
"""Convert an arbitrary keycap mesh into a Cherry MX ULP keycap.

The input is solidized to an exterior-only flat-bottomed blank (or used as-is
with --assume-solid), centered, optionally scaled to a spacing footprint and/or
height/wall target, then run through the normal staged ULP exporter.

Examples:
    python3 tools/ulpify.py my_cap.stl
    python3 tools/ulpify.py my_cap.stl --spacing Choc --wall-target 0.5
    python3 tools/ulpify.py my_cap.stl --print-preset SLA_Tough --sprue 4x2
    python3 tools/ulpify.py source.stl --flip-z --assume-solid

Input requirements / caveats:
  - STL/OBJ/PLY (STEP via gmsh optional, installed separately) triangle mesh.
  - Watertight mesh; typical hollow keycap shells are solidized automatically.
  - Flat base should be at z=0 with the dish/top toward +Z; use --flip-z when
    the source model has its base on +Z, or --assume-solid for an already solid
    exterior-only blank.
  - The cap footprint must be large enough for the fixed 15 mm ULP socket.
  - Licensing/ownership of the input mesh and output is your responsibility.

Dependencies: same as tools/export_ulp.py plus rtree (for wall measurement):
    numpy trimesh manifold3d scipy networkx rtree
"""

from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import trimesh

TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOLS_DIR.parent
sys.path.insert(0, str(TOOLS_DIR))

from solidize_keycap import load_mesh, prepare_blank  # noqa: E402


def _fmt_num(value: float) -> str:
    return f"{value:.6f}".rstrip("0").rstrip(".")


def _slug(text: str) -> str:
    return re.sub(r"[^A-Za-z0-9._+-]+", "-", text.strip()).strip("-")


def _load_cutter() -> trimesh.Trimesh:
    path = REPO_ROOT / "libraries" / "ULP_Cutout.stl"
    mesh = trimesh.load(path, process=True)
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"failed to load ULP cutter: {path}")
    return mesh


def _top_heights(mesh: trimesh.Trimesh, xs: np.ndarray, ys: np.ndarray):
    xx, yy = np.meshgrid(xs, ys)
    origins = np.column_stack([
        xx.ravel(), yy.ravel(), np.full(xx.size, 50.0)
    ])
    directions = np.tile([0.0, 0.0, -1.0], (len(origins), 1))
    loc, ray_idx, _ = mesh.ray.intersects_location(
        origins, directions, multiple_hits=True
    )
    top = np.full(len(origins), np.nan)
    for ri, z in zip(ray_idx, loc[:, 2]):
        if np.isnan(top[ri]) or z > top[ri]:
            top[ri] = z
    return top.reshape(len(ys), len(xs))


def required_z_scale(
    base: trimesh.Trimesh,
    target_wall: float,
    grid_step: float = 0.25,
    edge_margin: float = 2.0,
    margin: float = 0.01,
) -> tuple[float, float, tuple[float, float]]:
    """Scale Z about z=0 so min wall over the cutter equals target_wall.

    Returns (scale_z, estimated_actual_wall, critical_xy).
    """
    cutter = _load_cutter()
    bounds = base.bounds
    lo = bounds[0][:2] + edge_margin + 0.01
    hi = bounds[1][:2] - edge_margin - 0.01
    if np.any(hi <= lo):
        raise SystemExit("cap footprint is too small for wall-target sampling")
    xs = np.arange(lo[0], hi[0] + 1e-9, grid_step)
    ys = np.arange(lo[1], hi[1] + 1e-9, grid_step)
    top = _top_heights(base, xs, ys)
    cut_top = _top_heights(cutter, xs, ys)
    mask = (~np.isnan(top)) & (~np.isnan(cut_top)) & (top > 0.1)
    if not mask.any():
        raise SystemExit("no overlapping cap/cutter samples found")
    ratios = np.where(mask, (target_wall + margin + cut_top) / top, -np.inf)
    idx = int(np.argmax(ratios))
    iy, ix = np.unravel_index(idx, ratios.shape)
    scale_z = float(ratios[iy, ix])
    if not np.isfinite(scale_z) or scale_z <= 0.05:
        raise SystemExit(f"could not solve a positive height scale (got {scale_z})")
    critical_xy = (float(xs[ix]), float(ys[iy]))
    actual = scale_z * float(top[iy, ix]) - float(cut_top[iy, ix])
    return scale_z, actual, critical_xy


def _resolve_output(args) -> Path:
    if args.output is not None:
        out = args.output
        out.parent.mkdir(parents=True, exist_ok=True)
        return out
    out_dir = args.output_dir
    if out_dir is None:
        out_dir = REPO_ROOT / "exports"
    out_dir.mkdir(parents=True, exist_ok=True)
    parts = [args.input.stem + "_ULP"]
    if args.spacing != "keep":
        parts.append(args.spacing)
    if args.wall_target is not None:
        parts.append(f"wall{args.wall_target:g}mm")
    elif args.height_scale != 1.0:
        parts.append(f"h{args.height_scale:g}")
    if args.print_preset != "MJF_PA12":
        parts.append(args.print_preset)
    if args.fin_clearance != 0.0:
        parts.append(f"fin{args.fin_clearance:g}")
    if args.spring_growth != 0.2:
        parts.append(f"spring{args.spring_growth:g}")
    if args.edge_relief:
        parts.append("relief")
    if args.sprue:
        cols, rows = args.sprue
        parts.append(f"grid{cols}x{rows}")
    if args.orientation == "socket-up":
        parts.append("socket-up")
    elif args.orientation == "tilted":
        parts.append(f"tilt{args.tilt_angle:g}")
    name = "_".join(_slug(p) for p in parts if p)
    return out_dir / (name + ".stl")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input", type=Path, help="input keycap mesh (STL/OBJ/PLY)")
    ap.add_argument("--output", type=Path, default=None,
                    help="explicit output STL (default auto-name in exports/)")
    ap.add_argument("--output-dir", "--outdir", type=Path, default=None,
                    help="directory for auto-named output (default exports/)")
    ap.add_argument("--spacing", choices=["keep", "MX", "Choc"], default="keep",
                    help="scale X/Y to a standard footprint (default: keep input)")
    ap.add_argument("--wall-target", type=float, default=None,
                    help="solve Z height scale for this minimum vertical top wall (mm)")
    ap.add_argument("--height-scale", type=float, default=1.0,
                    help="manual Z scale when --wall-target is not given (default 1.0)")
    ap.add_argument("--print-preset", choices=["MJF_PA12", "SLA_Tough", "FDM"],
                    default="MJF_PA12")
    ap.add_argument("--fin-clearance", type=float, default=0.0)
    ap.add_argument("--spring-growth", type=float, default=0.2)
    ap.add_argument("--edge-relief", action="store_true",
                    help="subtract the SC-style outer edge/corner cutter relief")
    ap.add_argument("--sprue", metavar="COLSxROWS", default=None,
                    help="enable sprue grid, e.g. 4x2")
    ap.add_argument("--pitch-x", type=float, default=20.0)
    ap.add_argument("--pitch-y", type=float, default=20.0)
    ap.add_argument("--orientation", choices=["design", "socket-up", "tilted"],
                    default="design")
    ap.add_argument("--tilt-angle", type=float, default=35.0)
    ap.add_argument("--flip-z", action="store_true",
                    help="rotate 180 deg about X (source has flat base on +Z)")
    ap.add_argument("--assume-solid", action="store_true",
                    help="input is already a solid exterior-only blank")
    ap.add_argument("--keep-blank", type=Path, default=None,
                    help="also save the prepared solid blank STL here")
    ap.add_argument("--openscad", default=None,
                    help="pass a custom OpenSCAD executable to export_ulp.py")
    args = ap.parse_args()

    if not args.input.is_file():
        raise SystemExit(f"input not found: {args.input}")

    sprue = None
    if args.sprue:
        m = re.fullmatch(r"(\d+)[xX](\d+)", args.sprue.strip())
        if not m:
            raise SystemExit("--sprue must look like 4x2")
        cols, rows = int(m.group(1)), int(m.group(2))
        if cols < 1 or rows < 1 or cols * rows > 10:
            raise SystemExit(
                f"--sprue {cols}x{rows} exceeds JLCPCB-friendly maximum "
                "of 10 connected pieces (columns * rows <= 10)"
            )
        sprue = (cols, rows)
    args.sprue = sprue

    print(f"loading {args.input} ...")
    mesh = load_mesh(args.input)
    if args.input.suffix.lower() in (".step", ".stp"):
        # load_mesh uses trimesh; STEP is still handled by trimesh if a
        # suitable loader is available. Otherwise suggest converting to STL.
        pass
    blank = prepare_blank(
        mesh,
        flip_z=args.flip_z,
        assume_solid=args.assume_solid,
        label=args.input.name,
    )
    bounds = blank.bounds
    width_x = float(bounds[1][0] - bounds[0][0])
    width_y = float(bounds[1][1] - bounds[0][1])
    height = float(bounds[1][2] - bounds[0][2])
    print(
        f"prepared blank: {len(blank.faces)} faces, "
        f"footprint={width_x:.2f} x {width_y:.2f} mm, height={height:.2f} mm, "
        f"volume={blank.volume:.2f} mm^3"
    )

    if args.spacing == "MX":
        scale_x = 18.06 / width_x
        scale_y = 18.06 / width_y
    elif args.spacing == "Choc":
        scale_x = 17.4 / width_x
        scale_y = 16.4 / width_y
    else:
        scale_x = 1.0
        scale_y = 1.0

    if min(width_x * scale_x, width_y * scale_y) < 15.6:
        raise SystemExit(
            f"scaled footprint {width_x*scale_x:.2f} x {width_y*scale_y:.2f} mm "
            "is too small for the 15 mm ULP socket"
        )

    if args.wall_target is not None:
        scaled_xy = blank.copy()
        scaled_xy.apply_scale([scale_x, scale_y, 1.0])
        scale_z, est_wall, crit_xy = required_z_scale(
            scaled_xy, args.wall_target
        )
        print(
            f"wall target {args.wall_target:.3f} mm -> scale_z={scale_z:.5f} "
            f"(critical XY={crit_xy[0]:.2f},{crit_xy[1]:.2f})"
        )
    else:
        scale_z = args.height_scale
        est_wall = None

    def q(value: str) -> str:
        return '"' + str(value).replace('"', '\\"') + '"'

    with tempfile.TemporaryDirectory(prefix="ulpify-") as tmp:
        tmpdir = Path(tmp)
        blank_path = tmpdir / "blank.stl"
        blank.export(blank_path)
        if args.keep_blank is not None:
            args.keep_blank.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(blank_path, args.keep_blank)

        out = _resolve_output(args)
        profile = REPO_ROOT / "profiles" / "ULP_From_STL.scad"
        cmd = [
            sys.executable, str(TOOLS_DIR / "export_ulp.py"),
            str(profile), str(out),
            "--define", f"source_stl={q(blank_path.resolve())}",
            "--define", f"scale_x={_fmt_num(scale_x)}",
            "--define", f"scale_y={_fmt_num(scale_y)}",
            "--define", f"scale_z={_fmt_num(scale_z)}",
            "--define", f"print_preset={q(args.print_preset)}",
            "--define", f"ulp_fin_clearance={_fmt_num(args.fin_clearance)}",
            "--define", f"ulp_spring_back_growth={_fmt_num(args.spring_growth)}",
            "--define", f"edge_relief={'true' if args.edge_relief else 'false'}",
            "--orientation", args.orientation,
            "--tilt-angle", str(args.tilt_angle),
        ]
        if args.openscad:
            cmd.extend(["--openscad", args.openscad])
        if sprue is not None:
            cmd += [
                "--define", "sprue_enable=true",
                "--define", f"columns={sprue[0]}",
                "--define", f"rows={sprue[1]}",
                "--define", f"pitch_x={_fmt_num(args.pitch_x)}",
                "--define", f"pitch_y={_fmt_num(args.pitch_y)}",
            ]
        print("exporting:", " ".join(cmd[:8]), "...")
        result = subprocess.run(cmd, cwd=REPO_ROOT)
        if result.returncode != 0:
            return result.returncode
        print(f"output: {out}")
        if est_wall is not None:
            print(f"estimated vertical top wall at critical point: {est_wall:.3f} mm")
    return 0


if __name__ == "__main__":
    sys.exit(main())
