#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
IB_DIR="${1:-}"
DTSO="${2:-$REPO_DIR/dts/mt7981b-cmcc-xr30-nand.dtso}"

if [[ -z "$IB_DIR" || ! -d "$IB_DIR" || ! -f "$DTSO" ]]; then
    echo "Usage: $0 <ImageBuilder_Directory> [XR30_DTSO]"
    exit 1
fi

DTSO="$(cd "$(dirname "$DTSO")" && pwd)/$(basename "$DTSO")"
IB_DIR="$(cd "$IB_DIR" && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cd "$IB_DIR"

# 1. Merge the XR30 NAND overlay into the RAX3000M NAND base DTB.
KDIR="$(find build_dir -type d -name 'linux-mediatek_filogic' | head -n 1)"
BASE_DTB="$(find "${KDIR:?Kernel build_dir not found}" -name 'image-*rax3000m.dtb' | head -n 1)"
NAND_DTBO="$(find "$KDIR" -name 'image-*rax3000m-nand.dtbo' | head -n 1)"
: "${BASE_DTB:?RAX3000M base DTB not found}"
: "${NAND_DTBO:?RAX3000M NAND DTBO not found}"

[[ -f "$BASE_DTB.orig" ]] || cp "$BASE_DTB" "$BASE_DTB.orig"
dtc -@ -I dts -O dtb -o "$TMP_DIR/xr30.dtbo" "$DTSO"
fdtoverlay -i "$BASE_DTB.orig" -o "$TMP_DIR/xr30-nand.dtb" "$NAND_DTBO" "$TMP_DIR/xr30.dtbo"
cp "$TMP_DIR/xr30-nand.dtb" "$BASE_DTB"
echo "Injected XR30 NAND DTB into $BASE_DTB"

# 2. Add XR30-compatible sysupgrade metadata without renaming upstream profiles.
MK_FILE="target/linux/mediatek/image/filogic.mk"
if ! grep -q 'cmcc,xr30-nand' "$MK_FILE"; then
    grep -qx 'define Device/cmcc_rax3000m' "$MK_FILE" || {
        echo "define Device/cmcc_rax3000m not found in $MK_FILE" >&2
        exit 1
    }
    sed -i '/^define Device\/cmcc_rax3000m$/a \  SUPPORTED_DEVICES += cmcc,xr30 cmcc,xr30-nand' "$MK_FILE"
    echo "Added XR30 SUPPORTED_DEVICES to $MK_FILE"
fi

# 3. Generate XR30 board hooks from the same ImageBuilder base-files APK.
APK_BIN="staging_dir/host/bin/apk"
[[ -x "$APK_BIN" ]] || APK_BIN="$(command -v apk)"
BASE_FILES_APK="$(find packages staging_dir/packages -name 'base-files-*.apk' 2>/dev/null | head -n 1 || true)"
if [[ -z "$BASE_FILES_APK" ]]; then
    "$APK_BIN" --repositories-file repositories --keys-dir keys fetch -o "$TMP_DIR" base-files
    BASE_FILES_APK="$(find "$TMP_DIR" -maxdepth 1 -name 'base-files-*.apk' | head -n 1)"
fi
: "${BASE_FILES_APK:?base-files APK not found}"

mkdir -p "$TMP_DIR/base-files"
"$APK_BIN" extract --allow-untrusted --destination "$TMP_DIR/base-files" "$BASE_FILES_APK"

mkdir -p "$REPO_DIR/files/etc/board.d" "$REPO_DIR/files/lib/upgrade"
for rel in etc/board.d/02_network lib/upgrade/platform.sh; do
    awk '{print} /cmcc,rax3000m\|\\/{print "\tcmcc,xr30*|\\"}' "$TMP_DIR/base-files/$rel" > "$REPO_DIR/files/$rel"
    chmod +x "$REPO_DIR/files/$rel"
done

XR30_HOOKS="$(grep -c 'cmcc,xr30' "$REPO_DIR/files/etc/board.d/02_network" "$REPO_DIR/files/lib/upgrade/platform.sh" | awk -F: '{s+=$2} END {print s}')"
if [[ "$XR30_HOOKS" -lt 4 ]]; then
    echo "Expected at least 4 XR30 hooks, got $XR30_HOOKS" >&2
    exit 1
fi

echo "Generated XR30 board and upgrade hooks"
