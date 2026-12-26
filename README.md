# ImmortalWrt XR30 NAND

This repository builds custom CMCC XR30 NAND firmware without forking ImmortalWrt.

## Build matrix

| Workflow | Upstream | Branch | Build type | Device |
|---|---|---|---|---|
| `build-25.12.yml` | [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) | `openwrt-25.12` | full source build | CMCC XR30 NAND |
| `build-mtwifi-25.12.yml` | [`padavanonly/immortalwrt-mt798x-mtwifi`](https://github.com/padavanonly/immortalwrt-mt798x-mtwifi) | `openwrt-25.12-flowoffload-mtwifi` | full source build with MTWiFi driver | CMCC XR30 NAND |
| `build-imagebuilder.yml` | official snapshot ImageBuilder | `snapshot` | ImageBuilder assembly | CMCC XR30 NAND |

### Standard 25.12 source build

- Clones `immortalwrt/immortalwrt` branch `openwrt-25.12`.
- Applies the XR30 NAND patch from `patches/immortalwrt-25.12/`.
- Uses `configs/source-25.12.config`.
- Always builds the latest commit on that branch.

### Snapshot ImageBuilder build

- Uses the official ImmortalWrt snapshot ImageBuilder.
- Assembles XR30 NAND firmware without a full source compile.
- Adds an XR30 NAND DTB overlay and sysupgrade hooks.
- Faster to build, but not the same as the latest full-source 25.12 build.

### MTWiFi 25.12 source build

- Clones the `padavanonly/immortalwrt-mt798x-mtwifi` repository.
- Uses branch `openwrt-25.12-flowoffload-mtwifi`.
- Applies the XR30 NAND patch from `patches/mtwifi/`.
- Imports MTWiFi settings with `mtwifi_config/import-mtwifi-config.sh mt7981`.
- Package/config base comes from `configs/mtwifi-25.12.config`.

## Output

All builds write artifacts to `release/` and upload a GitHub release on successful `main` builds.

Firmware filenames use a build date suffix, for example:

- `xr30-nand-immortalwrt-25.12-source-20261226-sysupgrade.itb`
- `xr30-nand-immortalwrt-25.12-mtwifi-20261226-sysupgrade.itb`
- `xr30-nand-imagebuilder-snapshot-20261226-sysupgrade.itb`

The workflows cache OpenWrt downloads and `ccache` separately for the standard and MTWiFi builds.
