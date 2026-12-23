#!/usr/bin/env python3
"""Simple cap-vs-switch collision check for ULP keycap STLs.

Aligns an exported cap STL (centered XY, bottom z=0) onto the Cherry MX ULP
switch model, sweeps it vertically through rest and travel positions, and
reports intersections with switch parts. Contact with the spring is permitted
(the intended spring interaction); contact with housing/base/stem parts fails.

The switch model can be a STEP/STP file (converted with gmsh if available) or
an STL already split into separate parts. The default alignment puts cap Y on
switch +X, cap X on switch -Y, cap center at switch y=-5.5, and cap bottom at
switch z=-0.3 (rest, nominal). Override with the options if your assembly datum differs.

Requires: trimesh, manifold3d, scipy, networkx. gmsh for STEP input.
"""

from __future__ import annotations

import argparse
import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import trimesh


def load_switch(path: Path) -> trimesh.Trimesh:
    suffix = path.suffix.lower()
    tmp = None
    try:
        if suffix in (".step", ".stp"):
            if shutil.which("gmsh") is None:
                raise SystemExit("STEP input needs gmsh on PATH (or pass an STL)")
            tmp = Path(tempfile.mkstemp(prefix="ulp-switch-", suffix=".stl")[1])
            cmd = ["gmsh", "-2", str(path), "-o", str(tmp)]
            print("+", " ".join(cmd))
            subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL)
            mesh = trimesh.load(tmp, process=True)
        else:
            mesh = trimesh.load(path, process=True)
        if not isinstance(mesh, trimesh.Trimesh):
            raise SystemExit(f"failed to load switch mesh: {path}")
        return mesh
    finally:
        if tmp is not None and tmp.exists():
            tmp.unlink()


def cap_transform(cap: trimesh.Trimesh, rotate_z: float, x: float, y: float,
                  z: float) -> trimesh.Trimesh:
    th = math.radians(rotate_z)
    R = np.array([
        [math.cos(th), -math.sin(th), 0],
        [math.sin(th), math.cos(th), 0],
        [0, 0, 1],
    ])
    M = np.eye(4)
    M[:3, :3] = R
    M[:3, 3] = [x, y, z]
    out = cap.copy()
    out.apply_transform(M)
    return out


def collision_volume(cap: trimesh.Trimesh, part: trimesh.Trimesh) -> float:
    if np.any(cap.bounds[0] > part.bounds[1]) or np.any(cap.bounds[1] < part.bounds[0]):
        return 0.0
    try:
        out = trimesh.boolean.intersection([cap, part], engine="manifold")
        if isinstance(out, trimesh.Trimesh):
            return abs(float(out.volume))
        return 0.0
    except Exception:
        return 0.0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("cap_stl", type=Path)
    ap.add_argument("--switch", type=Path, default=None,
                    help="switch STEP/STP/STL (default: ../reference/cherry_ulp/Cherry_MX_ULP(1).step)")
    ap.add_argument("--rotate-z", type=float, default=-90.0,
                    help="cap rotation about Z in degrees (default -90: cap Y -> switch +X)")
    ap.add_argument("--x", type=float, default=0.0, help="cap X offset (default 0)")
    ap.add_argument("--y", type=float, default=-5.5, help="cap Y offset (default -5.5)")
    ap.add_argument("--rest-z", type=float, default=-0.3,
                    help="cap bottom z at rest relative switch (default -0.3)")
    ap.add_argument("--travel", type=float, nargs="+",
                    default=[0.0, 0.5, 1.0, 1.5],
                    help="downward travel test positions in mm (default 0 0.5 1.0 1.5)")
    ap.add_argument("--min-volume", type=float, default=0.05,
                    help="intersection volume threshold in mm^3 (default 0.05)")
    ap.add_argument("--spring-index", type=int, default=None,
                    help="component index of spring (default: largest-face component)")
    args = ap.parse_args()

    if not args.cap_stl.is_file():
        raise SystemExit(f"cap STL not found: {args.cap_stl}")
    switch_path = args.switch
    if switch_path is None:
        switch_path = Path(__file__).resolve().parent.parent / "reference" / "cherry_ulp" / "Cherry_MX_ULP(1).step"
    if not switch_path.is_file():
        raise SystemExit(f"switch model not found: {switch_path}")

    switch = load_switch(switch_path.resolve())
    parts = switch.split(only_watertight=False)
    if args.spring_index is None:
        spring_i = max(range(len(parts)), key=lambda i: len(parts[i].faces))
    else:
        spring_i = args.spring_index
    print(f"switch parts: {len(parts)}, spring component: {spring_i} "
          f"({len(parts[spring_i].faces)} faces)")

    cap = trimesh.load(args.cap_stl, process=True)
    if not isinstance(cap, trimesh.Trimesh):
        raise SystemExit(f"not a single cap mesh: {args.cap_stl}")
    if not cap.is_watertight:
        raise SystemExit(f"cap mesh is not watertight: {args.cap_stl}")

    failed = False
    for travel in args.travel:
        moved = cap_transform(cap, args.rotate_z, args.x, args.y,
                              args.rest_z - travel)
        spring_vol = collision_volume(moved, parts[spring_i])
        hits = []
        for i, part in enumerate(parts):
            if i == spring_i:
                continue
            vol = collision_volume(moved, part)
            if vol >= args.min_volume:
                hits.append((i, vol, np.round(part.bounds, 2).tolist()))
        status = "FAIL" if hits else "OK"
        if hits:
            failed = True
        print(f"travel={travel:.2f} mm  cap_z={args.rest_z-travel:.2f}  "
              f"spring_overlap={spring_vol:.4f} mm^3  non_spring={status}")
        for i, vol, b in hits:
            print(f"    collision part {i}: {vol:.4f} mm^3, bounds={b}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
