# CM5 Handheld

A handheld game console built around the Raspberry Pi Compute Module 5.

This project was made as part of the bachelor's thesis *Development of Embedded Linux Game Console* at the Prague University of Economics and Business, Faculty of Informatics and Statistics.

The game that runs on the console, *TimeKeeper's Trouble*, has its own repository: [Sykora-sycek/time_keepers_trouble](https://github.com/Sykora-sycek/time_keepers_trouble).

## Contents

| Folder | Contents |
|---|---|
| [`KiCad_files/`](KiCad_files/) | KiCad project: schematics (`*.kicad_sch`), PCB (`CM5_handheld.kicad_pcb`), and project-local libraries |
| [`3D_models/`](3D_models/) | Enclosure, buttons and spacer: Fusion 360 sources (`.f3d`, `.f3z`), STEP exports and STL files for 3D printing |
| [`Config_overlays_scripts_services/`](Config_overlays_scripts_services/) | Raspberry Pi OS setup for the CM5: `config.txt`, custom device tree overlays, battery fuel gauge scripts and systemd services |
| [`Gerbers_and_bom/`](Gerbers_and_bom/) | Manufacturing outputs of the PCB: Gerber files, drill files and bill of materials |

## Opening the project

Open `KiCad_files/CM5_handheld.kicad_pro` in KiCad. All symbol and footprint libraries used by the design are included in `KiCad_files/Libraries/` and referenced through `${KIPRJMOD}`, so no extra setup is needed.

## Known issues of revision 1.0

> [!WARNING]
> Revision 1.0 of the PCB has known design errors. A board made from the files in this repository as they are will **not work without rework**. Read this section before ordering one.

- **Audio wiring (design error):** the BCLK, LRCLK and DIN lines of the MAX98357A amplifier are routed to GPIO12, GPIO7 and GPIO16, which do not carry the I2S interface. They have to be rerouted with bodge wires to GPIO18 (BCLK), GPIO19 (LRCLK) and GPIO21 (DIN), and the Down, X and Y buttons moved to GPIO12, GPIO16 and GPIO7. The button overlay and `config.txt` in this repository assume this reworked wiring.
- **Display connector (design error):** the pin order of the display connector on the board is the reverse of the display's. The display only works with its cable bent around the compute module.
- **Battery thermistor:** the schematic leaves the values of the thermistor and its resistor open (the datasheet recommends 10 kΩ NTC with 10 kΩ). On the prototype, no thermistor was fitted and `THM` was bridged to ground, which disables battery temperature monitoring while charging. Fit a thermistor against the cell for anything other than supervised charging.
- **Boost converter always on:** the EN pin of the boost converter is tied to its input, so the 5 V rail stays on whenever a battery is connected, even after the system shuts down. When the battery runs flat, its voltage recovers once the load drops, the converter switches back on and the CM5 falls into a loop of resets and boot attempts. Connect a charger or disconnect the battery if this happens.
- **BOM value of R13:** the BOM in `Gerbers_and_bom/` lists the fuel gauge's current-sense resistor R13 as 20 mΩ, which clips readings above about 2.56 A. Fit 10 mΩ, as the schematic and the fuel gauge scripts assume.

These issues, their fixes and further proposed improvements (charge timer, USB input current limit, power track widths, differential pair length matching and more) are described in Section 15.2 of the thesis.

## Manufacturing

