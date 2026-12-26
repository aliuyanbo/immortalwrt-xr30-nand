#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/padavanonly/immortalwrt-mt798x-mtwifi.git}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-openwrt-25.12-flowoffload-mtwifi}"
MTWIFI_TARGET="${MTWIFI_TARGET:-mt7981}"
CONFIG_FILE="${CONFIG_FILE:-$REPO_DIR/configs/mtwifi-25.12.config}"
CONFIG_FILE="$(cd "$(dirname "$CONFIG_FILE")" && pwd)/$(basename "$CONFIG_FILE")"
XR30_PATCH_DIR="${XR30_PATCH_DIR:-$REPO_DIR/patches/mtwifi}"
XR30_PATCH_DIR="$(cd "$(dirname "$XR30_PATCH_DIR")" && pwd)/$(basename "$XR30_PATCH_DIR")"
BUILD_LABEL="${BUILD_LABEL:-xr30-nand-mtwifi-25.12}"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Config not found: $CONFIG_FILE" >&2
    exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
cd "$WORK_DIR"

git clone --depth=1 --branch "$UPSTREAM_BRANCH" "$UPSTREAM_REPO" src
cd src

if compgen -G "$XR30_PATCH_DIR/*.patch" >/dev/null; then
    git apply --3way "$XR30_PATCH_DIR"/*.patch
fi

./scripts/feeds update -a
./scripts/feeds install -a

cp "$CONFIG_FILE" .config
./mtwifi_config/import-mtwifi-config.sh "$MTWIFI_TARGET"
make defconfig

if ! make -j"$(nproc)"; then
    echo "Parallel build failed; retrying with verbose single-thread output." >&2
    make -j1 V=s
fi

OUTPUT_DIR="bin/targets/mediatek/filogic"
[[ -d "$OUTPUT_DIR" ]] || { echo "Output directory not found: $OUTPUT_DIR" >&2; exit 1; }

mkdir -p "$REPO_DIR/release"
while IFS= read -r -d '' source_file; do
    base="$(basename "$source_file")"
    case "$base" in
        *sysupgrade.itb) dest="${BUILD_LABEL}-sysupgrade.itb" ;;
        *nand-preloader.bin) dest="${BUILD_LABEL}-nand-preloader.bin" ;;
        *nand-bl31-uboot.fip) dest="${BUILD_LABEL}-nand-bl31-uboot.fip" ;;
        *) continue ;;
    esac
    cp -v "$source_file" "$REPO_DIR/release/$dest"
done < <(find "$OUTPUT_DIR" -maxdepth 1 -type f -print0)

(
    cd "$REPO_DIR/release"
    sha256sum -- * > SHA256SUMS
)

echo
echo "Build finished:"
ls -lh "$REPO_DIR/release"
