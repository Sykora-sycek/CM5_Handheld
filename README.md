# CM5 Handheld

A handheld device built around the Raspberry Pi Compute Module 5. Bachelor's thesis project.

## Contents

| Folder | Contents |
|---|---|
| [`KiCad_files/`](KiCad_files/) | KiCad project: schematics (`*.kicad_sch`), PCB (`CM5_handheld.kicad_pcb`), and project-local libraries |
| [`3D_models/`](3D_models/) | Enclosure, buttons and spacer: Fusion 360 sources (`.f3d`, `.f3z`) and STEP exports |

## Opening the project

Open `KiCad_files/CM5_handheld.kicad_pro` in KiCad. All symbol and footprint libraries used by the design are included in `KiCad_files/Libraries/` and referenced through `${KIPRJMOD}`, so no extra setup is needed.

## Third-party components

Some symbols, footprints and 3D models in `KiCad_files/Libraries/` were not made by the author. They are listed with their sources in [`KiCad_files/Libraries/README.md`](KiCad_files/Libraries/README.md) and remain subject to their original terms.

## License

All rights reserved (no license granted) for the author's own work, unless stated otherwise.
