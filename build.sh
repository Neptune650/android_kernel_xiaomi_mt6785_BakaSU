#!/usr/bin/env bash
set -euo pipefail

KERNEL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="${OUT_DIR:-$KERNEL_DIR/out}"
TOOLCHAIN_DIR="${TOOLCHAIN_DIR:-$KERNEL_DIR/toolchain}"
DEFCONFIG="rosemary_defconfig"
JOBS="${JOBS:-$(nproc)}"

if [[ ! -x "$TOOLCHAIN_DIR/bin/clang" ]]; then
    echo "Error: Clang toolchain not found at $TOOLCHAIN_DIR/bin/clang" >&2
    exit 1
fi

export PATH="$TOOLCHAIN_DIR/bin:$PATH"
export LD_LIBRARY_PATH="$TOOLCHAIN_DIR/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

MAKE_ARGS=(
    -C "$KERNEL_DIR"
    O="$OUT_DIR"
    ARCH=arm64
    LLVM=1
    LLVM_IAS=1
    CROSS_COMPILE=aarch64-linux-gnu-
)

case "${1:-}" in
    clean)
        echo "==> Cleaning $OUT_DIR..."
        rm -rf "$OUT_DIR"
        exit 0
        ;;
    menuconfig)
        make "${MAKE_ARGS[@]}" "$DEFCONFIG"
        make "${MAKE_ARGS[@]}" menuconfig
        exit 0
        ;;
esac

START_TIME=$(date +%s)

echo "==> Configuring kernel with $DEFCONFIG..."
make "${MAKE_ARGS[@]}" "$DEFCONFIG"

echo "==> Building kernel using $JOBS threads..."
make -j"$JOBS" "${MAKE_ARGS[@]}" "$@"

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

echo "==> Build completed in $((ELAPSED / 60))m $((ELAPSED % 60))s"
echo "==> Boot artifacts in $OUT_DIR/arch/arm64/boot/:"
ls -lh "$OUT_DIR/arch/arm64/boot/"Image* 2>/dev/null || true

cp $OUT_DIR/arch/arm64/boot/Image repack/kernel
cd repack
magiskboot repack $KERNEL_DIR/boot.img $KERNEL_DIR/new-boot.img
