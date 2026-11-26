#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."

tools_dir="$PWD/.tools"
downloads="$tools_dir/downloads"
mkdir -p "$downloads" "$tools_dir/ubuntu"

download() {
    local url=$1 name=$2 hash=$3
    if [[ ! -f "$downloads/$name" ]]; then
        curl --fail --location --silent --show-error --retry 2 \
            "$url" -o "$downloads/$name.part"
        mv -- "$downloads/$name.part" "$downloads/$name"
    fi
    (cd -- "$downloads" && printf '%s  %s\n' "$hash" "$name" | sha256sum --check)
}

ti=https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-LlCjWuAbzH/9.3.1.2
ubuntu=https://archive.ubuntu.com/ubuntu/pool
download "$ti/msp430-gcc-9.3.1.11_linux64.tar.bz2" gcc.tar.bz2 \
    b60851b61565e3ddd2193298a3fac5120c2402597174106cc5f8482b9e9986e6
download "$ti/msp430-gcc-support-files-1.212.zip" support.zip \
    3b1a39f10a344dfefb767e60ac35becef4c065013be86993195b138a5fb0b8d6
download "$ubuntu/universe/m/mspdebug/mspdebug_0.25-1build1_amd64.deb" mspdebug.deb \
    d62ece8502a6fbd44135de4e2b6db355283d5ef8d66de77cb18b4c00ca935953
download "$ubuntu/main/libu/libusb/libusb-0.1-4_0.1.12-35build2_amd64.deb" libusb.deb \
    93bf0d7ce14aaf5636aa14dbeaf6c6e34c6191e1c422bebd33c89150c6e9123b

tar -xjf "$downloads/gcc.tar.bz2" -C "$tools_dir"
unzip -oq "$downloads/support.zip" -d "$tools_dir"
dpkg-deb --extract "$downloads/mspdebug.deb" "$tools_dir/ubuntu"
dpkg-deb --extract "$downloads/libusb.deb" "$tools_dir/ubuntu"
