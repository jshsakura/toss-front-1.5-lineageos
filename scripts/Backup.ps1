# [백업] 순정 파티션 전체 백업 (userdata 제외) + 내용 검증
#
# 왜 이렇게 하나:
#  - 토스 프론트 순정 Loader는 앞쪽 32MB(LBA 0x10000)까지만 읽게 막혀 있다 (ReadCapability: ReadLBA Disable).
#    그래서 boot/recovery/super 같은 파티션은 ExportImage가 "Export Image Fail" 로 끝난다.
#  - 펌웨어에 따라서는 일부 영역이 실제 데이터 대신 0xCC 로만 읽힌다는 보고도 있다.
#  - 해결: Go Maskrom 으로 MaskROM 전환 → Radxa 공식 rk3399_loader_v1.30.130.bin 을 RAM 에만 올림(Download)
#          → ReadLBA: Enable 확인 → 전체 백업. (v1.27 로더는 ReadLBA 가 계속 Disable 이었다)
#  - eMMC 에는 아무것도 쓰지 않는다.
. (Join-Path $PSScriptRoot 'Common.ps1')

$script:Magic = @{
    'EFI_part' = @{ Offset = 0x200;  Text = 'EFI PART' }
    'vbmeta'   = @{ Offset = 0;      Text = 'AVB0' }
    'boot'     = @{ Offset = 0;      Text = 'ANDROID!' }
    'recovery' = @{ Offset = 0;      Text = 'ANDROID!' }
    'super'    = @{ Offset = 0x1000; Text = 'gDla' }
}

function Test-BackupContent([string]$Path, [string]$Name) {
    $fs = [IO.File]::OpenRead($Path)
    try {
        if ($script:Magic.ContainsKey($Name)) {
            $m = $script:Magic[$Name]; $b = New-Object byte[] 8
            $fs.Seek($m.Offset, 'Begin') | Out-Null; [void]$fs.Read($b, 0, 8)
            $got = [Text.Encoding]::ASCII.GetString($b, 0, $m.Text.Length)
            if ($got -ne $m.Text) { return "시그니처 불일치 ($($m.Text) 기대, '$got' 읽힘)" }
        }
        # 0xCC 로만 채워진 4KB 구간이 있으면 잘못 읽힌 것으로 본다 (기본 Loader 의 알려진 증상)
        $samples = 64; $buf = New-Object byte[] 4096; $cc = 0
        for ($i = 0; $i -lt $samples; $i++) {
            $pos = [int64]([Math]::Floor(($fs.Length - 4096) * $i / ($samples - 1)))
            $pos -= $pos % 4096
            $fs.Seek($pos, 'Begin') | Out-Null; [void]$fs.Read($buf, 0, 4096)
            $all = $true; foreach ($x in $buf) { if ($x -ne 0xCC) { $all = $false; break } }
            if ($all) { $cc++ }
        }
        if ($cc -gt 0) { return "0xCC 로만 찬 구간 $cc/$samples 개 (잘못 읽힘)" }
    } finally { $fs.Dispose() }
    return $null
}

function Export-RKRange([string]$Name, [uint64]$Start, [uint64]$Count) {
    $out = Join-Path $script:RKDir 'Output\ExportImage.img'
    $dest = Join-Path $script:BackupDir "$Name.img"
    $expected = [int64]$Count * 512
    if ((Test-Path -LiteralPath $dest) -and (Get-Item -LiteralPath $dest).Length -eq $expected -and -not (Test-BackupContent $dest $Name)) {
        Write-Note "$Name 이미 있음 (건너뜀)"; return
    }
    for ($try = 1; $try -le 2; $try++) {
        if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
        Set-RKEdit $script:RK.StartLba (Format-Hex32 $Start)
        Set-RKEdit $script:RK.CountLba (Format-Hex32 $Count)
        Invoke-RKButton $script:RK.ExportImage 'ExportImage'
        $r = Wait-RKLog -Success 'Export Image Success' -Failure 'Export Image Fail' -TimeoutSec 1800
        if ($r.Ok) {
            $t0 = Get-Date
            while (((Get-Date) - $t0).TotalSeconds -lt 30 -and -not ((Test-Path -LiteralPath $out) -and (Get-Item -LiteralPath $out).Length -eq $expected)) { Start-Sleep -Milliseconds 500 }
        }
        if ($r.Ok -and (Test-Path -LiteralPath $out) -and (Get-Item -LiteralPath $out).Length -eq $expected) {
            Move-Item -LiteralPath $out -Destination $dest -Force
            $bad = Test-BackupContent $dest $Name
            if (-not $bad) {
                $hash = Get-Sha256 $dest
                Add-Content -LiteralPath (Join-Path $script:BackupDir 'SHA256SUMS.txt') -Value "$hash  $Name.img"
                Write-Ok ("{0,-14} {1,14:N0} bytes" -f $Name, $expected)
                return
            }
            Write-Warn2 "$Name 내용 검증 실패: $bad (재시도 $try)"
        } else {
            Write-Warn2 "$Name 읽기 실패: $($r.Reason) (재시도 $try)"
        }
    }
    throw "$Name 백업 실패. ReadLBA 가 Enable 인지, 케이블 연결이 안정적인지 확인하세요."
}

