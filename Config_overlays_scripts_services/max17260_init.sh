#!/bin/bash
# One-time "EZ config" for the MAX17260 fuel gauge (10 mOhm sense resistor).
#
# The gauge keeps this config as long as the battery powers it, so this only
# does anything after a power-on reset (battery connected for the first time
# or fully drained). Safe to run on every boot.
#
# Usage:  sudo max17260_init.sh [--force] [bus]     (arguments in any order)
# Needs:  i2c-tools

set -u

BUS=10                      # default I2C bus (SDA0/SCL0 on this board)
FORCE=0
ADDR=0x36

for arg in "$@"; do
    case "$arg" in
        --force) FORCE=1 ;;
        ''|*[!0-9]*) echo "Unknown argument: $arg" >&2
                     echo "Usage: $0 [--force] [bus]" >&2; exit 1 ;;
        *) BUS=$arg ;;
    esac
done

# ---- Battery: Li-Pol 906090, 6000 mAh, 4.2 V charge, 3.0 V cutoff ----------
CAP_MAH=6000
CHARGE_V_ABOVE_4V275=0      # 4.2 V cell -> 0

# ---- Charger: MAX8903A, DONE at 10 % of fast-charge current ----------------
# Fast-charge current = 1200 mA*kOhm / R_ISET   (1.2k -> 1 A, 600R -> 2 A)
R_ISET_OHM=600              # 600R on the board -> 2 A charge, 200 mA termination
TERM_MA=$(( 1200000 / R_ISET_OHM / 10 ))

# ---- Empty voltage --------------------------------------------------------
VE_MV=3200                  # call it 0 % at 3.2 V (margin above 3.0 V protection)
VR_MV=3880                  # empty-recovery voltage (datasheet default)

# ---- Register values (LSBs for 10 mOhm: 0.5 mAh, 0.15625 mA) ---------------
DESIGNCAP=$(( CAP_MAH * 2 ))
ICHGTERM=$(( TERM_MA * 64 / 10 ))
VEMPTY=$(( ((VE_MV / 10) << 7) | ((VR_MV / 40) & 0x7F) ))
if (( CHARGE_V_ABOVE_4V275 )); then MODELCFG=0x8400; else MODELCFG=0x8000; fi

die() { echo "Error: $*" >&2; exit 1; }

# rd <reg>: reads a 16-bit register into $R, stops the script on I2C failure
rd() {
    local v
    v=$(i2cget -y "$BUS" "$ADDR" "$1" w) || die "I2C read of register $1 failed (bus $BUS, addr $ADDR)"
    R=$(( v ))
}

# wr <reg> <value>: writes a 16-bit register, stops the script on I2C failure
wr() {
    i2cset -y "$BUS" "$ADDR" "$1" "$(printf '0x%04X' $(( $2 & 0xFFFF )))" w \
        || die "I2C write of register $1 failed (bus $BUS, addr $ADDR)"
}

# wait_bit_clear <reg> <mask> <timeout in 10 ms steps> <description>
wait_bit_clear() {
    local i
    for (( i = 0; i < $3; i++ )); do
        rd "$1"
        (( (R & $2) == 0 )) && return 0
        sleep 0.01
    done
    die "timeout waiting for $4"
}

rd 0x00
if (( (R & 0x0002) == 0 && ! FORCE )); then
    echo "POR bit clear: gauge already configured, nothing to do."
    exit 0
fi

# 1. Wait for startup to finish (FStat.DNR)
wait_bit_clear 0x3D 0x0001 200 "FStat.DNR"

# 2. Exit hibernate, saving HibCFG
rd 0xBA; HIBCFG=$R
wr 0x60 0x0090
wr 0xBA 0x0000
wr 0x60 0x0000

# 3. Battery parameters
wr 0x18 "$DESIGNCAP"     # DesignCap
wr 0x1E "$ICHGTERM"      # IChgTerm
wr 0x3A "$VEMPTY"        # VEmpty

# 4. Load EZ model, wait for refresh
wr 0xDB "$MODELCFG"
wait_bit_clear 0xDB 0x8000 500 "ModelCFG.Refresh"

# 5. Restore hibernate config
wr 0xBA "$HIBCFG"

# 6. Clear POR
for (( i = 0; i < 10; i++ )); do
    rd 0x00
    wr 0x00 $(( R & 0xFFFD ))
    rd 0x00
    (( (R & 0x0002) == 0 )) && break
    sleep 0.01
done
(( (R & 0x0002) == 0 )) || die "could not clear POR bit"

printf 'Configured: DesignCap=0x%04X (%d mAh) IChgTerm=0x%04X (%d mA) VEmpty=0x%04X ModelCFG=%s\n' \
    "$DESIGNCAP" "$CAP_MAH" "$ICHGTERM" "$TERM_MA" "$VEMPTY" "$MODELCFG"
