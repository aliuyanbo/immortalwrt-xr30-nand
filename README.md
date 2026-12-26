# ImmortalWrt XR30 NAND

This repository builds a custom CMCC XR30 NAND firmware using the official
ImmortalWrt ImageBuilder. It intentionally does **not** fork ImmortalWrt.

## Branches

- `main` builds ImmortalWrt **25.12** firmware.

To add another upstream branch later, add a matching package list in
`packages/` and a workflow using the corresponding `IMMORTALWRT_VERSION`,
`IB_SUBPATH`, and `IB_TARBALL` values.

## Files

- `dts/mt7981b-cmcc-xr30-nand.dtso` — XR30-specific device tree overlay
- `scripts/patch_ib.sh` — injects XR30 into the extracted ImageBuilder
- `scripts/build-ib.sh` — downloads, verifies, patches, and builds
- `packages/25.12.txt` — package list based on the current 25.12 config
- `files/` — generated board/upgrade hooks plus optional custom files

## Local build

```bash
IMMORTALWRT_VERSION=25.12.2 ./scripts/build-ib.sh
```

The final images are written to `release/`.
