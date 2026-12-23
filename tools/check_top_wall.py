#!/usr/bin/env python3
"""Measure the minimum vertical top-wall thickness of an exported keycap STL.

Samples vertical columns over the cap footprint and finds the topmost solid
segment thickness (surface down to the first air gap below it). This is the
thickness of the cap's top shell over the ULP socket / cavity.

Usage:
    python3 tools/check_top_wall.py cap.stl
    python3 tools/check_top_wall.py --min-wall 1.0 cap.stl
    python3 tools/check_top_wall.py --grid-step 0.25 --normal cap.stl

--normal adds a local thickness measurement along the outward surface normal
(area-weighted ray sampling); both vertical and normal walls must pass.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np
import trimesh


def measure_top_wall(path: Path, grid_step: float = 0.5, z_step: float = 0.05,
                     edge_margin: float = 2.0) -> dict:
    mesh = trimesh.load(path, process=True)
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"not a single mesh: {path}")

    mn, mx = mesh.bounds[0], mesh.bounds[1]
    # Exclude the outer rolled skirt/rim; measure the typing/top-shell area.
    lo_x = mn[0] + edge_margin + 0.01
    hi_x = mx[0] - edge_margin - 0.01
    lo_y = mn[1] + edge_margin + 0.01
    hi_y = mx[1] - edge_margin - 0.01
    xs = np.arange(lo_x, hi_x + 1e-9, grid_step)
    ys = np.arange(lo_y, hi_y + 1e-9, grid_step)
    zs = np.arange(mn[2], mx[2] + z_step, z_step)

    worst = None
    samples = []
    for x in xs:
        yy, zz = np.meshgrid(ys, zs, indexing="ij")
        pts = np.column_stack(
            [np.full(yy.size, x), yy.ravel(), zz.ravel()]
        )
        inside_grid = mesh.contains(pts).reshape(len(ys), len(zs))
        for iy, y in enumerate(ys):
            inside = inside_grid[iy]
            if not inside.any():
                continue
            idx = np.where(inside)[0]
            j = int(idx[-1])
            k = j
            while k - 1 >= 0 and inside[k - 1]:
                k -= 1
            thickness = float(zs[j] - zs[k] + z_step)
            top_z = float(zs[j])
            rec = (thickness, float(x), float(y), top_z)
            samples.append(rec)
            if worst is None or thickness < worst[0]:
                worst = rec

    if worst is None:
        raise SystemExit(f"no solid columns found in {path}")

    samples.sort(key=lambda r: r[0])
    return {
        "path": path,
        "min_wall": worst[0],
        "min_x": worst[1],
        "min_y": worst[2],
        "top_z": worst[3],
        "worst": samples[:10],
        "grid_step": grid_step,
        "z_step": z_step,
        "edge_margin": edge_margin,
    }


def measure_normal_wall(path: Path, edge_margin: float = 2.0,
                        normal_z_min: float = 0.2,
                        min_top_z: float = 1.82,
                        sample_step: float = 0.2) -> dict:
    """Measure local top-shell thickness along the outward surface normal.

    Samples top-facing triangles of the main exterior component and casts a ray
    inward along -normal to the opposite surface. This catches sloped walls that
    vertical-column sampling can overestimate.
    """
    mesh = trimesh.load(path, process=True)
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"not a single mesh: {path}")
    parts = mesh.split(only_watertight=False)
    if len(parts) > 1:
        # Prefer the main positive-volume exterior component; skip an enclosed
        # negative-orientation cavity shell if present.
        mesh = max(parts, key=lambda p: abs(p.volume))

    mn, mx = mesh.bounds[0], mesh.bounds[1]
    lo = mn[:2] + edge_margin + 0.01
    hi = mx[:2] - edge_margin - 0.01
    center = mesh.triangles_center
    normals = mesh.face_normals
    eligible = (
        (normals[:, 2] > normal_z_min)
        & (center[:, 2] > min_top_z)
        & (center[:, 0] >= lo[0])
        & (center[:, 0] <= hi[0])
        & (center[:, 1] >= lo[1])
        & (center[:, 1] <= hi[1])
    )
    idx = np.where(eligible)[0]
    if len(idx) == 0:
        raise SystemExit(f"no top-facing surface samples found in {path}")

    tris = mesh.triangles[idx]
    areas = mesh.area_faces[idx]
    if areas.sum() <= 0:
        raise SystemExit(f"no top-facing surface area found in {path}")
    # Deterministic area-weighted sampling dense enough to catch narrow bands.
    rng = np.random.default_rng(0)
    count = max(2000, int(np.ceil(areas.sum() / (sample_step ** 2))))
    chosen = rng.choice(len(idx), size=count, p=areas / areas.sum())
    r1 = np.sqrt(rng.random(count))
    r2 = rng.random(count)
    t = tris[chosen]
    pts = ((1.0 - r1)[:, None] * t[:, 0]
           + (r1 * (1.0 - r2))[:, None] * t[:, 1]
           + (r1 * r2)[:, None] * t[:, 2])
    norms_rep = normals[idx[chosen]]

    eps = 1e-4
    origins = pts - norms_rep * eps
    dirs = -norms_rep
    locations, ray_idx, _ = mesh.ray.intersects_location(
        origins, dirs, multiple_hits=False
    )
    if len(locations) == 0:
        raise SystemExit(f"no inward ray hits found in {path}")

    # Keep the nearest exit hit per ray; ignore self/edge hits.
    dists = np.linalg.norm(locations - origins[ray_idx], axis=1)
    keep = dists > 1e-3
    if not keep.any():
        raise SystemExit(f"no valid normal-wall hits in {path}")
    locations = locations[keep]
    ray_idx = ray_idx[keep]
    dists = dists[keep]

    # For each ray choose the nearest hit (some APIs return more than one).
    order = np.argsort(dists)
    seen = set()
    best = None
    for j in order:
        ri = int(ray_idx[j])
        if ri in seen:
            continue
        seen.add(ri)
        d = float(dists[j])
        p = pts[ri]
        rec = (d, float(p[0]), float(p[1]), float(p[2]))
        if best is None or d < best[0]:
            best = rec
        if len(seen) >= len(pts):
            break

    if best is None:
        raise SystemExit(f"no valid normal-wall hits in {path}")
    return {
        "path": path,
        "min_wall": best[0],
        "min_x": best[1],
        "min_y": best[2],
        "top_z": best[3],
        "grid_step": 0.0,
        "z_step": 0.0,
        "edge_margin": edge_margin,
        "samples": len(pts),
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("cap_stl", type=Path)
    ap.add_argument("--min-wall", type=float, default=1.0,
                    help="required minimum top-wall thickness in mm (default 1.0)")
    ap.add_argument("--grid-step", type=float, default=0.5,
                    help="XY sampling step in mm (default 0.5; use 0.25 for final)")
    ap.add_argument("--z-step", type=float, default=0.05,
                    help="Z sampling step in mm (default 0.05)")
    ap.add_argument("--edge-margin", type=float, default=2.0,
                    help="ignore outer border of cap in XY (default 2.0 mm)")
    ap.add_argument("--normal", action="store_true",
                    help="also measure local thickness along surface normals and require both to pass")
    ap.add_argument("--normal-sample-step", type=float, default=0.2,
                    help="target sample spacing for normal-wall rays (default 0.2 mm)")
    ap.add_argument("--normal-min-z", type=float, default=1.82,
                    help="ignore normal-wall samples below this Z (socket features; default 1.82)")
    args = ap.parse_args()

    if not args.cap_stl.is_file():
        raise SystemExit(f"file not found: {args.cap_stl}")

    r = measure_top_wall(args.cap_stl, args.grid_step, args.z_step, args.edge_margin)
    print(
        f"{r['path']}: minimum top wall = {r['min_wall']:.3f} mm "
        f"at XY=({r['min_x']:.2f}, {r['min_y']:.2f}), top_z={r['top_z']:.2f} "
        f"[grid {args.grid_step} mm, z {args.z_step} mm]"
    )
    print("lowest samples:")
    for t, x, y, z in r["worst"]:
        print(f"  {t:.3f} mm at ({x:.2f}, {y:.2f}) top_z={z:.2f}")
    ok = r["min_wall"] >= args.min_wall
    if args.normal:
        rn = measure_normal_wall(args.cap_stl, args.edge_margin,
                                 min_top_z=args.normal_min_z,
                                 sample_step=args.normal_sample_step)
        print(
            f"{rn['path']}: minimum normal wall = {rn['min_wall']:.3f} mm "
            f"at XY=({rn['min_x']:.2f}, {rn['min_y']:.2f}), top_z={rn['top_z']:.2f} "
            f"[samples {rn['samples']}]"
        )
        ok = ok and (rn["min_wall"] >= args.min_wall)
    print(
        f"required >= {args.min_wall:.3f} mm: "
        + ("PASS" if ok else "FAIL")
    )
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
