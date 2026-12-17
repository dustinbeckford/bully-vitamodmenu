#!/bin/sh
# Builds bmoverlay.suprx. Needs the VitaSDK (https://vitasdk.org) with the taiHEN stubs
# (vdpm taihen), and VITASDK set to where it is installed.
set -e
: "${VITASDK:?set VITASDK to your VitaSDK folder}"
export PATH="$VITASDK/bin:$PATH"
cd "$(dirname "$0")"
arm-vita-eabi-gcc -O2 -std=gnu17 -Wall -Wno-attribute-alias -Wl,-q -nostartfiles -nostdlib -fno-builtin \
  -o bmoverlay.elf main.c -ltaihen_stub -lSceDisplay_stub -lSceSysmem_stub -lSceIofilemgr_stub -lSceLibKernel_stub -lSceKernelThreadMgr_stub -lgcc
vita-elf-create -e exports.yml bmoverlay.elf bmoverlay.velf
vita-make-fself -c bmoverlay.velf bmoverlay.suprx
rm -f bmoverlay.elf bmoverlay.velf
ls -la bmoverlay.suprx
