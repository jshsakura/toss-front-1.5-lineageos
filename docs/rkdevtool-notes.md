# RKDevTool v2.96 자동화 메모

🇰🇷 **한국어** | 🇺🇸 [English](rkdevtool-notes.en.md)

이 도구는 RKDevTool v2.96 창을 Win32 메시지로 조작합니다. 마우스 좌표를 쓰지 않으므로 창 위치·DPI와 무관합니다.
다른 버전(특히 v3.x)은 컨트롤 ID와 동작이 다릅니다.

## 컨트롤 ID

| ID | 종류 | 이름 | 탭 |
|---:|---|---|---|
| 1004 | Static | 하단 상태 (`Found One LOADER Device` 등) | 공통 |
| 1003 | ListBox | 오른쪽 로그 | 공통 |
| 1006 | Button | Run | Download Image |
| 1052 | Button | Dev  Partition (공백 2칸) | Download Image |
| 1062 | CheckBox | Write by Address | Download Image |
| 1025 | Edit | Boot: 경로 | Advanced Function |
| 1027 | Button | Download (로더를 RAM에 적재) | Advanced Function |
| 1032 | Button | TestDevice | Advanced Function |
| 1033 | Button | ExportImage | Advanced Function |
| 1035 / 1039 | Edit | Start / Count (LBA, 16진수) | Advanced Function |
| 1050 | Button | Go Maskrom | Advanced Function |
| 1051 | Button | ReadCapability | Advanced Function |
| 1054 | Button | EraseLBA | Advanced Function |

- 버튼은 숨겨진 탭에 있어도 부모 대화상자에 `WM_COMMAND(id, BN_CLICKED)`를 보내면 동작합니다.
- Edit 값은 `WM_SETTEXT`로 넣고 `WM_GETTEXT`로 다시 읽어 확인합니다. (`GetWindowText`는 다른 프로세스의 Edit 내용을 못 읽음)
- 로그는 **동작마다 지워지고 새로 쓰입니다.** "이전 줄 수 이후"로 판단하면 안 됩니다.
- 목록(`CVirtualGridCtrl`)은 직접 조작하지 않고 `config.cfg`를 만들어 RKDevTool을 다시 띄웁니다.

## config.cfg 형식

리틀엔디언, 문자열은 UTF-16LE.

```text
헤더 (0x1D 바이트)
  0x00  "CFG\0"
  0x04  u16  0x001D
  0x06  SYSTEMTIME (u16 x 8)
  0x16  u8   항목 수            ← 실제 항목 수와 다르면 RKDevTool이 바로 죽음
  0x17  u32  항목 시작 위치 (0x1D)
  0x1B  u16  항목 크기 (0x262)
항목 (0x262 바이트씩)
  +0x000 u16   0x0262
  +0x002 이름  0x50 바이트
  +0x052 경로  0x208 바이트 (MAX_PATH)
  +0x25A u32   주소 (LBA)
  +0x25E u32   체크 (1/0)
```

- 경로에 2GB급 파일이 있으면 시작할 때 `内存不足`가 뜨고 목록이 그려지지 않습니다.
- 이름이 `Loader`인 줄은 부트로더 항목으로 취급됩니다(초록색). 목록에 Loader 줄이 아예 없으면 Run 때 `Creating image object failed`.
- Storage 열은 cfg에 저장되지 않습니다.

## config.ini

UTF-16LE(BOM). 다른 인코딩으로 저장하면 `Loading config file failed!`.

- `[Language] Selected=2` → 영어 화면
- `RESET_AFTER_DOWNLOAD=FALSE` → Run 후 기기 재부팅 안 함

## 모드별로 되는 것

| 상태 | 읽기 (ExportImage) | 쓰기 (Run, Write by Address) | Dev Partition |
|---|---|---|---|
| 순정 Loader (초기화 버튼) | **LBA 0x10000(32MB) 미만만** | 전 영역 OK | OK |
| MaskROM + Radxa v1.27.126 로더 | 32MB 미만만 (ReadLBA Disable) | 시험 안 함 | - |
| MaskROM + Radxa **v1.30.130** 로더 | **전 영역 OK** (ReadLBA Enable) | 시험 안 함 | - |

- `ReadCapability` 출력: 순정 Loader `15 00 ...` / v1.27 로더 `27 00 ...` / v1.30 로더 `3F 06 ...`
- 로더 Download는 RAM 적재라 eMMC는 바뀌지 않습니다. 이미 로더가 올라간 상태에서 다른 로더를 다시 올리면 `Download Boot Fail` → 전원부터 다시.

## USB 장치 ID

| 상태 | 장치 |
|---|---|
| 순정 일반 부팅 (ADB) | `VID_2207&PID_0006` (시리얼 있음) |
| Loader | `VID_2207&PID_330C` (시리얼 있음) |
| MaskROM | `VID_2207&PID_330C` (시리얼 없음) |
| MaskROM 열거 실패 | 코드 10 (`0xC00000B5` 시간 초과) 또는 `VID_0000&PID_0002` (장치 설명자 요청 실패) |
