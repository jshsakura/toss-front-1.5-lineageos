# [빌드] 백업한 순정 super.img 로 LineageOS 18.1 + Pico GApps super 이미지 만들기 (PC에서만 작업)
. (Join-Path $PSScriptRoot 'Common.ps1')

function Invoke-Build([switch]$Yes) {
    $stock = Join-Path $script:BackupDir 'super.img'
    if (-not (Test-Path -LiteralPath $stock)) { throw "백업한 순정 super.img 가 없습니다: $stock  (먼저 [백업])" }
    Write-Step '빌드: OpenGApps 이용 조건 확인'
    Write-Note 'OpenGApps 사전 빌드 패키지(구글 앱)는 개인 사용 용도로만 쓸 수 있고 재배포할 수 없습니다.'
    Write-Note '만들어진 이미지는 공개하거나 남에게 배포하지 마세요.'
    if (-not $Yes -and -not (Confirm-Typed '개인 용도로만 쓰는 데 동의합니까?' 'YES')) { throw '동의하지 않아 빌드를 중단했습니다.' }

    $builder = Join-Path $script:BuilderDir 'Build-PLF02WH.ps1'
    Write-Step '빌드 시작 (LineageOS/OpenGApps 약 1GB 다운로드 포함, 10~20분)'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $builder `
        -StockSuper $stock -OutputImage $script:BuildImage -DownloadInputs -AcceptOpenGAppsPersonalUse -Force
    if ($LASTEXITCODE -ne 0) { throw "빌드 실패 (종료 코드 $LASTEXITCODE). 위 로그를 확인하세요." }
    $lp = Get-LpMetadata -Path $script:BuildImage
    Write-Ok ("빌드 완료: {0}" -f $script:BuildImage)
    Write-Note ("구성: " + (($lp.Partitions | ForEach-Object { "$($_.Name) $([Math]::Round($_.Size/1MB))MB" }) -join ', '))
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Build }
