#!/usr/bin/env python3
"""Prepare an arbitrary keycap mesh as a solid ULP-cuttable blank.

Typical keycap STL releases are hollow shells with an inner cavity and an MX
stem.  For the subtractive ULP workflow we need a solid, flat-bottomed
exterior-only blank at z=0.  This module extracts the exterior surface, removes
cavity/stem faces, and closes the outer footprint with a flat bottom, or accepts
an already-solid blank when requested.

Also usable as a small CLI for inspection/conversion:

    python3 tools/solidize_keycap.py input.stl output_blank.stl
    python3 tools/solidize_keycap.py input.stl output_blank.stl --flip-z --assume-solid
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import trimesh
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

try:
    import manifold3d
except ImportError as exc:  # pragma: no cover
    raise SystemExit("solidize_keycap.py requires manifold3d") from exc


def load_mesh(path: Path) -> trimesh.Trimesh:
    suffix = path.suffix.lower()
    tmp = None
    try:
        if suffix in (".step", ".stp"):
            if shutil.which("gmsh") is None:
                raise SystemExit(
                    "STEP input needs gmsh on PATH (or convert the input to STL first)"
                )
            tmp = Path(tempfile.mkstemp(prefix="ulpify-step-", suffix=".stl")[1])
            subprocess.run(
                ["gmsh", "-2", str(path), "-o", str(tmp)],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            load_path = tmp
        else:
            load_path = path
        mesh = trimesh.load(load_path, process=True)
    finally:
        if tmp is not None and tmp.exists():
            tmp.unlink()
    if isinstance(mesh, trimesh.Scene):
        mesh = mesh.dump(concatenate=True)
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"could not load a triangle mesh: {path}")
    if len(mesh.faces) == 0:
        raise SystemExit(f"mesh has no faces: {path}")
    return mesh


def clean_mesh(mesh: trimesh.Trimesh, tolerance: float = 0.001) -> trimesh.Trimesh:
    """Remove degenerate/tiny triangles within tolerance (default 0.001 mm)."""
    src = manifold3d.Mesh(
        vert_properties=np.asarray(mesh.vertices, dtype=np.float32),
        tri_verts=np.asarray(mesh.faces, dtype=np.uint32),
    )
    man = manifold3d.Manifold(src)
    if man.status() != manifold3d.Error.NoError:
        raise SystemExit("mesh is not a valid manifold solid")
    out = man.simplify(tolerance).to_mesh()
    return trimesh.Trimesh(
        vertices=np.asarray(out.vert_properties)[:, :3],
        faces=np.asarray(out.tri_verts),
        process=True,
    )


def solidize_outer(
    mesh: trimesh.Trimesh,
    label: str = "cap",
    base_tol: float = 0.02,
) -> trimesh.Trimesh:
    """Fill the hollow shell / remove the MX stem, preserving the exterior."""
    mesh = clean_mesh(mesh)

    # The outer shell and inner cavity/stem are connected only through the
    # bottom rim ring at z=0. Flood-fill from a top exterior face while blocking
    # edges that lie entirely at the bottom rim; this selects the complete
    # exterior surface and excludes the inner cavity and MX stem.
    fa = mesh.face_adjacency
    fe = mesh.face_adjacency_edges
    edge_z = mesh.vertices[fe, 2]
    crossable = np.max(edge_z, axis=1) > base_tol
    n_faces = len(mesh.faces)
    graph = coo_matrix(
        (
            np.ones(int(crossable.sum()) * 2),
            (
                np.r_[fa[crossable, 0], fa[crossable, 1]],
                np.r_[fa[crossable, 1], fa[crossable, 0]],
            ),
        ),
        shape=(n_faces, n_faces),
    )
    _, labels = connected_components(graph, directed=False)
    seed = int(np.argmax(mesh.triangles_center[:, 2]))
    keep = labels == labels[seed]
    if not keep.any():
        raise SystemExit(f"{label}: no exterior faces selected")

    surf = mesh.submesh([np.where(keep)[0]], append=True)
    faces = surf.faces.astype(np.int64)
    verts = surf.vertices

    # Collect the open boundary (should lie on the flat bottom base rim).
    directed = np.vstack([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    undirected = np.sort(directed, axis=1)
    _, inv, counts = np.unique(undirected, axis=0, return_inverse=True, return_counts=True)
    boundary = directed[counts[inv] == 1]
    if len(boundary) == 0:
        raise SystemExit(
            f"{label}: exterior surface has no open bottom boundary "
            "(if this is already a solid exterior-only blank, use --assume-solid)"
        )
    bverts = verts[np.unique(boundary)]
    if np.max(np.abs(bverts[:, 2])) > base_tol:
        raise SystemExit(
            f"{label}: expected planar bottom rim at z=0, got "
            f"z={bverts[:,2].min():.3f}..{bverts[:,2].max():.3f}; "
            "orient/flip the mesh so its flat base is z=0 or use --assume-solid"
        )

    # Close the outer footprint with a planar bottom fan from its centroid.
    center_xy = bverts[:, :2].mean(axis=0)
    v0 = np.array([[center_xy[0], center_xy[1], 0.0]])
    verts2 = np.vstack([verts, v0])
    ci = len(verts)
    bottom = []
    for a, b in boundary:
        nz_ab = np.cross(verts[a] - v0[0], verts[b] - v0[0])[2]
        if nz_ab < 0:
            bottom.append([ci, a, b])
        else:
            bottom.append([ci, b, a])
    faces2 = np.vstack([faces, np.asarray(bottom, dtype=np.int64)])
    out = trimesh.Trimesh(vertices=verts2, faces=faces2, process=True)
    if not out.is_watertight or not out.is_winding_consistent:
        raise SystemExit(f"{label}: solidized mesh is not watertight/consistent")
    if len(out.split(only_watertight=False)) != 1:
        raise SystemExit(f"{label}: solidized mesh has multiple components")
    if out.volume <= 0:
        out.invert()
    return out


def _center_and_zero_base(mesh: trimesh.Trimesh) -> trimesh.Trimesh:
    out = mesh.copy()
    bounds = out.bounds
    center = (bounds[0] + bounds[1]) / 2.0
    out.apply_translation([
        -float(center[0]),
        -float(center[1]),
        -float(bounds[0][2]),
    ])
    if not out.is_watertight:
        raise SystemExit("prepared cap is not watertight")
    if out.volume < 0:
        out.invert()
    return out


def prepare_blank(
    mesh: trimesh.Trimesh,
    *,
    flip_z: bool = False,
    assume_solid: bool = False,
    label: str = "cap",
) -> trimesh.Trimesh:
    """Return a watertight solid blank centered in XY with base z=0."""
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"{label}: input is not a triangle mesh")

    work = mesh.copy()
    if not work.is_watertight:
        raise SystemExit(f"{label}: input mesh is not watertight")

    if flip_z:
        # 180-degree rotation about X: base on +Z becomes base on -Z; Y flips
        # consistently with the keycap coordinate convention.
        work.apply_transform(trimesh.transformations.rotation_matrix(np.pi, [1, 0, 0]))

    if assume_solid:
        out = clean_mesh(work)
        if not out.is_watertight:
            raise SystemExit(f"{label}: solid input mesh is not watertight")
        return _center_and_zero_base(out)

    # For ordinary hollow keycap shells, the flat outer base rim should sit at
    # z=0. Try the standard extraction; give a clear hint if it is not that
    # shape (e.g. already solid or upside down).
    try:
        out = solidize_outer(work, label=label)
    except SystemExit as exc:
        raise SystemExit(
            f"{exc}\n"
            "Hints: use --flip-z if the flat base is on +Z; use --assume-solid "
            "if the input is already a solid exterior-only cap."
        ) from exc
    return _center_and_zero_base(out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("input", type=Path)
    ap.add_argument("output", type=Path)
    ap.add_argument("--flip-z", action="store_true",
                    help="rotate 180 deg about X before preparing")
    ap.add_argument("--assume-solid", action="store_true",
                    help="input is already a solid exterior-only cap blank")
    args = ap.parse_args()
    if not args.input.is_file():
        raise SystemExit(f"input not found: {args.input}")
    mesh = load_mesh(args.input)
    blank = prepare_blank(mesh, flip_z=args.flip_z, assume_solid=args.assume_solid,
                          label=args.input.name)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    blank.export(args.output)
    print(
        f"wrote {args.output}: faces={len(blank.faces)}, "
        f"volume={blank.volume:.2f} mm^3, "
        f"bounds={np.round(blank.bounds, 3).tolist()}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
