# 토스 프론트 1.5세대(PLF02WH) LineageOS 18.1 원클릭 도구 - 메뉴
param([string]$Action)

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
. (Join-Path $PSScriptRoot 'Setup.ps1')
. (Join-Path $PSScriptRoot 'Backup.ps1')
. (Join-Path $PSScriptRoot 'Build.ps1')
. (Join-Path $PSScriptRoot 'Flash.ps1')
. (Join-Path $PSScriptRoot 'Erase.ps1')
. (Join-Path $PSScriptRoot 'Restore.ps1')

function Show-Banner {
    Clear-Host
    Write-Host '=================================================================' -ForegroundColor DarkCyan
    Write-Host '  토스 프론트 1.5세대 (PLF02WH) → LineageOS 18.1 + Pico GApps' -ForegroundColor White
    Write-Host '=================================================================' -ForegroundColor DarkCyan
    Write-Host '  PLF02WH 전용. 1세대(PLF00WH)·2세대에는 쓰지 마세요.' -ForegroundColor Yellow
    Write-Host '  모든 결과는 사용자 책임입니다. 결제 단말 기능은 사라집니다.' -ForegroundColor Yellow
    Write-Host ''
    $state = @()
    $state += if (Test-Path -LiteralPath $script:RKExe) { '도구 ✔' } else { '도구 ✖' }
    $state += if (Test-Path -LiteralPath (Join-Path $script:BackupDir 'super.img')) { '백업 ✔' } else { '백업 ✖' }
    $state += if (Test-Path -LiteralPath $script:BuildImage) { '빌드 ✔' } else { '빌드 ✖' }
    Write-Host ("  현재 상태: " + ($state -join '   ')) -ForegroundColor Gray
    Write-Host ''
    Write-Host '  [1] 전체 자동 진행 (준비 → 백업 → 빌드 → 굽기 → userdata 삭제)'
    Write-Host '  [2] 준비      도구 다운로드·드라이버 설치'
    Write-Host '  [3] 백업      순정 파티션 전체 백업 (MaskROM + v1.30 로더)'
    Write-Host '  [4] 빌드      LineageOS super 이미지 만들기 (PC 작업)'
    Write-Host '  [5] 굽기      super 파티션에 쓰기'
    Write-Host '  [6] userdata 삭제 (무한 부팅 방지)'
    Write-Host '  [7] 순정 복구  백업한 super 로 되돌리기'
    Write-Host '  [0] 종료'
    Write-Host ''
}

function Invoke-All {
    Invoke-Setup
    Invoke-Backup
    Invoke-Build
    Write-Host ''
    Write-Step '이제 기기에 씁니다. 백업 직후라 기기가 MaskROM 상태이므로 Loader 모드로 다시 들어갑니다.'
    Show-LoaderHowTo
    Wait-Enter 'Loader 모드로 다시 넣었으면 Enter'
    Invoke-Flash
    Invoke-EraseUserdata
    Show-Finish
}

function Show-Finish {
    Write-Host ''
    Write-Host '  ── 이제 부팅하세요 ──' -ForegroundColor Green
    Write-Note '1. C타입 전원을 뽑았다가 다시 꽂습니다. (초기화 버튼 누르지 않기, 안 켜지면 전원 버튼 2~3초)'
    Write-Note '2. 토스 로고 → LineageOS 로고 애니메이션이 나오면 성공입니다. 첫 부팅은 몇 분 걸립니다.'
    Write-Note '3. 초기 설정의 시간대 화면에서 오래 멈출 수 있습니다. 기다리면 넘어갑니다.'
    Write-Note '4. Play 스토어 "인증되지 않은 기기" 경고는 README 의 "구글 인증" 항목을 보세요.'
    Write-Note '10분 넘게 부팅 화면이면: [7] 순정 복구 로 되돌릴 수 있습니다.'
}

$actions = @{
    '1' = { Invoke-All }; '2' = { Invoke-Setup }; '3' = { Invoke-Backup }; '4' = { Invoke-Build }
    '5' = { Invoke-Flash; Write-Note '처음 굽는 거라면 이어서 [6] userdata 삭제를 하세요.' }
    '6' = { Invoke-EraseUserdata; Show-Finish }; '7' = { Invoke-Restore }
}

if ($Action) {
    if (-not $actions.ContainsKey($Action)) { throw "알 수 없는 메뉴: $Action" }
    & $actions[$Action]; return
}

while ($true) {
    Show-Banner
    $c = Read-Host '  번호를 고르세요'
    if ($c -eq '0') { break }
    if (-not $actions.ContainsKey($c)) { continue }
    try {
        & $actions[$c]
    } catch {
        Write-Host ''
        Write-Fail $_.Exception.Message
        Write-Note "자세한 기록: $($script:LogFile)"
    }
    Wait-Enter '메뉴로 돌아가려면 Enter'
}
