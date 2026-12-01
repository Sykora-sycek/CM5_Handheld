#!/bin/bash
# Read battery state from the MAX17260 (10 mOhm sense resistor).
#
# Usage:  max17260_read.sh [bus]          full readout
#         max17260_read.sh -p [bus]       percentage only (integer)
#         (arguments in any order)
# Needs:  i2c-tools

set -u

BUS=10                      # default I2C bus (SDA0/SCL0 on this board)
PERCENT_ONLY=0
ADDR=0x36

for arg in "$@"; do
    case "$arg" in
        -p|--percent) PERCENT_ONLY=1 ;;
        ''|*[!0-9]*) echo "Unknown argument: $arg" >&2
                     echo "Usage: $0 [-p] [bus]" >&2; exit 1 ;;
        *) BUS=$arg ;;
    esac
done

die() { echo "Error: $*" >&2; exit 1; }

# rd <reg>: reads a 16-bit register into $R, stops the script on I2C failure
rd() {
    local v
    v=$(i2cget -y "$BUS" "$ADDR" "$1" w) || die "I2C read of register $1 failed (bus $BUS, addr $ADDR)"
    R=$(( v ))
}

# rds <reg>: same, but as a signed 16-bit value
rds() { rd "$1"; (( R > 32767 )) && R=$(( R - 65536 )); return 0; }

rd 0x06; SOC=$R                 # RepSOC, 1/256 %

if (( PERCENT_ONLY )); then
    echo $(( (SOC + 128) / 256 ))
    exit 0
fi

rd  0x09; VCELL=$R              # 78.125 uV
rds 0x0A; CUR=$R                # 0.15625 mA, + = charging
rds 0x0B; AVG=$R
rd  0x05; REPCAP=$R             # 0.5 mAh
rd  0x10; FULLCAP=$R
rds 0x08; TEMP=$R               # 1/256 degC (die temperature by default)
rd  0x11; TTE=$R                # 5.625 s, 0xFFFF = n/a
rd  0x20; TTF=$R

awk -v soc="$SOC" -v v="$VCELL" -v c="$CUR" -v a="$AVG" \
    -v rc="$REPCAP" -v fc="$FULLCAP" -v t="$TEMP" -v tte="$TTE" -v ttf="$TTF" 'BEGIN {
    printf "Charge:      %6.1f %%\n", soc / 256
    printf "Voltage:     %6.3f V\n", v * 78.125e-6
    printf "Current:     %8.1f mA (avg %.1f mA)\n", c * 0.15625, a * 0.15625
    printf "Remaining:   %6.0f / %.0f mAh\n", rc * 0.5, fc * 0.5
    printf "Temperature: %6.1f C\n", t / 256
    if (tte != 65535) printf "Time to empty: %.0f min\n", tte * 5.625 / 60
    if (ttf != 65535) printf "Time to full:  %.0f min\n", ttf * 5.625 / 60
}'
