# Toss Front 1.5 gen (PLF02WH) → LineageOS 18.1 one-click toolkit

[한국어](README.md) | **English**

A Windows toolkit that installs **LineageOS 18.1 (Android 11) + Pico GApps** on the Toss Front 1.5th-generation payment terminal (SUNMI-made, Rockchip RK3399).
Run `Start.bat` and one menu takes you through **setup → backup → build → flash → userdata wipe**.

Every place where following the community guide got stuck (firmware differences, the 32 MB read limit, MaskROM USB enumeration, RKDevTool's 2 GB failure, …) is handled inside the tool. See [Problems hit and how they are solved](#problems-hit-and-how-they-are-solved).

> [!WARNING]
> - **PLF02WH (1.5 gen) only.** Do not use on gen 1 (PLF00WH) or gen 2. Check the model label on the bottom.
> - You can brick the device or lose data. **Use at your own risk.** The payment-terminal function is gone afterwards.
> - **Never publish** your backups, the stock firmware or the build output (it contains Google apps).

## Requirements

| Item | Details |
|---|---|
| Device | Toss Front 1.5 gen `PLF02WH` |
| PC | Windows 10/11 64-bit, **20 GB+ free**, internet |
| Cables | **Micro-USB data cable** (not charge-only), the device's USB-C power |
| Recommended | **USB 2.0 port or a USB hub** (MaskROM often fails on AMD USB 3 ports) |

Tools (RKDevTool, driver, loader, LineageOS, OpenGApps, …) are downloaded from their **official sources at run time and checked against pinned SHA-256 hashes**. This repository contains no binaries.

## Usage

1. Get this repository (`Code` → `Download ZIP`, extract to a **short ASCII path**, e.g. `C:\toss`).
2. Double-click `Start.bat` → **`[1] Full automatic run`** (`Start.bat 3` runs a single menu item directly).
3. Only three things are manual:
   - Click `Install Driver` in the driver installer (first time only)
   - **Enter Loader mode** (twice: before backup and before flashing)
   - Type the confirmation words: `YES` (Google apps personal-use terms), `FLASH`, `ERASE`
4. Unplug/replug power to boot. Toss logo → **LineageOS boot animation** means success.

The menu text is in Korean; the numbers are: `1` full run, `2` setup, `3` backup, `4` build, `5` flash, `6` wipe userdata, `7` restore stock, `0` exit.

### Entering Loader mode

1. Unplug USB-C power.
2. Open the bottom cover and **connect the micro-USB port to the PC**.
3. **Hold the reset button** while plugging USB-C power back in; release after **5–10 s**. (Do not press the power button.)
4. Screen stays black = success. Toss logo = failed, start over.

> Devices that received the latest OTA may block this method. They need MaskROM via shorting the `BOOT`–`VCC_1V8` pads and a stock downgrade (see the [SUNMI gallery guide](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide)). This toolkit assumes Loader mode works.

## What each menu item does

| Menu | Action | Writes to device |
|---|---|---|
| `[2] Setup` | Download RKDevTool v2.96, driver and RK3399 loader (hash-checked); switch RKDevTool to English; **disable auto-reboot after download**; install the driver | none |
| `[3] Backup` | Read the partition table in Loader → **Go Maskrom** → **load the v1.30.130 loader into RAM** → require `ReadLBA: Enable` → dump every partition except userdata → signature / 0xCC checks + SHA-256 list | none (RAM only) |
| `[4] Build` | **Compute the layout from the LP metadata of the stock `super.img`** → build the LineageOS GSI + Pico GApps super image → re-verify | none (PC only) |
| `[5] Flash` | Look up super in the partition table → split the image into **256 MB chunks** → write each with **Write by Address** | **super only** |
| `[6] Wipe userdata` | `EraseLBA` over the userdata range read from the device (prevents boot loops) | userdata |
| `[7] Restore stock` | Write the backed-up `super.img` (hash-checked) the same way, then wipe userdata | super, userdata |

Output: `work\backup\` (stock backup, `partitions.txt`, `SHA256SUMS.txt`), `builder\output\` (built image), `work\toolkit.log` (full log)

## Problems hit and how they are solved

Encountered while following the original guide ([SFF gallery guide](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606) + [builder](https://github.com/kyseong00/toss-front-lineageos-builder)) on a real device with stock firmware build 424.

| # | Symptom | Cause | How the toolkit handles it |
|---|---|---|---|
| 1 | After allowing USB debugging, `adb shell`, `pull`, `reboot` all return `error: closed` | SUNMI stock firmware blocks ADB services | Does not rely on ADB; Loader mode via the button |
| 2 | Builder fails: `stock vendor size mismatch. Expected 220258304, got 219131904` | Firmware **build 424** (2023-11) has a different super layout than 603/761 (separate system_ext/product, different vendor/odm sizes); the builder hard-coded sizes | **Reads the LP metadata of the stock super and computes vendor/odm/system sizes** (works for any build) |
| 3 | `Export Image Fail` on boot/recovery/super during backup | The stock loader **only allows reads below 32 MB (LBA 0x10000)** (`ReadCapability` → `ReadLBA: Disable`) | **Go Maskrom → load Radxa's official `rk3399_loader_v1.30.130.bin` into RAM only** → `ReadLBA: Enable`. (Radxa's v1.27.126 loader still reported Disable) |
| 4 | Reports of backups filled with `0xCC` instead of data | Default loader read issue | Every dump is **signature- and 0xCC-sampled** before it is kept; retried on failure |
| 5 | After Go Maskrom: `No Devices Found`, Windows device **code 10** / `Device Descriptor Request Failed` | **RK3399 MaskROM fails to enumerate on AMD USB 3.x ports** | Detected; tells you to **move to a USB 2.0 port/hub and restart from Loader mode** |
| 6 | Replugging the cable while in MaskROM never works | MaskROM only enumerates once, right after entering it | Tells you to cut power and start from Loader mode |
| 7 | RKDevTool's default list has **rk3588 Loader / SPINOR** rows checked | Radxa's bundled `config.cfg` (for a different board) | Running it could write a foreign bootloader → **original kept aside, list regenerated every time** |
| 8 | Selecting the 2 GB super image shows `内存不足` (out of memory); Run gives `Creating image object failed` | RKDevTool v2.96 is **32-bit** and cannot load a 2 GB file. (Trimming the empty tail and making the exe Large-Address-Aware both failed) | **Split the image into 256 MB chunks and write each to its exact LBA with Write by Address** (~18 s per chunk) |
| 9 | Even a single-chunk list fails with `Creating image object failed` | A list with **no Loader row at all** cannot create the image object | Always put an **unchecked Loader row** first (unchecked, so it is never written) |
| 10 | Device reboots after every write | `RESET_AFTER_DOWNLOAD=TRUE` in `config.ini` | `[2] Setup` sets it to `FALSE` (flash → wipe continue without re-entering Loader) |
| 11 | `failed to erase sectors` when wiping userdata | Attempted after the device rebooted | Avoided by #10; otherwise you are told to re-enter Loader mode |
| 12 | RKDevTool v3.37 rejects the 2 GB image: `Image is larger than partition size` | Tool bug | v2.96 is pinned |
| 13 | Copying someone else's userdata address is risky | May differ per device | The wipe range is **always read from the connected device** and checked (last partition, no overlap with super) |

How RKDevTool is driven (control IDs, `config.cfg` format, …): [docs/rkdevtool-notes.en.md](docs/rkdevtool-notes.en.md).

## Partition table (PLF02WH, firmware 424)

`[3] Backup` saves your own table to `work\backup\partitions.txt`. The values below are for reference only; the toolkit always uses the values read from the device.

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

Stock super (build 424): `system 1194MB, system_ext 344MB, vendor 209MB, product 170MB, odm 0.6MB`
Built super: `system 1834MB (LineageOS GSI + GApps), vendor 209MB (fstab patched), odm 0.6MB`

## After booting

- The first boot takes a few minutes. Setup may **sit on the time-zone screen** for a while; it moves on.
- Unlike stock, ADB is not blocked on LineageOS (enable USB debugging in developer options).
- **Play Store "device is not Play Protect certified"**: register the device's GSF ID at [google.com/android/uncertified](https://www.google.com/android/uncertified). It can take a while to apply.
- Apps that check Play Integrity (Toss, some banking apps) may not work.
- Security patches stop at the LineageOS GSI's 2024-01 level and userdata encryption is off for GSI compatibility. Kiosk / dashboard / home-display use is recommended.

## Android 12 or newer?

super is 2 GB, leaving ~1.8 GB for system. LineageOS 19–21 + GApps barely fit, and vendor/kernel are Android 11. This toolkit only covers the verified 18.1. With a stock backup you can always go back with `[7] Restore stock`.

## Troubleshooting

- **Stuck on the boot animation for 10+ min**: do not flash other partitions; use `[7] Restore stock`.
- **Cannot enter Loader mode**: data cable? held the button 5–10 s? OTA-updated devices: see the warning above.
- **Error during backup/flash**: just run the same menu again. Backup skips partitions it already has; flash rewrites from the start.
- Everything is logged to `work\toolkit.log`. Attach it to issues (check for personal data first).

## Verification status

- Real device: Toss Front 1.5 gen PLF02WH, stock firmware **build 424** → LineageOS 18.1 boots (2026-12-10).
  The steps that solved problems 1–13 on that device are what this toolkit automates.
- The toolkit itself: PC-side parts (downloads/hashes, RKDevTool setup and list generation, LP metadata parsing, builder auto-layout, chunk split/reassembly hash) were run and verified. The device-side automation (backup/flash/wipe) is new in this first public version; please report issues.
- Builds 603/761 were reported working by the original builder's author. The auto-layout calculation reproduces that builder's hard-coded values for them (vendor 220258304, odm 585728 → system 1922445312).

## Layout

```text
Start.bat                menu launcher
scripts/
  Main.ps1               menu / full run
  Common.ps1             paths, downloads + hashes, RKDevTool automation, partition table
  Setup.ps1              [2] setup
  Backup.ps1             [3] backup
  Build.ps1              [4] build → calls builder/
  Flash.ps1              [5] flash (chunked writes)
  Erase.ps1              [6] wipe userdata
  Restore.ps1            [7] restore stock
builder/                 based on kyseong00/toss-front-lineageos-builder (MIT), auto-layout added
docs/                    RKDevTool v2.96 automation notes
work/                    (created at run time, git-ignored) tools, backups, logs
```

## Credits

- Original guide and builder: [SFF gallery guide](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606), [kyseong00/toss-front-lineageos-builder](https://github.com/kyseong00/toss-front-lineageos-builder) (MIT)
- MaskROM / loader backup method: [SUNMI gallery series](https://gall.dcinside.com/mgallery/board/view/?id=sunmitechnology&no=24), [StudentsView/toss-front-plf02wh-lineageos-guide](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide)
- Loader: [radxa/rkbin](https://github.com/radxa/rkbin) · LineageOS GSI: [Andy Yan](https://sourceforge.net/projects/andyyan-gsi/) · [OpenGApps](https://opengapps.org/)

## License

Scripts and docs in this repository are [MIT](LICENSE). `builder/` keeps the original builder's MIT license ([builder/LICENSE](builder/LICENSE)).
Downloaded tools, images, Google apps, stock firmware and generated images are under their own terms ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
