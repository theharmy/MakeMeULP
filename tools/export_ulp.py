#!/usr/bin/env python3
"""Export a clean, watertight ULP keycap STL.

OpenSCAD's Manifold backend can preview the ULP result, but the direct result
is often split into many slivers. This script does the reliable staged export:

  1. OpenSCAD renders the cap                             (ulp_mode="base")
  2. OpenSCAD renders the socket without the spring growth (ulp_mode="raw")
  3. OpenSCAD renders the swept spring-fin growth separately (ulp_mode="growth")
  4. If sprue_enable is true, OpenSCAD renders the batch rods (ulp_mode="sprue")
  5. trimesh + manifold3d union/subtract the pieces (including sprue union)
  6. manifold3d simplify cleans sliver triangles (default 0.003 mm) and the
     script exports a watertight STL

Usage:
    python3 tools/export_ulp.py profiles/ULP_mnhttn.scad
    python3 tools/export_ulp.py profiles/ULP_Chicago_Steno.scad --define 'spacing="Choc_18x17"'
    python3 tools/export_ulp.py --orientation socket-up profiles/ULP_mnhttn.scad
    python3 tools/export_ulp.py --orientation tilted --tilt-angle 35 profiles/ULP_DES.scad
    python3 tools/export_ulp.py profiles/ULP_Subliminal_Contradiction.scad \\
        --define top_wall_mode="0.05mm" --define sprue_enable=true \\
        --define columns=4 --define rows=2
    python3 tools/export_ulp.py --openscad /path/to/openscad --clean-tolerance 0.003 ...

When the output path is omitted, a deterministic name is generated inside
exports/ (override with --output-dir) from the profile stem and meaningful
--define/orientation overrides.

Dependencies (besides OpenSCAD):
    python3 -m pip install numpy trimesh manifold3d scipy networkx

On Nix:
    nix-shell -p openscad python3Packages.trimesh python3Packages.manifold3d \
        python3Packages.scipy python3Packages.networkx --run \
        'python3 tools/export_ulp.py profiles/ULP_Chicago_Steno.scad --define spacing="Choc_18x17"'
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import trimesh

try:
    import manifold3d
except ImportError:  # pragma: no cover - handled when cleanup is disabled
    manifold3d = None

CLEAN_TOLERANCE = 0.003  # mm; removes boolean sliver/degenerate triangles


def render(
    openscad: str,
    profile: Path,
    mode: str,
    output: Path,
    defines: list[str],
    check: bool = True,
) -> None:
    cmd = [openscad]
    for definition in defines:
        cmd.extend(["-D", definition])
    cmd.extend(
        [
            "-D",
            f'ulp_mode="{mode}"',
            "-o",
            str(output),
            "--export-format",
            "binstl",
            str(profile),
        ]
    )
    print("+", " ".join(cmd))
    result = subprocess.run(cmd, check=check)
    if check and result.returncode != 0:
        raise subprocess.CalledProcessError(result.returncode, cmd)


def load_volume(path: Path, label: str) -> trimesh.Trimesh:
    mesh = trimesh.load(path, process=True)
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"{label}: did not load as a single mesh: {path}")
    if not mesh.is_watertight:
        raise SystemExit(f"{label}: mesh is not watertight: {path}")
    print(f"{label}: {len(mesh.faces)} faces, {mesh.volume:.3f} mm^3")
    return mesh


def clean_mesh(mesh: trimesh.Trimesh, tolerance: float, label: str) -> trimesh.Trimesh:
    """Collapse tiny boolean sliver triangles while moving surfaces < tolerance."""
    if tolerance <= 0:
        return mesh
    if manifold3d is None:
        raise SystemExit("mesh cleanup requested but manifold3d is not installed")
    src = manifold3d.Mesh(
        vert_properties=np.asarray(mesh.vertices, dtype=np.float32),
        tri_verts=np.asarray(mesh.faces, dtype=np.uint32),
    )
    man = manifold3d.Manifold(src)
    if man.status() != manifold3d.Error.NoError:
        raise SystemExit(f"{label}: Manifold rejected mesh before cleanup")
    simplified = man.simplify(tolerance)
    out = simplified.to_mesh()
    # Merge coincident vertices here so the watertight check matches what
    # downstream STL readers see. Some tight fin-trim regions can simplify into
    # a non-manifold edge; in that case keep the valid pre-clean mesh.
    cleaned = trimesh.Trimesh(
        vertices=np.asarray(out.vert_properties)[:, :3],
        faces=np.asarray(out.tri_verts),
        process=True,
    )
    if not cleaned.is_watertight:
        print(f"{label}: simplification produced a non-watertight mesh; "
              "keeping unsimplified mesh")
        return mesh
    if len(cleaned.faces) != len(mesh.faces):
        print(f"{label}: cleaned {len(mesh.faces)} -> {len(cleaned.faces)} faces")
    return cleaned


def load_optional(path: Path, label: str) -> trimesh.Trimesh | None:
    """Load an optional geometry stage; treat an empty file as absent."""
    if not path.is_file() or path.stat().st_size <= 84:
        print(f"{label}: (empty - skipped)")
        return None
    mesh = trimesh.load(path, process=True)
    if isinstance(mesh, trimesh.Trimesh) and len(mesh.faces) == 0:
        print(f"{label}: (empty - skipped)")
        return None
    if not isinstance(mesh, trimesh.Trimesh):
        raise SystemExit(f"{label}: did not load as a single mesh: {path}")
    if not mesh.is_watertight:
        raise SystemExit(f"{label}: mesh is not watertight: {path}")
    print(f"{label}: {len(mesh.faces)} faces, {mesh.volume:.3f} mm^3")
    return mesh


def _strip_quotes(value: str) -> str:
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
        return value[1:-1]
    return value


def _slug(value: str) -> str:
    value = _strip_quotes(value).replace(" ", "")
    return re.sub(r"[^A-Za-z0-9._+-]+", "-", value).strip("-")


def _parse_defines(defines: list[str]) -> list[tuple[str, str]]:
    parsed = []
    for item in defines:
        if "=" in item:
            name, value = item.split("=", 1)
        else:
            name, value = item, "true"
        parsed.append((name.strip(), _strip_quotes(value)))
    return parsed


def validate_sprue_defines(defines: list[str]) -> None:
    """Reject sprue grids with more than 10 connected pieces (JLCPCB limit)."""
    mapping = {name: value for name, value in _parse_defines(defines)}
    if mapping.get("sprue_enable", "false").lower() != "true":
        return
    try:
        cols = int(float(mapping.get("columns", "4")))
        rows = int(float(mapping.get("rows", "2")))
    except ValueError as exc:
        raise SystemExit(f"invalid sprue grid columns/rows: {exc}") from exc
    if cols < 1 or rows < 1 or cols * rows > 10:
        raise SystemExit(
            f"sprue grid {cols}x{rows} exceeds JLCPCB-friendly maximum "
            "of 10 connected pieces (columns * rows <= 10)"
        )


def auto_output_name(
    profile: Path,
    defines: list[str],
    orientation: str,
    tilt_angle: float,
) -> str:
    """Build a deterministic filename from the profile and overrides."""
    parts = [profile.stem]
    mapping = {name: value for name, value in _parse_defines(defines)}
    handled = set()

    def add(value: str) -> None:
        slug = _slug(value)
        if slug:
            parts.append(slug)

    if "variant" in mapping:
        add(mapping["variant"]); handled.add("variant")
    if "spacing" in mapping:
        add(mapping["spacing"]); handled.add("spacing")
    if "keyID" in mapping:
        add("key" + mapping["keyID"]); handled.add("keyID")
    if mapping.get("homeDot", "false").lower() == "true":
        add("homeDot"); handled.add("homeDot")
    if "print_preset" in mapping:
        add(mapping["print_preset"]); handled.add("print_preset")
    if "top_wall_mode" in mapping and mapping["top_wall_mode"] != "Default":
        add("wall" + mapping["top_wall_mode"]); handled.add("top_wall_mode")
    for name, prefix in (
        ("ulpHeightLift", "lift"),
        ("mnhttn_height_trim", "trim"),
        ("ulp_fin_clearance", "fin"),
        ("ulp_spring_back_growth", "spring"),
        ("ulp_fit", "fit"),
        ("ulp_z_clearance", "zclear"),
        ("ulp_fin_length", "finlen"),
        ("ulp_fin_height", "finheight"),
        ("ulp_post_clearance", "post"),
    ):
        if name in mapping and mapping[name] not in ("0", "0.0", "0.00", "false"):
            add(prefix + mapping[name]); handled.add(name)

    sprue_enabled = mapping.get("sprue_enable", "").lower() == "true"
    if sprue_enabled:
        cols = mapping.get("columns", "4")
        rows = mapping.get("rows", "2")
        add(f"grid{cols}x{rows}")
        handled.update({"sprue_enable", "columns", "rows"})
        pitch_parts = []
        if "pitch_x" in mapping:
            pitch_parts.append("px" + mapping["pitch_x"])
            handled.add("pitch_x")
        if "pitch_y" in mapping:
            pitch_parts.append("py" + mapping["pitch_y"])
            handled.add("pitch_y")
        if pitch_parts:
            add("_".join(pitch_parts))
    elif "sprue_enable" in mapping:
        handled.add("sprue_enable")
        if mapping["sprue_enable"].lower() == "false":
            add("nosprue")

    for name, value in _parse_defines(defines):
        if name in handled or name == "ulp_mode":
            continue
        add(f"{name}{value}")

    if orientation == "socket-up":
        add("socket-up")
    elif orientation == "tilted":
        add(f"tilt{tilt_angle:g}")

    name = "_".join(part for part in parts if part)
    return name + ".stl"


def rotation_x(angle_deg: float) -> np.ndarray:
    """Homogeneous rotation matrix about the X axis."""
    a = np.radians(angle_deg)
    c, s = np.cos(a), np.sin(a)
    matrix = np.eye(4)
    matrix[1, 1] = c
    matrix[1, 2] = -s
    matrix[2, 1] = s
    matrix[2, 2] = c
    return matrix


def orient_mesh(
    mesh: trimesh.Trimesh,
    orientation: str,
    tilt_angle: float,
    label: str = "result",
) -> trimesh.Trimesh:
    """Rotate the finished mesh into a print orientation.

    The transform is applied after the boolean/cleanup stages, so geometry and
    socket dimensions are unchanged. Non-design orientations are re-zeroed so
    the minimum Z is 0 and the XY bounding-box center is at (0, 0).
    """
    if orientation == "design":
        return mesh
    angle = 180.0 if orientation == "socket-up" else tilt_angle
    out = mesh.copy()
    out.apply_transform(rotation_x(angle))
    bounds = out.bounds
    center = (bounds[0] + bounds[1]) / 2.0
    out.apply_translation([
        -float(center[0]),
        -float(center[1]),
        -float(bounds[0][2]),
    ])
    if not out.is_watertight:
        raise SystemExit(f"{label}: oriented mesh is not watertight")
    print(
        f"oriented {label}: {orientation}"
        + (f" ({tilt_angle:g} deg)" if orientation == "tilted" else "")
        + f"; bounds z={out.bounds[0][2]:.3f}..{out.bounds[1][2]:.3f}"
    )
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path, help="ULP_*.scad profile")
    parser.add_argument(
        "output",
        type=Path,
        nargs="?",
        default=None,
        help="output STL (optional; defaults to exports/<auto-name>.stl)",
    )
    parser.add_argument(
        "--output-dir",
        "--outdir",
        dest="output_dir",
        type=Path,
        default=None,
        help="directory for auto-generated output (default: exports/ in the repo root)",
    )
    parser.add_argument(
        "--openscad",
        default="openscad",
        help="OpenSCAD executable (default: openscad). Stable 2021 works for the "
        "base/cutter/insert stages; use a current build for preview.",
    )
    parser.add_argument(
        "--add",
        action="store_true",
        help="union the cap and the ULP insert instead of subtracting the cutter "
        "(use for hollow Subliminal Contradiction profiles)",
    )
    parser.add_argument(
        "--define",
        action="append",
        default=[],
        metavar="NAME=VALUE",
        help="extra OpenSCAD -D definition, e.g. ulpHeightLift=0.5",
    )
    parser.add_argument(
        "--base-stl",
        type=Path,
        help="use a pre-rendered base cap STL instead of rendering ulp_mode=base",
    )
    parser.add_argument(
        "--keep-temp",
        action="store_true",
        help="keep intermediate cap/cutter STLs",
    )
    parser.add_argument(
        "--clean-tolerance",
        type=float,
        default=CLEAN_TOLERANCE,
        help="collapse sliver triangles within this tolerance in mm "
        "(default: %(default)s; 0 disables)",
    )
    parser.add_argument(
        "--orientation",
        choices=["design", "socket-up", "tilted"],
        default="design",
        help="print orientation of the exported STL (default: design; "
        "socket-up flips 180 deg so the cavity opens upward; tilted rotates "
        "around X by --tilt-angle and re-zeros min Z)",
    )
    parser.add_argument(
        "--tilt-angle",
        type=float,
        default=35.0,
        help="rotation about X in degrees for --orientation tilted "
        "(default: %(default)s)",
    )
    args = parser.parse_args()

    profile = args.profile.resolve()
    if not profile.is_file():
        raise SystemExit(f"profile not found: {profile}")
    validate_sprue_defines(args.define)

    if args.output is None:
        out_dir = args.output_dir
        if out_dir is None:
            out_dir = Path(__file__).resolve().parent.parent / "exports"
        out_dir.mkdir(parents=True, exist_ok=True)
        output = out_dir / auto_output_name(
            profile, args.define, args.orientation, args.tilt_angle
        )
    else:
        output = args.output
        output.parent.mkdir(parents=True, exist_ok=True)
    args.output = output
    args.output.parent.mkdir(parents=True, exist_ok=True)
    tmpdir = Path(tempfile.mkdtemp(prefix="ulp-export-"))
    try:
        cap_path = tmpdir / "cap.stl"
        raw_path = tmpdir / "raw.stl"
        growth_path = tmpdir / "growth.stl"
        sprue_path = tmpdir / "sprue.stl"
        if args.base_stl:
            cap = load_volume(args.base_stl, "cap (pre-rendered)")
        else:
            render(args.openscad, profile, "base", cap_path, args.define)
            cap = load_volume(cap_path, "cap")
        cap = clean_mesh(cap, args.clean_tolerance, "cap")

        render(args.openscad, profile, "raw", raw_path, args.define)
        raw = load_volume(raw_path, "raw socket")

        render(args.openscad, profile, "growth", growth_path, args.define,
               check=False)
        growth = load_optional(growth_path, "growth")

        render(args.openscad, profile, "sprue", sprue_path, args.define,
               check=False)
        sprue = load_optional(sprue_path, "sprue")

        if growth is not None:
            if args.add:
                sock = trimesh.boolean.union([raw, growth], engine="manifold")
            else:
                sock = trimesh.boolean.difference([raw, growth], engine="manifold")
            if not sock.is_watertight:
                raise SystemExit("combined socket is not watertight")
        else:
            sock = raw

        if args.add:
            result = trimesh.boolean.union([cap, sock], engine="manifold")
        else:
            result = trimesh.boolean.difference([cap, sock], engine="manifold")
        if not result.is_watertight:
            raise SystemExit("result is not watertight")
        if sprue is not None:
            result = trimesh.boolean.union([result, sprue], engine="manifold")
            if not result.is_watertight:
                raise SystemExit("result with sprues is not watertight")

        result = clean_mesh(result, args.clean_tolerance, "result")
        result = orient_mesh(result, args.orientation, args.tilt_angle)
        result.export(args.output)
        print(
            f"wrote {args.output}: {len(result.faces)} faces, "
            f"{result.volume:.3f} mm^3, watertight"
        )
        if args.keep_temp:
            print(f"kept temporary files in {tmpdir}")
            tmpdir = None  # don't delete
    finally:
        if tmpdir is not None:
            import shutil

            shutil.rmtree(tmpdir, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
