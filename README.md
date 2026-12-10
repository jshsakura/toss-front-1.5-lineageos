# 토스 프론트 1.5세대 (PLF02WH) → LineageOS 18.1

🇰🇷 **한국어** | 🇺🇸 [English](README.en.md)

토스 프론트 1.5세대에 **LineageOS 18.1 (안드로이드 11) + Pico GApps**를 올린 절차와, 그 절차를 그대로 자동화한 Windows 도구입니다.

- 성공 기기: 토스 프론트 1.5세대 `PLF02WH`, 순정 펌웨어 **빌드 424**
- 결과: 토스 로고 → LineageOS 부팅 애니메이션 → 초기 설정 → 정상 사용

> [!WARNING]
> **PLF02WH(1.5세대) 전용**입니다. 1세대(PLF00WH), 2세대에는 쓰지 마세요. 결제 단말 기능은 사라지고, 결과는 사용자 책임입니다.

## 준비물

- 토스 프론트 1.5세대 `PLF02WH` (하판 라벨 확인)
- Windows 10/11 64비트 PC, 여유 공간 20GB 이상
- 마이크로 5핀 **데이터** 케이블, 기기용 C타입 전원

## 필요한 파일

**도구를 쓰면 아래 파일을 전부 자동으로 받습니다** (SHA-256 확인). 수동으로 할 때만 직접 받으세요.

