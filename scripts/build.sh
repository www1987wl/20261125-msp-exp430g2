#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."

bin=.tools/msp430-gcc-9.3.1.11_linux64/bin
support=.tools/msp430-gcc-support-files/include
mkdir -p build
"$bin/msp430-elf-gcc" -mmcu=msp430g2553 -I"$support" -L"$support" \
    -std=c11 -Os -g -Wall -Wextra -Werror -ffunction-sections -fdata-sections \
    -Wl,--gc-sections,-Map=build/adc-smoke.map -o build/adc-smoke.elf src/adc-smoke.c
"$bin/msp430-elf-objcopy" -O ihex build/adc-smoke.elf build/adc-smoke.hex
"$bin/msp430-elf-size" build/adc-smoke.elf
