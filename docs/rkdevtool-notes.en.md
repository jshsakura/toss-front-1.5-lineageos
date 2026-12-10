# RKDevTool v2.96 automation notes

🇰🇷 [한국어](rkdevtool-notes.md) | 🇺🇸 **English**

The toolkit drives the RKDevTool v2.96 window with Win32 messages. No mouse coordinates are used, so window position and DPI do not matter.
Other versions (especially v3.x) have different control IDs and behaviour.

## Control IDs

| ID | Type | Name | Tab |
|---:|---|---|---|
| 1004 | Static | bottom status (`Found One LOADER Device`, …) | common |
| 1003 | ListBox | log on the right | common |
| 1006 | Button | Run | Download Image |
| 1052 | Button | Dev  Partition (two spaces) | Download Image |
| 1062 | CheckBox | Write by Address | Download Image |
| 1025 | Edit | Boot: path | Advanced Function |
| 1027 | Button | Download (loads the loader into RAM) | Advanced Function |
| 1032 | Button | TestDevice | Advanced Function |
| 1033 | Button | ExportImage | Advanced Function |
| 1035 / 1039 | Edit | Start / Count (LBA, hex) | Advanced Function |
| 1050 | Button | Go Maskrom | Advanced Function |
| 1051 | Button | ReadCapability | Advanced Function |
| 1054 | Button | EraseLBA | Advanced Function |

- Buttons work even on hidden tabs: send `WM_COMMAND(id, BN_CLICKED)` to their parent dialog.
- Edits are set with `WM_SETTEXT` and read back with `WM_GETTEXT` (`GetWindowText` cannot read another process's edit text).
- The log is **cleared and rewritten for every action**; never compare against an earlier line count.
- The list (`CVirtualGridCtrl`) is never touched directly; the toolkit writes `config.cfg` and restarts RKDevTool.

## config.cfg format

Little-endian, strings are UTF-16LE.

```text
header (0x1D bytes)
  0x00  "CFG\0"
  0x04  u16  0x001D
  0x06  SYSTEMTIME (u16 x 8)
  0x16  u8   item count          ← RKDevTool crashes if this differs from the real count
  0x17  u32  offset of items (0x1D)
  0x1B  u16  item size (0x262)
item (0x262 bytes each)
  +0x000 u16   0x0262
  +0x002 name  0x50 bytes
  +0x052 path  0x208 bytes (MAX_PATH)
  +0x25A u32   address (LBA)
  +0x25E u32   checked (1/0)
```

- A 2 GB-class file in a path makes RKDevTool show `内存不足` at start-up and the list is not drawn.
- A row named `Loader` is treated as the bootloader item (green). With no Loader row at all, Run fails with `Creating image object failed`.
- The Storage column is not stored in the cfg.

## config.ini

UTF-16LE with BOM. Saving it in another encoding gives `Loading config file failed!`.

- `[Language] Selected=2` → English UI
- `RESET_AFTER_DOWNLOAD=FALSE` → no device reboot after Run

## What works in which mode

| State | Read (ExportImage) | Write (Run, Write by Address) | Dev Partition |
|---|---|---|---|
| stock Loader (reset button) | **only below LBA 0x10000 (32 MB)** | whole device OK | OK |
| MaskROM + Radxa v1.27.126 loader | below 32 MB only (ReadLBA Disable) | not tested | - |
| MaskROM + Radxa **v1.30.130** loader | **whole device OK** (ReadLBA Enable) | not tested | - |

- `ReadCapability` output: stock Loader `15 00 …` / v1.27 `27 00 …` / v1.30 `3F 06 …`
- Loader Download only goes to RAM; eMMC is unchanged. Loading a second loader on top of one already running gives `Download Boot Fail` → power-cycle first.

## USB device IDs

| State | Device |
|---|---|
| stock normal boot (ADB) | `VID_2207&PID_0006` (with serial) |
| Loader | `VID_2207&PID_330C` (with serial) |
| MaskROM | `VID_2207&PID_330C` (no serial) |
| MaskROM enumeration failure | code 10 (`0xC00000B5` timeout) or `VID_0000&PID_0002` (Device Descriptor Request Failed) |
