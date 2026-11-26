#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd -- "$(dirname -- "$0")/.."

case "${1:-}" in
    probe|flash|check) action=$1 ;;
    *) echo "Usage: $0 {probe|flash|check}" >&2; exit 2 ;;
esac

mapfile -t devices < <(lsusb -d 0451:f432 | awk '{ sub(/:$/, "", $4); print $2 "/" $4 }')
if ((${#devices[@]} != 1)); then
    echo "Connect exactly one TI 0451:f432 probe." >&2
    exit 1
fi
location=${devices[0]}
node="/dev/bus/usb/$location"
if [[ ! -r "$node" || ! -w "$node" ]]; then
    printf 'Read/write access is required for %s (TI 0451:f432).\n' "$node" >&2
    exit 1
fi

# Limit libusb 0.1 discovery to this probe. Scanning all buses on the
# test host stalled while reading an unrelated root hub.
mkdir -p build
scratch=$(mktemp -d build/board.XXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/${location%/*}"
ln -s -- "$node" "$scratch/$location"
export USB_DEVFS_PATH="$PWD/$scratch"

debug() {
    local output status=0
    output=$(timeout --signal=INT --kill-after=3s 30s ./scripts/mspdebug.sh \
        -U "${location/\//:}" rf2500 "$@" 2>&1) || status=$?
    printf '%s\n' "$output"
    # MSPDebug 0.25 can report a verification error with exit status zero.
    [[ $status == 0 ]] && ! grep -q '^ERROR:' <<< "$output"
}

probe=$(debug exit 2>&1) || { printf '%s\n' "$probe" >&2; exit 1; }
printf '%s\n' "$probe"
if [[ "$action" == probe ]]; then
    exit 0
fi
if ! grep -Eq '^Device: (MSP430G2xx3|MSP430G2553)$' <<< "$probe"; then
    echo "Expected MSP430G2553 (JTAG ID 0x2553 / MSP430G2xx3)." >&2
    exit 1
fi

image=build/adc-smoke.elf
if [[ ! -s "$image" ]]; then
    echo "Build the firmware first with ./scripts/build.sh." >&2
    exit 1
fi
if [[ "$action" == flash ]]; then
    debug "prog $image" "verify $image" | tee "$scratch/flash.log"
    grep -q '^Verifying ' "$scratch/flash.log"
    [[ $(grep -c '^Done, [1-9][0-9]* bytes total$' "$scratch/flash.log") == 2 ]]
    exit 0
fi

# MSP430 is little-endian. Each run stops after a complete ADC batch.
# Verify P1OUT at 0x21, on after the first batch and off after the second.
printf '\020\000' > "$scratch/count.bin"
printf '\100' > "$scratch/on.bin"
printf '\000' > "$scratch/off.bin"
debug "verify $image" "sym import $image" reset "setbreak adc_led_on 0" \
    run "save_raw adc_completed 2 $scratch/count-1.bin" "save_raw 0x21 1 $scratch/led-1.bin" \
    "setbreak adc_led_off 0" run "save_raw adc_completed 2 $scratch/count-2.bin" "save_raw 0x21 1 $scratch/led-2.bin" \
    "delbreak" reset | tee "$scratch/check.log"
grep -q '^Verifying ' "$scratch/check.log"
for batch in 1 2; do
    cmp "$scratch/count.bin" "$scratch/count-$batch.bin"
done
cmp "$scratch/on.bin" "$scratch/led-1.bin"
cmp "$scratch/off.bin" "$scratch/led-2.bin"
echo "PASS: flash matches the build, and two ADC10 batches each completed 16 conversions with alternating P1.6 output."
