# Third-party notices

이 저장소에는 제3자 바이너리가 없습니다. 실행할 때 아래 원본 배포처에서 받아 고정 SHA-256으로 검증합니다.
각 파일에는 원 배포처의 라이선스와 이용 조건이 적용되며, 이 저장소의 MIT 라이선스가 적용되지 않습니다.

*English: This repository ships no third-party binaries. They are downloaded at run time from the sources below and verified against pinned SHA-256 hashes. Each file is under its own upstream license; the MIT license of this repository does not apply to them. OpenGApps packages are for personal use only and must not be mirrored — never publish a generated image that contains Google apps. Stock firmware and device backups must come from your own device and must not be shared.*

| 파일 | 배포처 | SHA-256 |
|---|---|---|
| `RKDevTool_Release_v2.96_zh.zip` | [Radxa](https://dl.radxa.com/tools/windows/) | `9778640D5F7C5AA98C1CF6413A380A74E61186C5B512BDB4FE3AC07CD8A368FB` |
| `DriverAssitant_v5.14.zip` | [Radxa](https://dl.radxa.com/tools/windows/) | `FFC71CCF8AA40AFE74B485393DC5572E431B6ECC84B13EEE5360907C7EC84276` |
| `rk3399_loader_v1.30.130.bin` | [radxa/rkbin @69de999](https://github.com/radxa/rkbin/blob/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin) | `95BF10645DE5E8B938E5A1511439731A534411E2870B5D409974CDF1C290843D` |
| `lineage-18.1-20240121-UNOFFICIAL-arm64_bvS.img.xz` | [Andy Yan GSI - SourceForge](https://sourceforge.net/projects/andyyan-gsi/files/lineage-18.x/) | `EE126763EE3A03518D829C9AE08204A535342C062936B3124BD0E93E623FF941` |
| `open_gapps-arm64-11.0-pico-20220503.zip` | [OpenGApps - SourceForge](https://sourceforge.net/projects/opengapps/files/arm64/20220503/) | `11C4FF4DB8CE7A7876F7D30BEC46D853E52B82CC702AA717B421A2602988112B` |
| `lpmake.exe`, `lpunpack.exe`, `simg2img.exe`, `cygwin1.dll` | [thka2016/lpunpack_and_lpmake_cmake 220922](https://github.com/thka2016/lpunpack_and_lpmake_cmake/releases/tag/220922) | `builder/Setup-Tools.ps1` 참고 |
| Cygwin (`e2fsprogs`, `lzip`, `xz`) | [cygwin.com](https://cygwin.com/) | 설치 프로그램 Authenticode 서명 확인 |

## OpenGApps

OpenGApps 사전 빌드 패키지와 그 안의 Google 앱은 개인 사용 용도이며 공개 미러링 대상이 아닙니다 ([OpenGApps License](https://github.com/opengapps/opengapps#license)).
빌드할 때 동의(`YES`)를 받습니다. 생성된 Google 앱 포함 `super` 이미지를 공개하거나 배포하지 마세요.

## 순정 이미지와 백업

순정 펌웨어와 백업은 사용자가 소유한 기기에서 직접 만든 것이어야 하며, 이 저장소는 그 배포 권한을 주지 않습니다.
백업(특히 userdata·security·misc 등)에는 기기 고유 정보가 들어 있을 수 있으니 공개하지 마세요.

## 원본 빌더

`builder/`는 [kyseong00/toss-front-lineageos-builder](https://github.com/kyseong00/toss-front-lineageos-builder) (MIT, commit `4009c7b`) 를 기반으로 하며,
펌웨어 빌드별 하드코딩된 크기 대신 순정 super의 LP 메타데이터에서 레이아웃을 계산하도록 수정했습니다. 원본 라이선스: [builder/LICENSE](builder/LICENSE).