| 파일 | 용도 | 받는 곳 |
|---|---|---|
| RKDevTool v2.96 | 백업·굽기 | [RKDevTool_Release_v2.96_zh.zip](https://dl.radxa.com/tools/windows/RKDevTool_Release_v2.96_zh.zip) (Radxa) |
| Rockchip 드라이버 v5.14 | PC가 기기를 인식 | [DriverAssitant_v5.14.zip](https://dl.radxa.com/tools/windows/DriverAssitant_v5.14.zip) (Radxa) |
| RK3399 로더 v1.30.130 | 백업용 (RAM 적재) | [rk3399_loader_v1.30.130.bin](https://github.com/radxa/rkbin/raw/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin) (Radxa rkbin) |
| LineageOS 18.1 GSI | 안드로이드 본체 | [lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz](https://sourceforge.net/projects/andyyan-gsi/files/lineage-18.x/lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz/download) (Andy Yan) |
| OpenGApps 11.0 Pico | Play 스토어 등 구글 앱 | [open_gapps-arm64-11.0-pico-20220503.zip](https://sourceforge.net/projects/opengapps/files/arm64/20220503/open_gapps-arm64-11.0-pico-20220503.zip/download) |
| lpmake / lpunpack | super 이미지 풀기·만들기 | [lpunpack_and_lpmake_cmake 220922](https://github.com/thka2016/lpunpack_and_lpmake_cmake/releases/tag/220922) |
| Cygwin (e2fsprogs, xz, lzip) | 이미지 편집 | [cygwin.com](https://cygwin.com/) (빌더가 프로젝트 폴더 안에 설치) |

## 한 방에 하기 (도구)

1. 이 저장소 받기: 위의 `Code` → `Download ZIP` → 짧은 영문 경로에 압축 해제 (예: `C:\toss`)
2. **`Start.bat` 실행 → `1` 입력 (전체 자동 진행)**
3. 이후 자동으로: 파일 다운로드 → 드라이버 설치 → 백업 → 빌드 → 굽기 → userdata 삭제
4. 사람이 할 것은 이것뿐입니다
   - 드라이버 설치 창에서 `Install Driver` 클릭 (처음 한 번)
   - Loader 모드 진입 2번 (백업 전, 굽기 전) — 화면에 방법이 나옵니다
   - 확인 문구 입력: `YES`(구글 앱 개인 사용 동의), `FLASH`(굽기), `ERASE`(userdata 삭제)
5. 끝나면 전원을 뽑았다 꽂아 부팅

| 메뉴 | 내용 |
|---|---|
| `[2] 준비` | RKDevTool v2.96·드라이버·로더 다운로드(SHA-256 확인), 영어 화면, 쓰기 후 자동 재부팅 끄기, 드라이버 설치 |
| `[3] 백업` | 파티션 표 읽기 → Go Maskrom → v1.30.130 로더 RAM 적재 → userdata 제외 전체 백업 |
| `[4] 빌드` | 순정 super를 읽어 레이아웃 계산 → LineageOS super 이미지 생성 |
| `[5] 굽기` | super에 256MB 조각으로 주소 지정 쓰기 |
| `[6] userdata 삭제` | 기기에서 읽은 userdata 범위 EraseLBA |
| `[7] 순정 복구` | 백업 super 다시 쓰기 + userdata 삭제 |

`Start.bat 3`처럼 번호를 주면 해당 메뉴만 실행합니다. 백업은 `work\backup\`, 빌드 결과는 `builder\output\`, 기록은 `work\toolkit.log`에 남습니다.

---

## 실제로 성공한 절차 (수동)

도구가 하는 일을 손으로 하면 아래와 같습니다. 이 순서 그대로 성공했습니다.

### 1. 드라이버 설치

1. [DriverAssitant_v5.14.zip](https://dl.radxa.com/tools/windows/DriverAssitant_v5.14.zip) 압축 해제
2. `DriverInstall.exe` 실행 → 관리자 확인 "예" → **`Install Driver`**
3. 설치 확인: `pnputil /enum-drivers`에 `rockusb.inf`(Fuzhou Rockchip, 5.14) 표시

### 2. RKDevTool v2.96 준비

1. [RKDevTool_Release_v2.96_zh.zip](https://dl.radxa.com/tools/windows/RKDevTool_Release_v2.96_zh.zip) 압축 해제 (**v2.96** 사용. v3.37은 2GB 이미지를 거부)
2. `config.ini`(UTF-16 LE) 수정 — 인코딩을 바꾸지 않고 저장
   - `[Language]`의 `Selected=1` → `Selected=2` (영어)
   - `RESET_AFTER_DOWNLOAD=TRUE` → `FALSE` (쓰기 후 재부팅 안 함)
3. 첫 화면 목록에 **rk3588 Loader / SPINOR 줄이 체크돼 있습니다.** 다른 보드용이니 우클릭 → `Clear Items`로 지우고, 절대 그대로 Run 하지 않습니다.

### 3. Loader 모드 진입

1. 기기 전원을 끕니다.
2. 하판 뚜껑을 열고 5핀(마이크로 USB)을 PC에 연결합니다.
3. **초기화 버튼을 누른 채로 전원 버튼을 누릅니다.**
4. RKDevTool 하단에 **`Found One LOADER Device`** 가 뜨면 버튼을 뗍니다.

### 4. 백업

1. `Download Image` 탭 → **`Dev Partition`** → 오른쪽에 파티션 표 표시 (아래 [파티션 표](#파티션-표-plf02wh-펌웨어-424)와 동일)
2. 순정 Loader로는 앞 32MB(LBA `0x10000` 미만)만 읽힙니다. 그 이상은 `Export Image Fail`. 그래서:
3. `Advanced Function` 탭 → **`Go Maskrom`** → `Reset Device Success`, 하단 `Found One MASKROM Device`
4. `Boot:` 옆 `...` → [rk3399_loader_v1.30.130.bin](https://github.com/radxa/rkbin/blob/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin) (Radxa 공식) 선택 → **`Download`** → `Download Boot Success`
   - RAM에만 올라가고 eMMC에는 쓰지 않습니다.
   - **RAM에는 로더를 한 번만 올릴 수 있습니다.** 다른 로더(v1.27 등)를 먼저 올렸다면 v1.30이 `Download Boot Fail` → 전원 끄고 Loader부터 다시.
5. **`ReadCapability`** → **`ReadLBA: Enable`** 확인
6. 파티션마다 `Start`에 LBA, `Count`에 Size 입력 → **`ExportImage`** → `Output\ExportImage.img`를 파티션 이름으로 바꿔 보관. userdata를 뺀 전부(EFI_part `0x0`/`0x2000` 포함)를 받습니다.
7. 확인한 내용: boot/recovery `ANDROID!`, super `0x1000`에 `gDla`, vbmeta `AVB0`, metadata/cache/backup ext4 서명

### 5. 빌드

[원본 빌더](https://github.com/kyseong00/toss-front-lineageos-builder)는 펌웨어 603/761의 vendor/odm 크기가 박혀 있어 빌드 424에서
`stock vendor size mismatch. Expected 220258304 bytes, got 219131904 bytes`로 멈춥니다.
빌드 424의 순정 super는 `system, system_ext, vendor, product, odm` 구성이고 vendor `219131904`, odm `577536`입니다.

이 저장소의 `builder/`는 순정 super의 LP 메타데이터에서 크기를 읽어 계산합니다. LineageOS GSI와 OpenGApps는 [필요한 파일](#필요한-파일)의 링크에서 자동으로 받습니다(`-DownloadInputs`).

| | 값 |
|---|---:|
| 그룹 크기 | 2,143,289,344 |
| vendor (순정 그대로 + fstab 패치) | 219,131,904 |
| odm (순정 그대로) | 577,536 |
| **system (LineageOS GSI + GApps)** | **1,923,579,904** (= 그룹 − vendor − odm) |

```powershell
.\builder\Build-PLF02WH.ps1 -StockSuper .\work\backup\super.img -DownloadInputs -AcceptOpenGAppsPersonalUse
```

### 6. super 굽기

RKDevTool v2.96은 32비트라서 2GB super 이미지를 고르면 **`内存不足`**(메모리 부족)이 뜨고, Run 하면 **`Creating image object failed`** 로 멈춥니다.
→ 이미지를 **256MB 조각 8개**로 나눠 주소를 지정해 하나씩 썼습니다.

1. Loader 모드 진입 (3번)
2. 목록 구성: 1번 줄 `Loader`(**체크 해제**, 경로는 로더 파일) + 2번 줄 조각 1개(체크, Address = 아래 표)
   - Loader 줄이 아예 없으면 `Creating image object failed`가 납니다. 체크를 안 했으므로 기기에 쓰이지 않습니다.
3. **`Write by Address` 체크** → `Run` → `Download image OK` (조각당 18초)
4. 8개 조각 모두 반복

| 조각 | 파일 오프셋 | Address (LBA) |
|---:|---:|---|
| 0 | 0 | `0x001E5000` |
| 1 | 256MB | `0x00265000` |
| 2 | 512MB | `0x002E5000` |
| 3 | 768MB | `0x00365000` |
| 4 | 1024MB | `0x003E5000` |
| 5 | 1280MB | `0x00465000` |
| 6 | 1536MB | `0x004E5000` |
| 7 | 1792MB | `0x00565000` |

Address = super 시작 `0x1E5000` + 조각번호 × `0x80000`(256MB). 순정 Loader 모드에서 쓰기는 32MB 제한 없이 됩니다.

### 7. userdata 삭제

`RESET_AFTER_DOWNLOAD=FALSE`라 굽기 후에도 Loader 상태가 유지되므로 바로 이어서 합니다.

1. `Advanced Function` → `Start` = `0x005E5000`, `Count` = `0x0173AFC0` (Dev Partition의 userdata 값)
2. **`EraseLBA`** → `Erasing sectors success`

### 8. 부팅

C타입 전원을 뽑았다 꽂으면 토스 로고 → **LineageOS 부팅 애니메이션** → 초기 설정. 첫 부팅은 몇 분 걸립니다.

---

## 원본 가이드와 달라진 점

| 원본 가이드 | 실제로 된 방법 |
|---|---|
| 순정 Loader에서 ExportImage로 super 백업 | 순정 Loader는 32MB까지만 읽음 → **MaskROM + v1.30.130 로더 RAM 적재** 후 백업 |
| 빌더가 펌웨어 603/761 크기 고정 | 빌드 424는 크기가 달라 실패 → **순정 super에서 크기 계산** |
| super 이미지(2GB)를 한 번에 Run | v2.96에서 메모리 부족 → **256MB 조각 × 8, Write by Address** |
| 굽기 후 재부팅 → Loader 재진입 → EraseLBA | `RESET_AFTER_DOWNLOAD=FALSE`로 **재진입 없이 바로 EraseLBA** |
| ADB로 기기 확인 | 순정 펌웨어는 ADB 명령이 전부 `error: closed` → ADB 없이 진행 |

RKDevTool 조작 상세(컨트롤 ID, `config.cfg` 형식): [docs/rkdevtool-notes.md](docs/rkdevtool-notes.md)

## 파티션 표 (PLF02WH, 펌웨어 424)

| 이름 | 시작(LBA) | 크기(섹터) | 크기 |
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
| userdata | `0x005E5000` | `0x0173AFC0` | 약 11.6 GiB |

## 부팅 후

- 초기 설정의 시간대 화면에서 오래 걸릴 수 있습니다. 기다리면 넘어갑니다.
- Play 스토어 "인증되지 않은 기기"는 [google.com/android/uncertified](https://www.google.com/android/uncertified)에 GSF ID를 등록합니다.
- LineageOS에서는 ADB가 막혀 있지 않습니다 (개발자 옵션 → USB 디버깅).
- 보안 패치는 2024-01 기준, GSI 호환을 위해 userdata 암호화는 꺼져 있습니다.

## 순정으로 되돌리기

백업한 `super.img`를 6번과 같은 방식(256MB 조각, Write by Address)으로 다시 쓰고 userdata를 지웁니다. 도구에서는 `[7] 순정 복구`.

## 크레딧

- [SFF 마이너 갤러리 가이드](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606), [kyseong00/toss-front-lineageos-builder](https://github.com/kyseong00/toss-front-lineageos-builder) (MIT)
- [SUNMI 마이너 갤러리 시리즈](https://gall.dcinside.com/mgallery/board/view/?id=sunmitechnology&no=24), [StudentsView/toss-front-plf02wh-lineageos-guide](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide)
- [radxa/rkbin](https://github.com/radxa/rkbin) · [Andy Yan GSI](https://sourceforge.net/projects/andyyan-gsi/) · [OpenGApps](https://opengapps.org/)

## 라이선스

스크립트와 문서는 [MIT](LICENSE). `builder/`는 원본 빌더의 MIT([builder/LICENSE](builder/LICENSE)). 다운로드되는 도구·이미지·구글 앱에는 각자의 조건이 적용됩니다([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
