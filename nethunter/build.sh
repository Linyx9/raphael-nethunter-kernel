#!/usr/bin/env bash
# Linyx-NH kernel build script for raphael (Redmi K20 Pro / Mi 9T Pro).
# Run from anywhere:
#   ./nethunter/build.sh nethunter   -> NetHunter build
#   ./nethunter/build.sh stock       -> plain crDroid kernel
#   ./nethunter/build.sh clean       -> remove out/
#
# Env overrides:
#   TOOLCHAIN=/path/to/proton-clang   (default: ~/toolchain/proton-clang)
#   AK3=/path/to/AnyKernel3           (default: <repo>/AnyKernel3, else ../AnyKernel3)
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "$HERE/.." && pwd)          # repo root = kernel source tree
OUT=$SRC/out
TC=${TOOLCHAIN:-$HOME/toolchain/proton-clang}
AK3=${AK3:-$([ -d "$SRC/AnyKernel3" ] && echo "$SRC/AnyKernel3" || echo "$SRC/../AnyKernel3")}
MODE=${1:-stock}
B=$TC/bin

[ -x "$B/clang" ] || { echo "Proton Clang not found at $TC (set TOOLCHAIN=...)"; exit 1; }

# Keep the toolchain OFF PATH (its old ld can't link host tools against new glibc);
# expose only the non-conflicting llvm-* via a shim dir.
SHIM=$SRC/.tc-shim
if [ ! -d "$SHIM" ]; then
  mkdir -p "$SHIM"
  for t in "$B"/*; do n=$(basename "$t")
    case $n in ld|ld.bfd|ld.gold|as|ar|nm|gcc|g++|cc|c++|cpp|objcopy|objdump|strip|ranlib) continue;; esac
    ln -s "$t" "$SHIM/$n"
  done
fi
export PATH=$SHIM:$PATH ARCH=arm64 SUBARCH=arm64
export KBUILD_BUILD_USER=${KBUILD_BUILD_USER:-linyx} KBUILD_BUILD_HOST=${KBUILD_BUILD_HOST:-kali}

MAKE=(make -C "$SRC" O="$OUT" -j"$(nproc)"
      CC="ccache $B/clang" LD="$B/ld.lld" AR="$B/llvm-ar" NM="$B/llvm-nm"
      OBJCOPY="$B/llvm-objcopy" OBJDUMP="$B/llvm-objdump" STRIP="$B/llvm-strip"
      CROSS_COMPILE="$B/aarch64-linux-gnu-" CROSS_COMPILE_ARM32="$B/arm-linux-gnueabi-"
      CLANG_TRIPLE=aarch64-linux-gnu-
      DTC_EXT=/usr/bin/dtc)   # in-tree dtc 1.4.4 can't parse Xiaomi overlays

[ "$MODE" = clean ] && { rm -rf "$OUT"; echo "out/ removed"; exit 0; }

FRAGS=(vendor/xiaomi/sm8150-common.config vendor/xiaomi/raphael.config)
if [ "$MODE" = nethunter ]; then
  cp "$HERE/nethunter.config" "$SRC/arch/arm64/configs/vendor/xiaomi/nethunter.config"
  FRAGS+=(vendor/xiaomi/nethunter.config)
fi

touch "$SRC/.scmversion"   # no "+"/git-hash suffix on the version
"${MAKE[@]}" vendor/sm8150-perf_defconfig "${FRAGS[@]}"
"${MAKE[@]}"

IMG=$OUT/arch/arm64/boot/Image
[ -f "$IMG" ] || { echo "Image not built!"; exit 1; }
KREL=$(cat "$OUT/include/config/kernel.release")
echo "Kernel: $KREL"

if [ -d "$AK3" ]; then
  [ "$MODE" = nethunter ] && NAME="Linyx-NH NetHunter" || NAME="crDroid stock"
  sed -i "s|^kernel.string=.*|kernel.string=$NAME ($KREL)|" "$AK3/anykernel.sh"
  cp "$IMG" "$AK3/Image"
  ZIP=$SRC/raphael-$MODE-$KREL-$(date +%Y%m%d-%H%M).zip
  (cd "$AK3" && zip -r9 "$ZIP" . -x '.git*' 'README.md' '*placeholder' >/dev/null)
  echo "Flashable zip: $ZIP"
else
  echo "AnyKernel3 not found (set AK3=...); kernel Image at: $IMG"
fi
