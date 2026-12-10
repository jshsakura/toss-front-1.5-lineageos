# [굽기] 이미지를 파티션에 주소 기준으로 쓰기 (super 전용 기본값)
#
# 왜 이렇게 하나 (RKDevTool v2.96 의 함정들):
#  - 32비트 프로그램이라 2GB 파일을 고르면 "内存不足"(메모리 부족) → Run 때 "Creating image object failed".
#    (끝의 빈 공간을 잘라도, exe 를 Large Address Aware 로 바꿔도 해결 안 됨)
#    → 이미지를 256MB 조각으로 나눠 "Write by Address" 로 정확한 LBA 에 하나씩 쓴다. (조각당 약 18초)
#  - 목록에 Loader 줄이 아예 없으면 "Creating image object failed" → 체크 안 한 Loader 줄을 항상 넣는다(쓰이지 않음).
#  - 기본 설정(RESET_AFTER_DOWNLOAD=TRUE)이면 조각마다 기기가 재부팅 → [준비]에서 FALSE 로 바꿔 둔다.
#  - 순정 Loader 모드에서 쓰기는 32MB 제한 없이 동작한다 (읽기만 막혀 있음).
. (Join-Path $PSScriptRoot 'Common.ps1')

$script:ChunkBytes = [int64]256MB

function Split-ImageChunks([string]$Image) {
    if (Test-Path -LiteralPath $script:ChunkDir) { Remove-Item -LiteralPath $script:ChunkDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $script:ChunkDir | Out-Null
    $in = [IO.File]::OpenRead($Image); $buf = New-Object byte[] (8MB); $chunks = @(); $k = 0
    try {
        while ($in.Position -lt $in.Length) {
            $offset = $in.Position
            $f = Join-Path $script:ChunkDir ('part{0:D2}.img' -f $k)
            $out = [IO.File]::Create($f); $left = [Math]::Min($script:ChunkBytes, $in.Length - $in.Position)
            try { while ($left -gt 0) { $n = $in.Read($buf, 0, [int][Math]::Min($buf.Length, $left)); $out.Write($buf, 0, $n); $left -= $n } }
            finally { $out.Dispose() }
            $chunks += [pscustomobject]@{ Index = $k; Path = $f; Offset = [int64]$offset; Length = (Get-Item -LiteralPath $f).Length }
            $k++
        }
    } finally { $in.Dispose() }
    return $chunks
}

# 이미지 1개를 파티션 1개에 쓴다. 기기는 Loader 모드여야 한다.
function Write-PartitionImage([string]$Image, [string]$Partition = 'super', [switch]$Yes) {
    if (-not (Test-Path -LiteralPath $Image)) { throw "이미지가 없습니다: $Image" }
    $size = (Get-Item -LiteralPath $Image).Length
    if ($size % 512 -ne 0) { throw '이미지 크기가 512바이트 단위가 아닙니다.' }
    if ($Partition -eq 'super') {
        $lp = Get-LpMetadata -Path $Image   # super 형식이 맞는지 확인
        Write-Note ("이미지 구성: " + (($lp.Partitions | ForEach-Object { "$($_.Name) $([Math]::Round($_.Size/1MB))MB" }) -join ', '))
    }

    Write-Step "굽기 1/3: Loader 모드 연결 + 파티션 표 확인"
    Start-RK
    Request-LoaderMode
    $table = Read-RKPartitionTable
    $part = $table | Where-Object Name -eq $Partition
    if (-not $part) { throw "기기에 $Partition 파티션이 없습니다." }
    if ($size -gt [int64]$part.Count * 512) { throw "이미지($size)가 $Partition 파티션($([int64]$part.Count*512))보다 큽니다." }
    $userdata = $table | Where-Object Name -eq 'userdata'
    Write-Ok ("{0}: 시작 {1}, 크기 {2} 섹터" -f $Partition, (Format-Hex32 $part.Start), (Format-Hex32 $part.Count))

    Write-Host ''
    Write-Host "  기기의 $Partition 파티션을 아래 파일로 덮어씁니다." -ForegroundColor Yellow
    Write-Note "파일: $Image"
    Write-Note ("크기: {0:N0} bytes, SHA256 {1}" -f $size, (Get-Sha256 $Image))
    Write-Note '다른 파티션(부트로더, boot, userdata 등)은 건드리지 않습니다. 백업 super.img 로 언제든 되돌릴 수 있습니다.'
    if (-not $Yes -and -not (Confirm-Typed "$Partition 에 쓸까요?" 'FLASH')) { throw '취소했습니다.' }

    Write-Step "굽기 2/3: 256MB 조각 만들기"
    $chunks = Split-ImageChunks $Image
    foreach ($c in $chunks) {
        $c | Add-Member -NotePropertyName Lba -NotePropertyValue ([uint64]$part.Start + [uint64]($c.Offset / 512))
        $end = $c.Lba + [uint64]($c.Length / 512)
        if ($end -gt $part.Start + $part.Count) { throw "조각 $($c.Index) 가 $Partition 범위를 넘습니다." }
        if ($userdata -and $Partition -ne 'userdata' -and $c.Lba -lt $userdata.Start -and $end -gt $userdata.Start) { throw 'userdata 침범' }
    }
    Write-Ok "$($chunks.Count)개 조각"

    Write-Step "굽기 3/3: 조각별로 쓰기 (조각당 약 20초, 케이블 뽑지 마세요)"
    foreach ($c in $chunks) {
        Start-RK @([pscustomobject]@{ Name = ('{0}_p{1}' -f $Partition, $c.Index); Path = $c.Path; Address = $c.Lba; Checked = $true })
        Set-RKWriteByAddress
        if (-not (Wait-RKMode 'LOADER' 20)) { throw "Loader 연결이 끊겼습니다 (조각 $($c.Index) 앞). 지금까지 쓴 조각: $($c.Index)개. 다시 [굽기]를 실행하면 처음부터 다시 씁니다." }
        Invoke-RKButton $script:RK.Run 'Run'
        $r = Wait-RKLog -Success '(?i)Download image ok' -Failure '(?i)fail|error' -TimeoutSec 900
        if (-not $r.Ok) { throw "조각 $($c.Index) 쓰기 실패: $($r.Reason)" }
        Write-Ok ("조각 {0}/{1} → {2} ({3:N0} bytes)" -f ($c.Index + 1), $chunks.Count, (Format-Hex32 $c.Lba), $c.Length)
    }
    Remove-Item -LiteralPath $script:ChunkDir -Recurse -Force
    Write-Ok "$Partition 굽기 완료"
}

function Invoke-Flash([switch]$Yes) {
    if (-not (Test-Path -LiteralPath $script:BuildImage)) { throw "빌드 결과가 없습니다: $($script:BuildImage)  (먼저 [빌드])" }
    Write-PartitionImage -Image $script:BuildImage -Partition 'super' -Yes:$Yes
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Flash }
