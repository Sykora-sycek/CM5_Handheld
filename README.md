# CM5 Handheld

A handheld device built around the Raspberry Pi Compute Module 5. Bachelor's thesis project.

## Contents

| Folder | Contents |
|---|---|
| [`KiCad_files/`](KiCad_files/) | KiCad project: schematics (`*.kicad_sch`), PCB (`CM5_handheld.kicad_pcb`), and project-local libraries |
| [`3D_models/`](3D_models/) | Enclosure, buttons and spacer: Fusion 360 sources (`.f3d`, `.f3z`) and STEP exports |
| [`Config_overlays_scripts_services/`](Config_overlays_scripts_services/) | Raspberry Pi OS setup for the CM5: `config.txt`, custom device tree overlays, battery fuel gauge scripts and systemd services |

## Opening the project

Open `KiCad_files/CM5_handheld.kicad_pro` in KiCad. All symbol and footprint libraries used by the design are included in `KiCad_files/Libraries/` and referenced through `${KIPRJMOD}`, so no extra setup is needed.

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
| `timekeeper.service` | systemd unit that starts the game (*TimeKeeper's Trouble*) at boot | `/etc/systemd/system/` |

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

## Third-party components

Some symbols, footprints and 3D models in `KiCad_files/Libraries/` were not made by the author. They are listed with their sources in [`KiCad_files/Libraries/README.md`](KiCad_files/Libraries/README.md) and remain subject to their original terms.

## License

All rights reserved (no license granted) for the author's own work, unless stated otherwise.
