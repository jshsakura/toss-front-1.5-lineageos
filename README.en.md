# Toss Front 1.5 gen (PLF02WH) → LineageOS 18.1

🇰🇷 [한국어](README.md) | 🇺🇸 **English**

The procedure that installed **LineageOS 18.1 (Android 11) + Pico GApps** on a Toss Front 1.5th-generation terminal, and a Windows tool that automates exactly that procedure.

- Device: Toss Front 1.5 gen `PLF02WH`, stock firmware **build 424**
- Result: Toss logo → LineageOS boot animation → setup wizard → working system

> [!WARNING]
> **PLF02WH (1.5 gen) only.** Do not use on gen 1 (PLF00WH) or gen 2. The payment-terminal function is gone afterwards; use at your own risk.

## Requirements

- Toss Front 1.5 gen `PLF02WH` (check the bottom label)
- Windows 10/11 64-bit PC, 20 GB+ free space
- Micro-USB **data** cable, the device's USB-C power

## Files used

**The tool downloads all of these automatically** (SHA-256 checked). Download them yourself only for the manual procedure.

| File | Purpose | Source |
|---|---|---|
| RKDevTool v2.96 | backup / flashing | [RKDevTool_Release_v2.96_zh.zip](https://dl.radxa.com/tools/windows/RKDevTool_Release_v2.96_zh.zip) (Radxa) |
| Rockchip driver v5.14 | lets the PC see the device | [DriverAssitant_v5.14.zip](https://dl.radxa.com/tools/windows/DriverAssitant_v5.14.zip) (Radxa) |
| RK3399 loader v1.30.130 | for backup (loaded into RAM) | [rk3399_loader_v1.30.130.bin](https://github.com/radxa/rkbin/raw/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin) (Radxa rkbin) |
| LineageOS 18.1 GSI | the Android system | [lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz](https://sourceforge.net/projects/andyyan-gsi/files/lineage-18.x/lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz/download) (Andy Yan) |
| OpenGApps 11.0 Pico | Play Store and Google apps | [open_gapps-arm64-11.0-pico-20220503.zip](https://sourceforge.net/projects/opengapps/files/arm64/20220503/open_gapps-arm64-11.0-pico-20220503.zip/download) |
| lpmake / lpunpack | unpack / build super images | [lpunpack_and_lpmake_cmake 220922](https://github.com/thka2016/lpunpack_and_lpmake_cmake/releases/tag/220922) |
| Cygwin (e2fsprogs, xz, lzip) | image editing | [cygwin.com](https://cygwin.com/) (installed inside the project folder by the builder) |

## One-shot (tool)

1. Get this repository: `Code` → `Download ZIP` → extract to a short ASCII path (e.g. `C:\toss`)
2. **Run `Start.bat` → type `1` (full automatic run)**
3. Then automatically: downloads → driver install → backup → build → flash → userdata wipe
4. The only manual parts:
   - Click `Install Driver` in the driver installer (first time only)
   - Enter Loader mode twice (before backup, before flashing) — the steps are shown on screen
   - Type the confirmations: `YES` (Google apps personal-use terms), `FLASH`, `ERASE`
5. When done, unplug/replug power to boot

| Menu | What it does |
|---|---|
| `[2]` setup | download RKDevTool v2.96, driver, loader (SHA-256), English UI, disable auto-reboot after writing, install driver |
| `[3]` backup | read partition table → Go Maskrom → load v1.30.130 loader into RAM → dump everything except userdata |
| `[4]` build | compute the layout from the stock super → build the LineageOS super image |
| `[5]` flash | write super in 256 MB chunks by address |
| `[6]` wipe userdata | EraseLBA over the userdata range read from the device |
| `[7]` restore stock | write the backed-up super back + wipe userdata |

`Start.bat 3` runs a single menu item. Backups go to `work\backup\`, the build to `builder\output\`, the log to `work\toolkit.log`. (The menu text is Korean.)

---

## The procedure that worked (manual)

This is what the tool does, by hand. It succeeded in exactly this order.

### 1. Driver

1. Extract [DriverAssitant_v5.14.zip](https://dl.radxa.com/tools/windows/DriverAssitant_v5.14.zip)
2. Run `DriverInstall.exe` → accept the admin prompt → **`Install Driver`**
3. Check: `pnputil /enum-drivers` lists `rockusb.inf` (Fuzhou Rockchip, 5.14)

### 2. RKDevTool v2.96

1. Extract [RKDevTool_Release_v2.96_zh.zip](https://dl.radxa.com/tools/windows/RKDevTool_Release_v2.96_zh.zip) (use **v2.96**; v3.37 rejects the 2 GB image)
2. Edit `config.ini` (UTF-16 LE) — save without changing the encoding
   - `[Language]` `Selected=1` → `Selected=2` (English)
   - `RESET_AFTER_DOWNLOAD=TRUE` → `FALSE` (no reboot after writing)
3. The default list has **rk3588 Loader / SPINOR rows checked**. They are for another board: right-click → `Clear Items`, never Run them.

### 3. Loader mode

1. Turn the device off.
2. Open the bottom cover and connect the micro-USB port to the PC.
3. **Hold the reset button and press the power button.**
4. Release when RKDevTool shows **`Found One LOADER Device`**.

### 4. Backup

1. `Download Image` tab → **`Dev Partition`** → the partition table appears on the right (same as [the table below](#partition-table-plf02wh-firmware-424))
2. The stock loader only reads the first 32 MB (below LBA `0x10000`); beyond that `Export Image Fail`. So:
3. `Advanced Function` tab → **`Go Maskrom`** → `Reset Device Success`, bottom shows `Found One MASKROM Device`
4. `Boot:` `...` → [rk3399_loader_v1.30.130.bin](https://github.com/radxa/rkbin/blob/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin) (official Radxa) → **`Download`** → `Download Boot Success`
   - Goes to RAM only; nothing is written to eMMC.
   - **Only one loader can be loaded into RAM.** If another loader (v1.27 etc.) was loaded first, v1.30 fails with `Download Boot Fail` → power off and start again from Loader mode.
5. **`ReadCapability`** → check **`ReadLBA: Enable`**
6. For each partition put the LBA in `Start` and the size in `Count` → **`ExportImage`** → rename `Output\ExportImage.img` to the partition name. Dump everything except userdata (plus EFI_part `0x0`/`0x2000`).
7. Checked: boot/recovery `ANDROID!`, super `gDla` at `0x1000`, vbmeta `AVB0`, metadata/cache/backup ext4 signature

### 5. Build

The [original builder](https://github.com/kyseong00/toss-front-lineageos-builder) has the vendor/odm sizes of firmware 603/761 hard-coded, so on build 424 it stops with
`stock vendor size mismatch. Expected 220258304 bytes, got 219131904 bytes`.
Build 424's stock super holds `system, system_ext, vendor, product, odm`, with vendor `219131904` and odm `577536`.

`builder/` in this repository reads the sizes from the LP metadata of the stock super. LineageOS GSI and OpenGApps are downloaded from the links in [Files used](#files-used) (`-DownloadInputs`).

| | bytes |
|---|---:|
| group size | 2,143,289,344 |
| vendor (stock + fstab patch) | 219,131,904 |
| odm (stock) | 577,536 |
| **system (LineageOS GSI + GApps)** | **1,923,579,904** (= group − vendor − odm) |

```powershell
.\builder\Build-PLF02WH.ps1 -StockSuper .\work\backup\super.img -DownloadInputs -AcceptOpenGAppsPersonalUse
```

### 6. Flash super

RKDevTool v2.96 is 32-bit: choosing the 2 GB super image shows **`内存不足`** (out of memory) and Run stops with **`Creating image object failed`**.
→ The image was split into **eight 256 MB chunks** and each was written to its address.

1. Enter Loader mode (step 3)
2. List: row 1 `Loader` (**unchecked**, path = loader file) + row 2 one chunk (checked, Address from the table)
   - With no Loader row at all you get `Creating image object failed`. It is unchecked, so it is never written.
3. **Check `Write by Address`** → `Run` → `Download image OK` (18 s per chunk)
4. Repeat for all 8 chunks

| Chunk | File offset | Address (LBA) |
|---:|---:|---|
| 0 | 0 | `0x001E5000` |
| 1 | 256MB | `0x00265000` |
| 2 | 512MB | `0x002E5000` |
| 3 | 768MB | `0x00365000` |
| 4 | 1024MB | `0x003E5000` |
| 5 | 1280MB | `0x00465000` |
| 6 | 1536MB | `0x004E5000` |
| 7 | 1792MB | `0x00565000` |

Address = super start `0x1E5000` + chunk × `0x80000` (256 MB). Writing in stock Loader mode has no 32 MB limit.

### 7. Wipe userdata

With `RESET_AFTER_DOWNLOAD=FALSE` the device stays in Loader mode after flashing, so continue right away.

1. `Advanced Function` → `Start` = `0x005E5000`, `Count` = `0x0173AFC0` (userdata from Dev Partition)
2. **`EraseLBA`** → `Erasing sectors success`

### 8. Boot

Unplug/replug USB-C power: Toss logo → **LineageOS boot animation** → setup wizard. The first boot takes a few minutes.

---

## Differences from the original guide

| Original guide | What actually worked |
|---|---|
| Back up super with ExportImage in stock Loader mode | Stock loader reads only 32 MB → **MaskROM + v1.30.130 loader in RAM**, then back up |
| Builder with fixed 603/761 sizes | Build 424 differs and fails → **sizes computed from the stock super** |
| Run the 2 GB super image at once | Out of memory in v2.96 → **8 × 256 MB chunks, Write by Address** |
| Flash → reboot → re-enter Loader → EraseLBA | `RESET_AFTER_DOWNLOAD=FALSE` → **EraseLBA right away** |
| Check the device over ADB | Stock firmware answers every ADB command with `error: closed` → no ADB needed |

RKDevTool details (control IDs, `config.cfg` format): [docs/rkdevtool-notes.en.md](docs/rkdevtool-notes.en.md)

## Partition table (PLF02WH, firmware 424)

| Name | Start (LBA) | Sectors | Size |
|---|---:|---:|---:|
| security | `0x00002000` | `0x00002000` | 4 MiB |
| uboot | `0x00004000` | `0x00002000` | 4 MiB |
| trust | `0x00006000` | `0x00002000` | 4 MiB |
| misc | `0x00008000` | `0x00002000` | 4 MiB |
| dtbo | `0x0000A000` | `0x00002000` | 4 MiB |
| vbmeta | `0x0000C000` | `0x00000800` | 1 MiB |
| boot | `0x0000C800` | `0x00014000` | 40 MiB |
| recovery | `0x00020800` | `0x0003C000` | 120 MiB |
| backup | `0x0005C800` | `0x000C0000` | 384 MiB |
| cache | `0x0011C800` | `0x000C0000` | 384 MiB |
| metadata | `0x001DC800` | `0x00008000` | 16 MiB |
| baseparameter | `0x001E4800` | `0x00000800` | 1 MiB |
| **super** | `0x001E5000` | `0x00400000` | 2 GiB |
| userdata | `0x005E5000` | `0x0173AFC0` | ~11.6 GiB |

## After booting

- The time-zone screen in setup can take a while; it moves on.
- Play Store "not Play Protect certified": register the GSF ID at [google.com/android/uncertified](https://www.google.com/android/uncertified).
- ADB is not blocked on LineageOS (Developer options → USB debugging).
- Security patch level 2024-01; userdata encryption is off for GSI compatibility.

## Back to stock

Write the backed-up `super.img` the same way as step 6 (256 MB chunks, Write by Address) and wipe userdata. In the tool: `[7] restore stock`.

## Credits

- [SFF minor gallery guide](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606), [kyseong00/toss-front-lineageos-builder](https://github.com/kyseong00/toss-front-lineageos-builder) (MIT)
- [SUNMI minor gallery series](https://gall.dcinside.com/mgallery/board/view/?id=sunmitechnology&no=24), [StudentsView/toss-front-plf02wh-lineageos-guide](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide)
- [radxa/rkbin](https://github.com/radxa/rkbin) · [Andy Yan GSI](https://sourceforge.net/projects/andyyan-gsi/) · [OpenGApps](https://opengapps.org/)

## License

Scripts and docs are [MIT](LICENSE). `builder/` keeps the original builder's MIT ([builder/LICENSE](builder/LICENSE)). Downloaded tools, images and Google apps are under their own terms ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