function Invoke-Backup {
    New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
    Write-Step '백업 1/4: Loader 모드 연결'
    Start-RK
    Request-LoaderMode
    Invoke-RKButton $script:RK.TestDevice 'TestDevice'
    $r = Wait-RKLog -Success 'Test Device Success' -TimeoutSec 20
    if (-not $r.Ok) { throw "TestDevice 실패: $($r.Reason)" }

    Write-Step '백업 2/4: 파티션 표 읽기 (Dev Partition)'
    $table = Read-RKPartitionTable
    $table | ForEach-Object { '{0,-14} {1} {2}' -f $_.Name, (Format-Hex32 $_.Start), (Format-Hex32 $_.Count) } |
        Set-Content -LiteralPath (Join-Path $script:BackupDir 'partitions.txt') -Encoding UTF8
    $table | Format-Table Name, @{ n = 'Start'; e = { Format-Hex32 $_.Start } }, @{ n = 'Count'; e = { Format-Hex32 $_.Count } } -AutoSize | Out-String | Write-Host
    Write-Ok "파티션 $($table.Count)개 (partitions.txt 저장)"

    Write-Step '백업 3/4: MaskROM 전환 + 백업용 로더(v1.30.130) RAM 적재'
    while ($true) {
        Invoke-RKButton $script:RK.GoMaskrom 'Go Maskrom'
        $mode = Wait-RKMode 'MASKROM' 25
        if ($mode) { break }
        $bad = @(Get-RockusbDevices | Where-Object { $_.Status -ne 'OK' })
        Write-Fail 'MaskROM 장치가 PC에 제대로 잡히지 않았습니다.'
        if ($bad.Count) { Write-Note "윈도우 장치 상태: $($bad[0].Status) ($($bad[0].InstanceId))" }
        Write-Note 'AMD 메인보드의 USB 3.x 포트에서 RK3399 MaskROM 이 "코드 10 / 장치 설명자 요청 실패"로 자주 실패합니다.'
        Write-Note 'MaskROM 상태에서 케이블만 다시 꽂는 것은 소용없습니다. 아래 순서로 처음부터 다시 하세요:'
        Write-Note '  1) 5핀 케이블을 USB 2.0 포트 또는 USB 허브로 옮김  2) C타입 전원 뽑기  3) Loader 모드 다시 진입'
        Request-LoaderMode '5핀 케이블을 USB 2.0 포트/허브에 꽂고 Loader 모드로 다시 들어가 주세요.'
    }
    Write-Ok 'MaskROM 인식'
    Set-RKEdit $script:RK.BootPath $script:LoaderBin
    Invoke-RKButton $script:RK.DownloadBoot 'Download'
    $r = Wait-RKLog -Success 'Download Boot Success' -TimeoutSec 60
    if (-not $r.Ok) { throw "로더 적재 실패: $($r.Reason). 전원을 뽑고 Loader 모드부터 다시 하세요." }
    Invoke-RKButton $script:RK.ReadCapability 'ReadCapability'
    $r = Wait-RKLog -Success 'Get Capability Success' -TimeoutSec 20
    if (-not $r.Ok -or (($r.Log -join "`n") -notmatch 'ReadLBA:\s*Enable')) {
        throw 'ReadLBA 가 Enable 이 아닙니다. 이 상태로는 온전한 백업이 안 됩니다.'
    }
    Write-Ok 'ReadLBA: Enable (전체 읽기 가능)'

    Write-Step '백업 4/4: 파티션 읽기 (userdata 제외, 개인정보)'
    $sumFile = Join-Path $script:BackupDir 'SHA256SUMS.txt'
    if (Test-Path -LiteralPath $sumFile) { Remove-Item -LiteralPath $sumFile -Force }
    Export-RKRange 'EFI_part' 0 0x2000
    foreach ($p in ($table | Where-Object { $_.Name -ne 'userdata' } | Sort-Object { $_.Count })) {
        Export-RKRange $p.Name $p.Start $p.Count
    }
    $super = Join-Path $script:BackupDir 'super.img'
    $lp = Get-LpMetadata -Path $super
    Write-Ok ("백업 완료 → {0}" -f $script:BackupDir)
    Write-Note ("순정 super 구성: " + (($lp.Partitions | ForEach-Object { "$($_.Name) $([Math]::Round($_.Size/1MB))MB" }) -join ', '))
    Write-Warn2 'backup 폴더는 USB/클라우드에 따로 한 부 더 복사해 두세요. 순정으로 되돌릴 유일한 원본입니다. (공개 금지)'
    Write-Note '기기는 지금 MaskROM 상태입니다. 다음 단계(굽기) 전에 전원을 뽑았다가 Loader 모드로 다시 들어가게 됩니다.'
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Backup }
