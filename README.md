# 20261125 · MSP-EXP430G2 ADC smoke test

Bare-metal firmware for the original TI MSP-EXP430G2 LaunchPad with an
MSP430G2553. The ADC10 samples the internal temperature sensor on channel 10.
Firmware reads ADC10MEM after each conversion-complete flag and toggles
the onboard P1.6 green LED after each batch of 16 conversions. The LED
should change state about twice per second after reset. No external ADC
wiring or serial connection is needed.

## Build on Ubuntu x86-64

```sh
./scripts/setup-tools.sh
./scripts/build.sh
```

Setup requires Bash, curl, sha256sum, tar with bzip2 support, unzip and
dpkg-deb. It verifies the archive hashes, then extracts the tools under
`.tools/`. The build uses TI MSP430 GCC 9.3.1.11 and TI device support files
1.212. Programming uses MSPDebug 0.25 (Ubuntu package 0.25-1build1) with
libusb 0.1 (Ubuntu package 2:0.1.12-35build2). The host supplies glibc and
libreadline. Output is in `build/` as ELF, Intel HEX and linker map files.

## Program and verify on the board

Connect the original LaunchPad over USB with its target power and
Spy-Bi-Wire jumpers in place. Check that the chip is marked MSP430G2553.
Run `lsusb -d 0451:f432` to identify the probe. If the device node is
inaccessible, an administrator can grant temporary access to that node.
For example, for Bus 003 Device 038:

```sh
sudo setfacl -m u:"$(id -un)":rw /dev/bus/usb/003/038
```

Use the bus and device numbers displayed on your machine. A USB reconnect
usually assigns a new device number and drops the temporary ACL.

```sh
./scripts/board.sh probe
./scripts/board.sh flash
./scripts/board.sh check
```

`flash` replaces the application in main flash and compares the programmed
bytes to the ELF. `check` compares the flash again, then starts from reset
and checks the conversion counter and P1.6 output latch after two successive
batches. The expected counter is 16 both times, with P1.6 high then low.
The check returns a nonzero status for a mismatch or timeout. Press the
board's reset button to repeat the LED check in standalone operation.

## Verification on 2026-11-26

- Ubuntu 26.04.1 LTS x86-64. The cross-build passed with warnings treated
  as errors. A clean tool download and rebuild produced byte-identical HEX.
  All record checksums and the reset vector passed validation. MSPDebug
  loaded and verified the 204-byte image in its simulator.
- Real hardware confirmed TI probe 0451:f432 and MSP430G2553 target ID
  0x2553 over Spy-Bi-Wire. All 204 firmware bytes were programmed and
  read back successfully.
- Two independent checks from reset each hit the two ADC batch
  breakpoints. Both batches completed 16 conversions, and P1.6 read
  high after the first batch and low after the second. The probe
  released the target to run the firmware on disconnect.

## References

- [TI MSP-EXP430G2 user's guide](https://www.ti.com/lit/pdf/slau318)
- [TI MSP430G2553 data sheet](https://www.ti.com/lit/ds/symlink/msp430g2553.pdf)
- [TI MSP430x2xx family user's guide](https://www.ti.com/lit/pdf/slau144)
- [TI MSP430 GCC downloads](https://www.ti.com/tool/download/MSP430-GCC-OPENSOURCE)
- [MSPDebug manual](https://github.com/dlbeer/mspdebug/blob/v0.25/mspdebug.man)
