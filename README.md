# ImmortalWrt XR30 NAND

This repository builds custom CMCC XR30 NAND firmware without forking ImmortalWrt.

## Build matrix

| Workflow | Upstream | Branch | Build type | Device |
|---|---|---|---|---|
| `build-25.12.yml` | [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) | official **ImmortalWrt 25.12.2** ImageBuilder | ImageBuilder build | CMCC XR30 NAND |
| `build-mtwifi-25.12.yml` | [`padavanonly/immortalwrt-mt798x-mtwifi`](https://github.com/padavanonly/immortalwrt-mt798x-mtwifi) | `openwrt-25.12-flowoffload-mtwifi` | full source build with MTWiFi driver | CMCC XR30 NAND |

### Standard 25.12 build

- Uses the official **25.12.2** ImageBuilder.
- Does **not** build from source.
- Applies the XR30 NAND DTB overlay on top of the upstream RAX3000M NAND base.
- Package list comes from `packages/25.12.txt`.

### MTWiFi 25.12 build

- Clones the `padavanonly/immortalwrt-mt798x-mtwifi` repository.
- Uses branch `openwrt-25.12-flowoffload-mtwifi`.
- Applies the XR30 NAND patch from `patches/mtwifi/`.
- Imports MTWiFi settings with `mtwifi_config/import-mtwifi-config.sh mt7981`.
- Package/config base comes from `configs/mtwifi-25.12.config`.

## Local builds

Standard ImageBuilder build:

```bash
IMMORTALWRT_VERSION=25.12.2 ./scripts/build-ib.sh
```

MTWiFi source build:

```bash
UPSTREAM_BRANCH=openwrt-25.12-flowoffload-mtwifi ./scripts/build-mtwifi.sh
```

## Output

All builds write artifacts to `release/` and upload a GitHub release on successful `main` builds.
