#!/bin/sh
# builds release/BullyModMenu.vpk. Needs VITASDK set, and the compiled menu: python tools/build.py --lur-only
set -e
export PATH="$VITASDK/bin:$PATH"
cd "$(dirname "$0")"
mkdir -p build
arm-vita-eabi-gcc -O2 -std=gnu17 -Wall -Wno-attribute-alias -fno-builtin-printf -Wl,-q -nostartfiles -nostdlib \
  -o build/installer.elf main.c core.c -lc -lgcc -lSceDisplay_stub -lSceCtrl_stub -lScePower_stub -lSceIofilemgr_stub \
  -lSceSysmem_stub -lSceLibKernel_stub -lSceKernelThreadMgr_stub -lSceProcessmgr_stub
vita-elf-create build/installer.elf build/installer.velf
vita-make-fself -c build/installer.velf build/eboot.bin
vita-mksfoex -s TITLE_ID=BMMI00001 -s APP_VER=01.71 "Bully Mod Menu" build/param.sfo
vita-pack-vpk -s build/param.sfo -b build/eboot.bin \
  -a sce_sys/icon0.png=sce_sys/icon0.png \
  -a ../release/bmoverlay.suprx=bmoverlay.suprx -a build/boot.lur=boot.lur -a build/BModMenu.lur=BModMenu.lur -a build/BModStr.lur=BModStr.lur -a build/BModFgt.lur=BModFgt.lur -a build/BModUi.lur=BModUi.lur -a build/BModMor.lur=BModMor.lur -a build/BModCar.lur=BModCar.lur -a build/BModPho.lur=BModPho.lur -a build/BModCir.lur=BModCir.lur \
  ../release/BullyModMenu.vpk
ls -la ../release/BullyModMenu.vpk
