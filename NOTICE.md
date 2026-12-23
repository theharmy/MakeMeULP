# Provenance, credits and licensing

This repository is **MakeMeULP**, an independent **Cherry MX ULP** keycap
project derived from earlier community work (formerly published as
PseudonymiCaps). It is not affiliated with or endorsed by Cherry,
Pseudoku/Asymplex, Keeb Supply, fooker, or any other upstream author.

The repository contains material under more than one license. The root
`LICENSE` (GPL-3.0) applies to inherited/derived code unless a component has its
own license notice as listed below. In particular, the SC exterior meshes in
`libraries/SC/` are **CC BY-NC 4.0**, not GPL-3.0.

## Upstream lineage and attribution

- **Pseudoku / Asymplex**
  - Original DES/Chicago Steno parametric profile code and photos:
    <https://github.com/pseudoku/PseudoMakeMeKeyCapProfiles>
  - Original Subliminal Contradiction STL meshes:
    <https://github.com/pseudoku/Subliminal-Contradiction>
- **zzeneg** — intermediate fork adding Kailh PG1316 adaptations and profile
  organization: <https://github.com/zzeneg/PseudoMakeMeKeyCapProfiles>
- **jusdisgi** — fork where this project's git history started (upstream
  PseudonymiCaps repository): <https://github.com/jusdisgi/PseudonymiCaps>
- **fooker** — mnhTTn keycap source model (CC0-1.0):
  <https://github.com/fooker/mnhttn>
- **Mike Holscher** — prior PG1316 keycap cutout reference work:
  <https://github.com/mikeholscher/zmk-config-mikefive/tree/main/files/custom-keycaps>
  (referenced for credit; old Kailh/PG1316 profile code is not bundled in the
  active tree.)
- **Keeb Supply** — hosting the Cherry MX ULP data sheets, design guideline,
  interface drawing and reference cap model:
  <https://keeb.supply/products/cherry-mx-ulp>
- **CHERRY / Cherry Europe GmbH** — source of the MX ULP design guideline,
  interface drawing, datasheets and `ulp_cap.stp`; CHERRY and MX are trademarks
  of their respective owners.

## Component license table

| Path / component | Origin and author | License | Notes |
|---|---|---|---|
| Root repo history and inherited ULP profile code (`profiles/ULP_Chicago_Steno.scad`, `profiles/ULP_DES.scad`, wrappers) | Pseudoku → zzeneg → jusdisgi lineage; ULP modifications added here | **GPL-3.0** (root `LICENSE`) | Modified for Cherry MX ULP subtractive sockets, curated controls, print presets and sprue grids. |
| `profiles/ULP_Subliminal_Contradiction.scad`, `profiles/ULP_mnhttn.scad` and SC/mnhttn-specific code | Added here using licensed source assets | **GPL-3.0** for code; SC assets remain CC BY-NC 4.0 | See separate SC and mnhttn notices below. |
| `libraries/SC/*` | Pseudoku / Subliminal Contradiction release | **CC BY-NC 4.0** (`libraries/SC/LICENSE.md`) | Modified: exterior surfaces extracted/solidized, hollow cavity and MX stem removed, flat base closed at `z=0`. Non-commercial restriction applies. See `libraries/SC/README.md` for per-asset source mapping. |
| `reference/mnhttn/*` | fooker / mnhTTn | **CC0-1.0** | Source `mnhttn.stl`/`.step`; attribution is still given here as a courtesy. |
| `libraries/scad-utils/*` | Oskar Linde and contributors | **MIT** (`libraries/scad-utils/LICENSE`); some file headers say **BSD** | Preserve `LICENSE` and per-file copyright/BSD notices. `spline.scad` credits Sergei Kuzmin. |
| `libraries/threads.scad` | Dan Kirshner | **GPL-3.0-or-later** | Keep the existing header and attribution. |
| `libraries/skin.scad`, `libraries/sweep.scad` | Inherited from upstream Pseudoku/zzeneg/jusdisgi profile code | **GPL-3.0** | Retained because the active ULP profile code depends on them. |
| `libraries/ULP.scad`, `libraries/ULP_Spring_Data.scad`, `libraries/ULP_Sprue.scad`, `libraries/ULP_*.stl` | ULP socket/sprue tooling and generated socket geometry created for this project | **GPL-3.0** | Generated/verified with `tools/generate_ulp_assets.sh`; see README drawing verification notes. |
| `tools/*`, `tests/*`, `README.md`, `PRINTING.md`, `NOTICE.md` | Added/modified here | **GPL-3.0** | Test/src files that import SC assets also carry the SC non-commercial attention note. |
| `stl/ULP_ThinWall_Test/*` | Generated test samples | Mixed: SC-derived files **CC BY-NC 4.0**; mnhttn-derived files **CC0-1.0**; ULP geometry per above | Included as curated test artifacts; see folder README. |
| `reference/cherry_ulp/*` | Cherry Europe GmbH documents, hosted by Keeb Supply | **Not redistributed here** | Local-only reference folder; gitignored. Obtain/verify from Keeb Supply: <https://keeb.supply/products/cherry-mx-ulp>. |
| `legacy/*` | Old local experiments/reference files | Local-only/ignored | Not part of the published source tree. |

## References and data sheets

The Cherry MX ULP documents referenced during development are available via
[Keeb Supply's Cherry MX ULP product page](https://keeb.supply/products/cherry-mx-ulp),
including:

- [CHERRY MX ULP Design Guideline](https://files.keeb.supply/products/cherry-mx-ulp/CHERRY%20MX%20ULP%20Design%20Guideline.pdf)
- [Schnittstelle MX-ULP interface drawing](https://files.keeb.supply/products/cherry-mx-ulp/Schnittstelle%20MX-ULP.pdf)
- [CHERRY MX ULP Tactile datasheet](https://files.keeb.supply/products/cherry-mx-ulp/MX6C-T3NB.pdf)
- [`ulp_cap.stp` reference cap model](https://files.keeb.supply/products/cherry-mx-ulp/ulp_cap.stp)

The exact files used locally for verification are kept under the gitignored
`reference/cherry_ulp/` folder so the repository does not redistribute
third-party documents/CAD. Credit for hosting the documents goes to Keeb
Supply; the documents themselves remain Cherry's material.