> [!WARNING]
> These are the files of revision 1.0 and include the errors listed under [Known issues of revision 1.0](#known-issues-of-revision-10).

[`Gerbers_and_bom/`](Gerbers_and_bom/) contains the files for ordering the 4-layer PCB, exported from KiCad:

| File | Contents |
|---|---|
| `CM5_handheld-F_Cu.gbr`, `-PWR.gbr`, `-GND.gbr`, `-B_Cu.gbr` | Copper layers L1 to L4, top to bottom (inner layers: power plane and GND plane) |
| `CM5_handheld-F_Mask.gbr`, `-B_Mask.gbr` | Solder mask |
| `CM5_handheld-F_Silkscreen.gbr`, `-B_Silkscreen.gbr` | Silkscreen |
| `CM5_handheld-Edge_Cuts.gbr` | Board outline |
| `CM5_handheld-PTH.drl`, `-NPTH.drl` | Plated and non-plated drill files |
| `CM5_handheld-job.gbrjob` | Gerber job file describing the layer stack |
| `CM5_handheld.csv` | Bill of materials (semicolon-separated) |

To order the board, zip the Gerber and drill files and upload them to a PCB manufacturer.

## Software setup (Raspberry Pi OS)

The files in [`Config_overlays_scripts_services/`](Config_overlays_scripts_services/) configure Raspberry Pi OS on the CM5 for this board.

| File | Purpose | Install to |
|---|---|---|
| `config.txt` | Boot configuration: enables the display on DSI1, the custom audio and button overlays, disables UART/SPI (their pins are used for buttons) and Bluetooth, limits the CPU to 1.8 GHz | `/boot/firmware/config.txt` |
| `handheld-buttons-overlay.dts` / `.dtbo` | All 12 buttons as one `gpio-keys` gamepad input device ("Handheld Buttons"), active low with internal pull-ups | `/boot/firmware/overlays/handheld-buttons.dtbo` |
| `max98357a-cm5-overlay.dts` / `.dtbo` | MAX98357A I2S amplifier (BCLK GPIO18, LRCLK GPIO19, DIN GPIO21, SD_MODE GPIO20). Needed because the stock `max98357a` overlay conflicts with the CM5 I2S pin group | `/boot/firmware/overlays/max98357a-cm5.dtbo` |
| `max17260_init.sh` | One-time configuration of the MAX17260 fuel gauge (6000 mAh cell, 10 mΩ sense resistor) after a power-on reset; safe to run every boot | `/usr/local/bin/` |
| `max17260_read.sh` | Reads battery state (charge, voltage, current, capacity, time to empty/full); `-p` prints only the percentage | `/usr/local/bin/` |
| `max17260-init.service` | systemd unit that runs `max17260_init.sh` at boot | `/etc/systemd/system/` |
| `timekeeper.service` | systemd unit that starts the game ([*TimeKeeper's Trouble*](https://github.com/Sykora-sycek/time_keepers_trouble)) at boot | `/etc/systemd/system/` |

Both fuel gauge scripts use I2C bus 10 by default and need `i2c-tools`.

### Display overlay (not included)

The `waveshare_35DSI` overlay for the 3.5" DSI display is not in this repository. Get it from the Waveshare wiki: [3.5inch DSI LCD (E)](https://www.waveshare.com/wiki/3.5inch_DSI_LCD_(E)), and install it as described there. `config.txt` loads it with `dtoverlay=waveshare_35DSI,35E,dsi1`.

### Installation

```sh
# Overlays (rebuild the .dtbo from the .dts after changes)
dtc -@ -I dts -O dtb -o handheld-buttons.dtbo handheld-buttons-overlay.dts
dtc -@ -I dts -O dtb -o max98357a-cm5.dtbo max98357a-cm5-overlay.dts
sudo cp handheld-buttons.dtbo max98357a-cm5.dtbo /boot/firmware/overlays/
sudo cp config.txt /boot/firmware/config.txt

# Fuel gauge scripts and services
sudo apt install i2c-tools
sudo install -m 755 max17260_init.sh max17260_read.sh /usr/local/bin/
sudo cp max17260-init.service timekeeper.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable max17260-init.service timekeeper.service

sudo reboot
```

`timekeeper.service` expects the game binary at `/home/user/time_keepers_trouble/TimeKeeper` and runs it as user `user`; adjust `User`, `WorkingDirectory` and `ExecStart` for a different setup.

## License

The author's own work in this repository is licensed as follows. The full license texts are in [`LICENSES/`](LICENSES/).

| Part | License |
|---|---|
| [`KiCad_files/`](KiCad_files/), [`3D_models/`](3D_models/) and [`Gerbers_and_bom/`](Gerbers_and_bom/) (hardware design) | [CERN-OHL-P-2.0](LICENSES/CERN-OHL-P-2.0.txt) |
| [`Config_overlays_scripts_services/`](Config_overlays_scripts_services/) (software) | [MIT](LICENSES/MIT.txt) |
| This README and other documentation | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) |

These licenses cover only what the author made. The third-party files listed below are **not** covered by them and remain subject to their original owners' terms.

## Third-party components

| What | Where | Owner / source |
|---|---|---|
| Manufacturer symbols, footprints and 3D models (connectors, switches, ICs, Compute Module 5) | `KiCad_files/Libraries/`, listed one by one in [`KiCad_files/Libraries/README.md`](KiCad_files/Libraries/README.md) | Various manufacturers, via SnapEDA, SamacSys, Raspberry Pi Ltd and the KiCad library |
| Omron B3F-1070 tactile switch 3D model, embedded in the assembly | `3D_models/Complete_Handheld.f3z` | Omron |
| PCB assembly model (component 3D models from the KiCad library and from manufacturers, exported with the board), embedded in the Fusion archive | `3D_models/Complete_Handheld.f3z` | KiCad library (CC BY-SA 4.0 with an exception) and the manufacturers listed in `KiCad_files/Libraries/README.md` |
| Waveshare `waveshare_35DSI` display overlay | Not included: get it from the [Waveshare wiki](https://www.waveshare.com/wiki/3.5inch_DSI_LCD_(E)) | Waveshare |

The PCB also uses 3D models that are not in this repository: the standard KiCad library models (`${KICAD10_3DMODEL_DIR}`, installed with KiCad) and the CM5 board-to-board connector model `CM5IO.3dshapes/10164227-1001a1rlf.stp` (Amphenol), which has to be downloaded from the manufacturer for the 3D view to show it.
