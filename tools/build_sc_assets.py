#!/usr/bin/env python3
"""Build solid exterior-only SC base meshes from Pseudoku's original STLs.

The original Subliminal Contradiction release (Pseudoku) is STL-only and
released under CC BY-NC 4.0:
    https://github.com/pseudoku/Subliminal-Contradiction

The original STLs are hollow keycap shells with an MX stem extending below
z=0 and an internal cavity.  For the ULP subtractive profiles we need a solid
flat-bottomed exterior blank at z=0 that can be cut with `ulp_cutout()`.

This script extracts the upward-visible exterior surface of each original STL
(keeping the sculpted top and outer side walls unchanged), discards the inner
cavity and MX stem, and closes the outer footprint boundary with a flat bottom
at z=0.  The resulting cap is watertight and can be used exactly like the
mnhttn raw STL in a subtractive ULP wrapper.

Usage:
    python3 tools/build_sc_assets.py --out libraries/SC \
        --fallback-convex-225 /path/to/SC_Convex_2.25u.stl

    # or use local copies of the original STLs:
    python3 tools/build_sc_assets.py --source-dir /path/to/original/STL \
        --out libraries/SC

Requires: trimesh, numpy, scipy, networkx, rtree, manifold3d.
The network download is only needed when --source-dir is not given.
"""

from __future__ import annotations

import argparse
import io
import shutil
import urllib.parse
import urllib.request
from pathlib import Path

import numpy as np
import trimesh
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from solidize_keycap import clean_mesh as clean_original, solidize_outer

try:
    import manifold3d
except ImportError as exc:  # pragma: no cover
    raise SystemExit("build_sc_assets.py requires manifold3d") from exc

RAW_BASE = "https://raw.githubusercontent.com/pseudoku/Subliminal-Contradiction/main/STL/"

# (output filename, original Pseudoku STL filename, description)
MODELS = [
    ("SC_Alpha_R3_Home.stl", "1u Row 3.stl", "alpha R3 home (keyID 0)"),
    ("SC_Alpha_R3_Home_Dots.stl", "1u Row 3 Homing dots.stl", "alpha R3 home with homing dots"),
    ("SC_Alpha_R2.stl", "1u Row 2.stl", "alpha R2 top (keyID 1)"),
    ("SC_Alpha_R4.stl", "1u Row 4.stl", "alpha R4 bottom (keyID 2)"),
    ("SC_Alpha_R3_Uniform.stl", "1u Uniform.stl", "alpha R3 uniform/flat (keyID 3)"),
    ("SC_Alpha_R2_Reach.stl", "1u Row 2 Left Reachy.stl", "alpha R2 left reach (keyID 4)"),
    ("SC_Alpha_R3_Reach.stl", "1u Row 3 Left Reachy.stl", "alpha R3 left reach (keyID 5)"),
    ("SC_Alpha_R4_Reach.stl", "1u Row 4 Left Reachy.stl", "alpha R4 left reach (keyID 6)"),
    ("SC_Convex_1.00u_Slanted.stl", "Convex 1.00u Slanted Right.stl", "convex 1.00u slanted (keyID 0)"),
    ("SC_Convex_1.00u.stl", "Convex 1.00u.stl", "convex 1.00u flat (keyID 1)"),
    ("SC_Convex_1.25u.stl", "Convex 1.25u.stl", "convex 1.25u (keyID 2)"),
    ("SC_Convex_1.50u.stl", "Convex 1.50u.stl", "convex 1.50u (keyID 3)"),
    ("SC_Convex_1.75u.stl", "Convex 1.75u.stl", "convex 1.75u (keyID 4)"),
    ("SC_Convex_2.00u.stl", "Convex 2.00u.stl", "convex 2.00u (keyID 5)"),
]
FALLBACK_225 = "SC_Convex_2.25u.stl"


def load_original(name: str, source_dir: Path | None) -> trimesh.Trimesh:
    if source_dir is not None:
        path = source_dir / name
        if not path.is_file():
            raise SystemExit(f"missing source STL: {path}")
        mesh = trimesh.load(path, process=True)
    else:
        url = RAW_BASE + urllib.parse.quote(name)
        data = urllib.request.urlopen(url, timeout=60).read()
        mesh = trimesh.load(io.BytesIO(data), file_type="stl", process=True)
    if not isinstance(mesh, trimesh.Trimesh) or not mesh.is_watertight:
        raise SystemExit(f"{name}: original STL is not a watertight mesh")
    return mesh


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=None,
                        help="local directory containing the original Pseudoku STLs")
    parser.add_argument("--out", type=Path, default=Path("libraries/SC"),
                        help="output directory for solidized SC base STLs")
    parser.add_argument("--fallback-convex-225", type=Path, default=None,
                        help="optional solid base STL for Convex 2.25u (not in original release)")
    args = parser.parse_args()

    out_dir = args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    for out_name, raw_name, desc in MODELS:
        mesh = load_original(raw_name, args.source_dir)
        solid = solidize_outer(mesh, raw_name)
        dest = out_dir / out_name
        solid.export(dest)
        print(
            f"{out_name:30s} <- {raw_name:30s} "
            f"faces={len(solid.faces):6d} vol={solid.volume:8.2f} "
            f"zmax={solid.bounds[1,2]:.3f}  [{desc}]"
        )

    # 2.25u convex was never released by Pseudoku; copy the fallback base if
    # supplied (or keep an existing generated one).
    fb_dest = out_dir / FALLBACK_225
    if args.fallback_convex_225 is not None:
        src = args.fallback_convex_225.resolve()
        mesh = trimesh.load(src, process=True)
        if not isinstance(mesh, trimesh.Trimesh) or not mesh.is_watertight:
            raise SystemExit("fallback convex 2.25u base is not watertight")
        if src != fb_dest.resolve():
            shutil.copy2(src, fb_dest)
        print(f"{FALLBACK_225:30s} <- fallback ({args.fallback_convex_225})")
    elif fb_dest.is_file():
        print(f"{FALLBACK_225:30s} <- existing fallback kept")
    else:
        print(
            f"WARNING: {FALLBACK_225} is missing; pass --fallback-convex-225 "
            "or generate it from the parametric convex profile"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
