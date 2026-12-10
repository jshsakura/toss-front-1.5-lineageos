# [준비] 도구 다운로드(해시 검증), RKDevTool 설정, 드라이버 설치
. (Join-Path $PSScriptRoot 'Common.ps1')

function Invoke-Setup {
    Write-Step '준비: 도구 내려받기'
    New-Item -ItemType Directory -Force -Path $script:ToolsDir | Out-Null

    $rkZip = Get-PinnedFile 'RKDevTool'
    if (-not (Test-Path -LiteralPath $script:RKExe)) {
        Expand-Archive -LiteralPath $rkZip -DestinationPath $script:ToolsDir -Force
    }
    $drvZip = Get-PinnedFile 'Driver'
    if (-not (Test-Path -LiteralPath (Join-Path $script:DriverDir 'DriverInstall.exe'))) {
        Expand-Archive -LiteralPath $drvZip -DestinationPath $script:ToolsDir -Force
    }
    $ldr = Get-PinnedFile 'Loader'
    Copy-Item -LiteralPath $ldr -Destination $script:LoaderBin -Force

    Write-Step 'RKDevTool 설정 (영어 화면, 쓰기 후 자동 재부팅 끄기)'
    Stop-RK
    $ini = Join-Path $script:RKDir 'config.ini'
    # config.ini 는 UTF-16 LE(BOM) 이다. 다른 인코딩으로 저장하면 "Loading config file failed!" 가 난다.
    $text = [IO.File]::ReadAllText($ini, [Text.Encoding]::Unicode)
    $new = $text -replace '(\[Language\]\r?\nKinds=2\r?\n)Selected=1', '${1}Selected=2'
    # 기본값 TRUE면 조각 하나 쓸 때마다 기기가 재부팅돼서 Loader 모드를 매번 다시 들어가야 한다.
    $new = $new -replace 'RESET_AFTER_DOWNLOAD=TRUE', 'RESET_AFTER_DOWNLOAD=FALSE'
    if ($new -ne $text) {
        if (-not (Test-Path -LiteralPath "$ini.orig")) { Copy-Item -LiteralPath $ini -Destination "$ini.orig" }
        [IO.File]::WriteAllText($ini, $new, (New-Object Text.UnicodeEncoding($false, $true)))
    }
    $check = [IO.File]::ReadAllText($ini, [Text.Encoding]::Unicode)
    if ($check -notmatch 'Selected=2' -or $check -notmatch 'RESET_AFTER_DOWNLOAD=FALSE') { throw 'config.ini 설정 실패' }
    # 배포 ZIP 의 기본 목록(config.cfg)에는 rk3588 보드용 Loader 줄이 체크된 채 들어 있다.
    # 그대로 Run 하면 다른 보드의 부트로더가 써질 수 있으므로 원본은 보관만 하고, 이 툴은 매번 목록을 새로 만든다.
    $cfg = Join-Path $script:RKDir 'config.cfg'
    if ((Test-Path -LiteralPath $cfg) -and -not (Test-Path -LiteralPath "$cfg.orig")) { Copy-Item -LiteralPath $cfg -Destination "$cfg.orig" }
    [IO.File]::WriteAllBytes($cfg, (New-RKConfigBytes @([pscustomobject]@{ Name = 'Loader'; Path = $script:LoaderBin; Address = 0; Checked = $false })))
    Write-Ok 'RKDevTool 설정 완료'

    Write-Step 'Rockchip USB 드라이버 확인'
    $installed = @(pnputil /enum-drivers 2>$null | Select-String -Pattern 'rockusb.inf').Count -gt 0
    if ($installed) {
        Write-Ok 'Rockchip 드라이버가 이미 설치돼 있습니다.'
    } else {
        Write-Note '드라이버 설치 창을 엽니다. 관리자 확인 창에서 "예" → [Install Driver] → 완료 후 창을 닫으세요.'
        Start-Process -FilePath (Join-Path $script:DriverDir 'DriverInstall.exe') -WorkingDirectory $script:DriverDir -Wait
        $installed = @(pnputil /enum-drivers 2>$null | Select-String -Pattern 'rockusb.inf').Count -gt 0
        if (-not $installed) { throw '드라이버가 설치되지 않았습니다. DriverInstall.exe 를 직접 실행해 Install Driver 를 눌러 주세요.' }
        Write-Ok '드라이버 설치 확인'
    }

    $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($script:Root))).AvailableFreeSpace
    if ($free -lt 20GB) { Write-Warn2 ("남은 공간이 {0:N1} GB 입니다. 백업+빌드에 20GB 이상 필요합니다." -f ($free / 1GB)) }
    Write-Ok '준비 끝'
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Setup }
