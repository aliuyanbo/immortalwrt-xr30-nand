# ImmortalWrt XR30 NAND

This repository builds custom CMCC XR30 NAND firmware without forking ImmortalWrt.

## Build matrix

| Workflow | Upstream | Branch | Build type | Device |
|---|---|---|---|---|
| `build-25.12.yml` | [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) | `openwrt-25.12` | full source build | CMCC XR30 NAND |
| `build-mtwifi-25.12.yml` | [`padavanonly/immortalwrt-mt798x-mtwifi`](https://github.com/padavanonly/immortalwrt-mt798x-mtwifi) | `openwrt-25.12-flowoffload-mtwifi` | full source build with MTWiFi driver | CMCC XR30 NAND |
| `build-openwrt-25.12.yml` | [`openwrt/openwrt`](https://github.com/openwrt/openwrt) | `25.12.7` ImageBuilder | official ImageBuilder build | CMCC XR30 NAND |

### Standard 25.12 source build

- Clones `immortalwrt/immortalwrt` branch `openwrt-25.12`.
- Applies the XR30 NAND patch from `patches/immortalwrt-25.12/`.
- Uses `configs/source-25.12.config`.
- Always builds the latest commit on that branch.

### OpenWrt 25.12 ImageBuilder build

- Always resolves the newest official OpenWrt release in the `25.12` series.
- Builds the `cmcc_rax3000m` profile and applies the small XR30 NAND LED overlay.
- Package list is `packages/openwrt-25.12.txt`.
- Includes LuCI Simplified Chinese and the official `v2rayA` proxy UI. OpenClash is not in the official OpenWrt package feeds.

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
- `xr30-nand-openwrt-25.12-imagebuilder-20261226-sysupgrade.itb`

The workflows cache OpenWrt downloads and `ccache` separately for the standard and MTWiFi builds.
