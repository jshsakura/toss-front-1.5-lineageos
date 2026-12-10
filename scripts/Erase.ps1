# [userdata 삭제] 무한 부팅 방지용 데이터 초기화
# 범위는 인터넷 예시값이 아니라 지금 연결된 기기의 파티션 표(Dev Partition)에서 읽는다.
. (Join-Path $PSScriptRoot 'Common.ps1')

function Invoke-EraseUserdata([switch]$Yes) {
    Write-Step 'userdata 삭제 1/2: Loader 모드 + 파티션 표 확인'
    Start-RK   # 굽기 때 쓰던 목록(체크된 조각)이 남지 않도록 깨끗한 목록으로 다시 띄움
    Request-LoaderMode
    $table = Read-RKPartitionTable
    $u = $table | Where-Object Name -eq 'userdata'
    $last = $table | Sort-Object Start | Select-Object -Last 1
    if ($last.Name -ne 'userdata') { throw 'userdata 가 마지막 파티션이 아닙니다. 예상과 다른 기기라 중단합니다.' }
    $super = $table | Where-Object Name -eq 'super'
    if ($u.Start -lt $super.Start + $super.Count) { throw 'userdata 시작 위치가 super 와 겹칩니다. 중단합니다.' }

    Write-Host ''
    Write-Host '  userdata(토스 앱 데이터·설정 전부)를 지웁니다. 되돌릴 수 없습니다.' -ForegroundColor Yellow
    Write-Note ("Start {0}  Count {1}  (기기에서 읽은 값)" -f (Format-Hex32 $u.Start), (Format-Hex32 $u.Count))
    if (-not $Yes -and -not (Confirm-Typed '지울까요?' 'ERASE')) { throw '취소했습니다.' }

    Write-Step 'userdata 삭제 2/2: EraseLBA'
    Set-RKEdit $script:RK.StartLba (Format-Hex32 $u.Start)
    Set-RKEdit $script:RK.CountLba (Format-Hex32 $u.Count)
    Invoke-RKButton $script:RK.EraseLba 'EraseLBA'
    $r = Wait-RKLog -Success 'Erasing sectors success' -TimeoutSec 600
    if (-not $r.Ok) {
        throw "삭제 실패: $($r.Reason)`n(굽기 직후 기기가 재부팅된 상태라면 'failed to erase sectors' 가 납니다. 전원을 뽑고 Loader 모드로 다시 들어간 뒤 재시도하세요.)"
    }
    Write-Ok 'userdata 삭제 완료'
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-EraseUserdata }
