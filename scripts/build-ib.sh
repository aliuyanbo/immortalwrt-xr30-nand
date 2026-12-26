#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [[ -n "${OPENWRT_SERIES:-}" ]]; then
    MIRROR="${MIRROR:-https://downloads.openwrt.org}"
    IB_VERSION="$(curl -fsSL --retry 3 --connect-timeout 15 "$MIRROR/releases/"         | sed -n 's/.*href="\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)\/.*/\1/p'         | grep -E "^${OPENWRT_SERIES}\.[0-9]+$"         | sort -V | tail -n 1)"
    [[ -n "$IB_VERSION" ]] || {
        echo "Unable to find latest OpenWrt release in series: $OPENWRT_SERIES" >&2
        exit 1
    }
    IB_SUBPATH="releases/$IB_VERSION/targets/mediatek/filogic"
    IB_TARBALL="openwrt-imagebuilder-$IB_VERSION-mediatek-filogic.Linux-x86_64.tar.zst"
    IB_DIR_PREFIX="openwrt-imagebuilder"
else
    IMMORTALWRT_VERSION="${IMMORTALWRT_VERSION:-snapshot}"
    if [[ "$IMMORTALWRT_VERSION" == "snapshot" ]]; then
        IB_SUBPATH="${IB_SUBPATH:-snapshots/targets/mediatek/filogic}"
        IB_TARBALL="${IB_TARBALL:-immortalwrt-imagebuilder-mediatek-filogic.Linux-x86_64.tar.zst}"
    else
        IB_SUBPATH="${IB_SUBPATH:-releases/$IMMORTALWRT_VERSION/targets/mediatek/filogic}"
        IB_TARBALL="${IB_TARBALL:-immortalwrt-imagebuilder-$IMMORTALWRT_VERSION-mediatek-filogic.Linux-x86_64.tar.zst}"
    fi
fi
PROFILE="${PROFILE:-cmcc_rax3000m}"
PACKAGES_FILE="${PACKAGES_FILE:-$REPO_DIR/packages/25.12.txt}"
PACKAGES_FILE="$(cd "$(dirname "$PACKAGES_FILE")" && pwd)/$(basename "$PACKAGES_FILE")"
if [[ -n "${OPENWRT_SERIES:-}" ]]; then
    BUILD_LABEL_PREFIX="${BUILD_LABEL_PREFIX:-xr30-nand-openwrt-$IB_VERSION-imagebuilder}"
else
    BUILD_LABEL_PREFIX="${BUILD_LABEL_PREFIX:-xr30-nand-imagebuilder-$IMMORTALWRT_VERSION}"
fi
BUILD_LABEL="${BUILD_LABEL:-${BUILD_LABEL_PREFIX}-$(date +%Y%m%d)}"
MIRROR="${MIRROR:-https://downloads.immortalwrt.org}"

if [[ ! -f "$PACKAGES_FILE" ]]; then
    echo "Package list not found: $PACKAGES_FILE" >&2
    exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
cd "$WORK_DIR"

SHA256SUMS="$(curl -fsSL --retry 3 --connect-timeout 15 "$MIRROR/$IB_SUBPATH/sha256sums")"
EXPECTED_SHA="$(awk -v f="$IB_TARBALL" '$2 == f || $2 == "*" f {print $1; exit}' <<< "$SHA256SUMS")"
[[ -n "$EXPECTED_SHA" ]] || { echo "Unable to resolve checksum for $IB_TARBALL" >&2; exit 1; }

printf '%s  ib.tar.zst\n' "$EXPECTED_SHA" > ib.sha256
curl -fsSL --retry 3 --connect-timeout 15 --max-time 900 "$MIRROR/$IB_SUBPATH/$IB_TARBALL" -o ib.tar.zst
sha256sum -c ib.sha256

tar -I zstd -xf ib.tar.zst
IB_DIR_PREFIX="${IB_DIR_PREFIX:-immortalwrt-imagebuilder}"
IB_DIR="$(find . -maxdepth 1 -type d -name "$IB_DIR_PREFIX-*" | head -n 1)"
: "${IB_DIR:?Extracted ImageBuilder directory not found}"
IB_DIR="$(cd "$IB_DIR" && pwd)"

chmod +x "$REPO_DIR/scripts/patch_ib.sh"
"$REPO_DIR/scripts/patch_ib.sh" "$IB_DIR"

PACKAGES_LIST="$(grep -vE '^\s*(#|$)' "$PACKAGES_FILE" | tr '\n' ' ')"
make -C "$IB_DIR" image \
  PROFILE="$PROFILE" \
  PACKAGES="$PACKAGES_LIST" \
  FILES="$REPO_DIR/files"

OUTPUT_DIR="$(find "$IB_DIR/bin" -type d -name 'filogic' | head -n 1)"
: "${OUTPUT_DIR:?Firmware output directory not found}"

mkdir -p "$REPO_DIR/release"
find "$OUTPUT_DIR" -maxdepth 1 -type f -name '*sysupgrade.itb' -print0 |
  while IFS= read -r -d '' file; do
      cp -v "$file" "$REPO_DIR/release/${BUILD_LABEL}-sysupgrade.itb"
  done
find "$OUTPUT_DIR" -maxdepth 1 -type f -name '*.manifest' -print0 |
  while IFS= read -r -d '' file; do
      cp -v "$file" "$REPO_DIR/release/${BUILD_LABEL}.manifest"
  done
find "$OUTPUT_DIR" -maxdepth 1 -type f -name '*nand-preloader.bin' -print0 |
  while IFS= read -r -d '' file; do
      cp -v "$file" "$REPO_DIR/release/${BUILD_LABEL}-nand-preloader.bin"
  done
find "$OUTPUT_DIR" -maxdepth 1 -type f -name '*nand-bl31-uboot.fip' -print0 |
  while IFS= read -r -d '' file; do
      cp -v "$file" "$REPO_DIR/release/${BUILD_LABEL}-nand-bl31-uboot.fip"
  done

FWTOOL="$IB_DIR/staging_dir/host/bin/fwtool"
[[ -x "$FWTOOL" ]] || { echo "fwtool not found at $FWTOOL" >&2; exit 1; }
for itb in "$REPO_DIR/release/${BUILD_LABEL}-sysupgrade.itb"; do
    META="$("$FWTOOL" -q -i /dev/stdout "$itb")"
    echo "$META"
    grep -q 'cmcc,xr30-nand' <<< "$META" || {
        echo "cmcc,xr30-nand missing from sysupgrade metadata" >&2
        exit 1
    }
done

(
    cd "$REPO_DIR/release"
    sha256sum -- * > SHA256SUMS
)

echo
echo "Build finished:"
ls -lh "$REPO_DIR/release"
