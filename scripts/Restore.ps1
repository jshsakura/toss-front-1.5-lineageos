# [순정 복구] 백업한 순정 super.img 를 다시 쓴다 (LineageOS → 순정 토스 펌웨어)
. (Join-Path $PSScriptRoot 'Flash.ps1')
. (Join-Path $PSScriptRoot 'Erase.ps1')

function Invoke-Restore {
    $stock = Join-Path $script:BackupDir 'super.img'
    if (-not (Test-Path -LiteralPath $stock)) { throw "백업 super.img 가 없습니다: $stock" }
    $sums = Join-Path $script:BackupDir 'SHA256SUMS.txt'
    if (Test-Path -LiteralPath $sums) {
        $line = Get-Content -LiteralPath $sums | Where-Object { $_ -match '\ssuper\.img$' } | Select-Object -Last 1
        if ($line -and ($line -split '\s+')[0] -ne (Get-Sha256 $stock)) { throw 'super.img 가 백업할 때와 다릅니다 (SHA256 불일치).' }
        if ($line) { Write-Ok '백업 super.img 해시 확인' }
    }
    Write-PartitionImage -Image $stock -Partition 'super'
    Write-Note '순정 펌웨어는 LineageOS 가 쓰던 userdata 를 읽지 못해 부팅이 멈출 수 있습니다.'
    Invoke-EraseUserdata
    Write-Ok '순정 복구 완료. 전원을 뽑았다가 다시 꽂으세요.'
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Restore }
