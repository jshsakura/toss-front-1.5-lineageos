# 토스 프론트 1.5세대 (PLF02WH) → LineageOS 18.1 원클릭 도구

**한국어** | [English](README.en.md)

토스 프론트 1.5세대 결제 단말에 **LineageOS 18.1 (안드로이드 11) + Pico GApps**를 올리는 Windows용 도구입니다.
`Start.bat`을 실행하면 **준비 → 백업 → 빌드 → 굽기 → userdata 삭제**까지 메뉴 하나로 진행합니다.

커뮤니티 가이드를 그대로 따라 하다 막혔던 지점(펌웨어 버전 차이, 32MB 읽기 제한, MaskROM USB 인식, RKDevTool 2GB 오류 등)을 전부 도구 안에서 해결했습니다. 자세한 내용은 [막혔던 지점과 해결](#막혔던-지점과-해결)을 보세요.

> [!WARNING]
> - **PLF02WH(1.5세대) 전용**입니다. 1세대(PLF00WH), 2세대에는 쓰지 마세요. 하판 라벨에서 모델명을 확인하세요.
> - 기기를 벽돌로 만들거나 데이터를 잃을 수 있습니다. **모든 결과는 사용자 책임**입니다. 결제 단말 기능은 사라집니다.
> - 백업 파일·순정 펌웨어·빌드 결과(구글 앱 포함)는 **절대 공개/배포하지 마세요.**

## 준비물

| 항목 | 내용 |
|---|---|
| 기기 | 토스 프론트 1.5세대 `PLF02WH` |
| PC | Windows 10/11 64비트, 여유 공간 **20GB 이상**, 인터넷 |
| 케이블 | **마이크로 5핀 데이터 케이블**(충전 전용 X), 기기용 C타입 전원 |
| 권장 | **USB 2.0 포트 또는 USB 허브** (AMD PC의 USB 3 포트에서는 MaskROM 인식이 잘 안 됨) |

도구(RKDevTool, 드라이버, 로더, LineageOS, OpenGApps 등)는 실행할 때 **공식 배포처에서 받아 SHA-256으로 검증**합니다. 이 저장소에는 바이너리가 없습니다.

## 사용법

1. 이 저장소를 받습니다. (`Code` → `Download ZIP` 후 압축 해제, **경로는 짧은 영문 폴더 권장** 예: `C:\toss`)
2. `Start.bat` 더블클릭 → **`[1] 전체 자동 진행`** (`Start.bat 3`처럼 번호를 주면 그 메뉴만 바로 실행)
3. 화면 안내에 따라 아래 세 가지만 손으로 하면 됩니다.
   - 드라이버 설치 창에서 `Install Driver` (처음 한 번)
   - **Loader 모드 진입** (두 번: 백업 전, 굽기 전)
   - 확인 문구 입력: `YES`(구글 앱 개인 사용 동의), `FLASH`(굽기), `ERASE`(userdata 삭제)
4. 끝나면 전원을 뽑았다 꽂아 부팅합니다. 토스 로고 → **LineageOS 로고**가 나오면 성공입니다.

### Loader 모드 들어가는 법

1. C타입 전원을 뽑습니다.
2. 하판 뚜껑을 열고 **5핀(마이크로 USB)을 PC에 연결**합니다.
3. **초기화 버튼을 누른 채로** C타입 전원을 꽂고, **5~10초 뒤** 버튼을 뗍니다. (전원 버튼은 누르지 않음)
4. 화면이 까맣게 유지되면 성공, 토스 로고가 뜨면 실패 → 1번부터 다시.

> 자동 업데이트(OTA)를 받은 기기는 이 방법으로 Loader 진입이 막혀 있을 수 있습니다. 이 경우 `BOOT`–`VCC_1V8` 패드 쇼트로 MaskROM에 들어가 순정 다운그레이드가 필요합니다 ([SUNMI 갤 가이드](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide) 참고). 이 도구는 Loader 진입이 되는 기기를 기준으로 합니다.

## 메뉴별 동작

| 메뉴 | 하는 일 | 기기에 쓰기 |
|---|---|---|
| `[2] 준비` | RKDevTool v2.96·드라이버·RK3399 로더 다운로드(해시 검증), RKDevTool 영어 전환, **쓰기 후 자동 재부팅 끄기**, 드라이버 설치 | 없음 |
| `[3] 백업` | Loader에서 파티션 표 읽기 → **Go Maskrom** → **v1.30.130 로더를 RAM에 적재** → `ReadLBA: Enable` 확인 → userdata 빼고 전체 백업 → 시그니처/0xCC 검사 + SHA-256 기록 | 없음 (RAM 적재만) |
| `[4] 빌드` | 백업한 순정 `super.img`의 **LP 메타데이터를 읽어 레이아웃 자동 계산** → LineageOS GSI + Pico GApps super 이미지 생성 → 결과 재검증 | 없음 (PC 작업) |
| `[5] 굽기` | 파티션 표로 super 위치 확인 → 이미지를 **256MB 조각**으로 나눠 **Write by Address**로 하나씩 쓰기 | **super만** |
| `[6] userdata 삭제` | 기기에서 읽은 userdata 범위로 `EraseLBA` (무한 부팅 방지) | userdata |
| `[7] 순정 복구` | 백업 `super.img`(해시 확인)를 같은 방식으로 다시 쓰고 userdata 삭제 | super, userdata |

결과물 위치: `work\backup\` (순정 백업, `partitions.txt`, `SHA256SUMS.txt`), `builder\output\` (빌드 이미지), `work\toolkit.log` (전체 기록)

## 막혔던 지점과 해결

원본 가이드([SFF 갤 가이드](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606) + [빌더](https://github.com/kyseong00/toss-front-lineageos-builder))대로 실제 기기(펌웨어 빌드 424)에 진행하면서 걸린 문제들과, 이 도구가 처리하는 방법입니다.

| # | 증상 | 원인 | 이 도구의 처리 |
|---|---|---|---|
| 1 | ADB 허용까지 했는데 `adb shell`, `pull`, `reboot`가 전부 `error: closed` | SUNMI 순정 펌웨어가 ADB 서비스를 막아 둠 | ADB에 의존하지 않음. 버튼으로 Loader 진입 |
| 2 | 빌더가 `stock vendor size mismatch. Expected 220258304, got 219131904`로 실패 | 펌웨어 **빌드 424**(2023-11)는 603/761과 super 구성이 다름 (system_ext·product 별도, vendor/odm 크기 다름). 빌더가 크기를 하드코딩 | **순정 super의 LP 메타데이터를 읽어 vendor/odm 크기와 system 크기를 자동 계산** (빌드 번호 무관) |
| 3 | 백업 중 boot/recovery/super에서 `Export Image Fail` | 순정 Loader가 **앞 32MB(LBA 0x10000)까지만 읽기 허용** (`ReadCapability` → `ReadLBA: Disable`) | **Go Maskrom → Radxa 공식 `rk3399_loader_v1.30.130.bin`을 RAM에만 적재** → `ReadLBA: Enable`. (Radxa v1.27.126 로더는 여전히 Disable이었음) |
| 4 | 일부 백업이 실제 데이터 대신 `0xCC`로만 찬다는 보고 | 기본 Loader 읽기 문제 | 모든 백업을 **시그니처 + 0xCC 표본 검사** 후 저장, 실패 시 재시도 |
| 5 | Go Maskrom 후 `No Devices Found`, 윈도우 장치 오류 **코드 10** / `장치 설명자 요청 실패` | AMD 메인보드 **USB 3.x 포트에서 RK3399 MaskROM 열거 실패** | 감지해서 **USB 2.0 포트/허브로 옮기고 Loader부터 다시** 하도록 안내 |
| 6 | MaskROM에서 케이블만 다시 꽂았는데 계속 인식 실패 | MaskROM은 진입 순간에만 USB 연결을 맺음 | 전원을 뽑고 Loader부터 다시 하도록 안내 |
| 7 | RKDevTool 첫 화면 목록에 **rk3588 Loader / SPINOR**가 체크돼 있음 | Radxa 배포본의 기본 `config.cfg` (다른 보드용) | 그대로 Run하면 다른 보드 부트로더가 써질 위험 → **원본 보관 후 목록을 매번 새로 생성** |
| 8 | 2GB `super` 이미지를 고르면 `内存不足`(메모리 부족), Run 하면 `Creating image object failed` | RKDevTool v2.96은 **32비트** — 2GB 파일을 메모리에 못 올림. (끝의 빈 공간 자르기, exe를 Large Address Aware로 바꾸기 모두 실패) | 이미지를 **256MB 조각으로 나눠 Write by Address로 정확한 LBA에 순서대로 쓰기** (조각당 약 18초) |
| 9 | 조각 1개짜리 목록으로 Run 해도 `Creating image object failed` | 목록에 **Loader 줄이 아예 없으면** 이미지 객체 생성 실패 | **체크 안 한 Loader 줄**을 항상 첫 줄에 둠 (체크 안 했으므로 기기에 쓰이지 않음) |
| 10 | 쓰기 한 번 끝날 때마다 기기가 재부팅 | `config.ini`의 `RESET_AFTER_DOWNLOAD=TRUE` | `[준비]`에서 `FALSE`로 변경 (굽기 → userdata 삭제를 Loader 재진입 없이 이어서 진행) |
| 11 | userdata 삭제 시 `failed to erase sectors` | 굽기 후 기기가 재부팅된 상태에서 시도 | 10번 덕분에 바로 이어서 삭제. 그래도 실패하면 Loader 재진입 안내 |
| 12 | RKDevTool v3.37은 2GB 이미지를 `Image is larger than partition size`로 거부 | 툴 버그 | v2.96 고정 사용 |
| 13 | 다른 사람 기기의 userdata 주소를 그대로 쓰면 위험 | 기기마다 다를 수 있음 | 삭제 범위를 **항상 지금 기기의 파티션 표에서 읽고**, super와 겹치는지·마지막 파티션인지 확인 |

RKDevTool 자동 조작 방식(컨트롤 ID, `config.cfg` 형식 등)은 [docs/rkdevtool-notes.md](docs/rkdevtool-notes.md) ([English](docs/rkdevtool-notes.en.md))에 정리했습니다.

## 확인된 파티션 표 (PLF02WH, 펌웨어 424)

`[3] 백업`이 `work\backup\partitions.txt`에 자기 기기 값을 저장합니다. 아래는 참고용이며, 도구는 항상 기기에서 읽은 값을 씁니다.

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

순정 super(빌드 424): `system 1194MB, system_ext 344MB, vendor 209MB, product 170MB, odm 0.6MB`
빌드 결과 super: `system 1834MB(LineageOS GSI + GApps), vendor 209MB(fstab 패치), odm 0.6MB`

## 부팅 후

- 첫 부팅은 몇 분 걸립니다. 초기 설정의 **시간대 화면에서 오래 멈출 수 있는데** 기다리면 넘어갑니다.
- LineageOS에서는 순정과 달리 ADB가 막혀 있지 않습니다 (개발자 옵션에서 USB 디버깅 켜기).
- **Play 스토어 "인증되지 않은 기기"**: [google.com/android/uncertified](https://www.google.com/android/uncertified)에서 기기의 GSF ID를 등록하면 됩니다. 등록 후 반영까지 시간이 걸릴 수 있습니다.
- 무결성(Play Integrity) 검사를 하는 앱(토스, 일부 금융 앱 등)은 동작하지 않을 수 있습니다.
- 보안 패치는 LineageOS GSI 2024-01 기준에서 멈춰 있고, GSI 호환을 위해 userdata 암호화가 꺼져 있습니다. 키오스크·대시보드·홈 디스플레이 용도를 권장합니다.

## 안드로이드 12 이상은?

super가 2GB라서 system 자리는 약 1.8GB입니다. LineageOS 19~21 + GApps는 들어가기 빠듯하고, vendor·커널이 안드로이드 11 기준이라 동작 보장이 없습니다. 이 도구는 검증된 18.1만 다룹니다. 순정 백업이 있으니 실험은 `[7] 순정 복구`로 되돌릴 수 있습니다.

## 문제가 생기면

- **부팅 화면에서 10분 넘게 멈춤**: 다른 파티션을 쓰지 말고 `[7] 순정 복구`.
- **Loader 진입이 안 됨**: 데이터 케이블인지, 버튼을 충분히(5~10초) 눌렀는지 확인. OTA 받은 기기는 위 경고 참고.
- **백업/굽기 도중 오류**: 같은 메뉴를 다시 실행하면 됩니다. 백업은 이미 받은 파티션을 건너뛰고, 굽기는 처음부터 다시 씁니다.
- 모든 동작은 `work\toolkit.log`에 기록됩니다. 이슈를 올릴 때 첨부해 주세요 (개인정보 확인 후).

## 검증 상태

- 실제 기기: 토스 프론트 1.5세대 PLF02WH, 순정 펌웨어 **빌드 424** → LineageOS 18.1 부팅 성공 (2026-12-10).
  이 기기에서 위 1~13번 문제를 하나씩 해결한 절차를 그대로 자동화했습니다.
- 도구 자체: PC 쪽 동작(다운로드·해시, RKDevTool 설정·목록 생성, LP 메타데이터 분석, 빌더 자동 레이아웃, 조각 분할·재조립 해시)은 직접 돌려서 확인했습니다. 기기 단계(백업/굽기/삭제) 자동화는 이번 공개 버전에서 처음 묶은 것이라, 문제가 있으면 이슈로 알려 주세요.
- 603/761 빌드에서는 원본 빌더 작성자가 성공을 보고했습니다. 자동 레이아웃 계산으로 해당 빌드 값(vendor 220258304, odm 585728)을 넣으면 원본 빌더에 하드코딩된 system 크기(1922445312)와 똑같이 나옵니다.

## 폴더 구조

```text
Start.bat                메뉴 실행
scripts/
  Main.ps1               메뉴 / 전체 자동 진행
  Common.ps1             경로, 다운로드·해시, RKDevTool 자동 조작, 파티션 표 읽기
  Setup.ps1              [준비]
  Backup.ps1             [백업]
  Build.ps1              [빌드] → builder/ 호출
  Flash.ps1              [굽기] (조각 쓰기)
  Erase.ps1              [userdata 삭제]
  Restore.ps1            [순정 복구]
builder/                 kyseong00/toss-front-lineageos-builder 기반 (MIT), 자동 레이아웃으로 수정
  Build-PLF02WH.ps1, Setup-Tools.ps1, LpMetadata.ps1, patches/fstab.rk30board
docs/rkdevtool-notes.md  RKDevTool v2.96 자동화 메모
work/                    (실행 시 생성, git 제외) 도구·백업·로그
```

## 크레딧

- 원 가이드와 빌더: [SFF 마이너 갤러리 가이드](https://gall.dcinside.com/mgallery/board/view/?id=sff&no=1728606), [kyseong00/toss-front-lineageos-builder](https://github.com/kyseong00/toss-front-lineageos-builder) (MIT)
- MaskROM·로더 백업 방법: [SUNMI 마이너 갤러리 시리즈](https://gall.dcinside.com/mgallery/board/view/?id=sunmitechnology&no=24), [StudentsView/toss-front-plf02wh-lineageos-guide](https://github.com/StudentsView/toss-front-plf02wh-lineageos-guide)
- 로더: [radxa/rkbin](https://github.com/radxa/rkbin) · LineageOS GSI: [Andy Yan](https://sourceforge.net/projects/andyyan-gsi/) · [OpenGApps](https://opengapps.org/)

## 라이선스

이 저장소의 스크립트와 문서는 [MIT](LICENSE)입니다. `builder/`는 원본 빌더의 MIT 라이선스([builder/LICENSE](builder/LICENSE))를 따릅니다.
다운로드되는 도구·이미지·구글 앱·순정 펌웨어와 생성 결과에는 각자의 조건이 적용됩니다 ([THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
