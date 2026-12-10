# 공통 모듈: 경로, 로그, 다운로드, RKDevTool 자동 조작, 파티션 표 읽기
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$script:Root       = Split-Path -Parent $PSScriptRoot
$script:Work       = Join-Path $script:Root 'work'
$script:Downloads  = Join-Path $script:Work 'downloads'
$script:ToolsDir   = Join-Path $script:Work 'tools'
$script:RKDir      = Join-Path $script:ToolsDir 'RKDevTool_Release_v2.96'
$script:RKExe      = Join-Path $script:RKDir 'RKDevTool.exe'
$script:DriverDir  = Join-Path $script:ToolsDir 'DriverAssitant_v5.14'
$script:LoaderBin  = Join-Path $script:ToolsDir 'rk3399_loader_v1.30.130.bin'
$script:BackupDir  = Join-Path $script:Work 'backup'
$script:ChunkDir   = Join-Path $script:Work 'chunks'
$script:BuilderDir = Join-Path $script:Root 'builder'
$script:BuildImage = Join-Path $script:BuilderDir 'output\super_PLF02WH_lineage18.1_gapps_pico.img'
$script:LogFile    = Join-Path $script:Work 'toolkit.log'
New-Item -ItemType Directory -Force -Path $script:Work | Out-Null

. (Join-Path $script:BuilderDir 'LpMetadata.ps1')

# 공식 배포처 + 고정 SHA-256
$script:Pinned = [ordered]@{
    RKDevTool = [ordered]@{
        File   = 'RKDevTool_Release_v2.96_zh.zip'
        Url    = 'https://dl.radxa.com/tools/windows/RKDevTool_Release_v2.96_zh.zip'
        Sha256 = '9778640D5F7C5AA98C1CF6413A380A74E61186C5B512BDB4FE3AC07CD8A368FB'
    }
    Driver = [ordered]@{
        File   = 'DriverAssitant_v5.14.zip'
        Url    = 'https://dl.radxa.com/tools/windows/DriverAssitant_v5.14.zip'
        Sha256 = 'FFC71CCF8AA40AFE74B485393DC5572E431B6ECC84B13EEE5360907C7EC84276'
    }
    Loader = [ordered]@{
        File   = 'rk3399_loader_v1.30.130.bin'
        Url    = 'https://raw.githubusercontent.com/radxa/rkbin/69de99907a4b51e4012c704502d234ea3c0f0423/bin/rk33/rk3399_loader_v1.30.130.bin'
        Sha256 = '95BF10645DE5E8B938E5A1511439731A534411E2870B5D409974CDF1C290843D'
    }
}

# ---------------------------------------------------------------- 출력/로그
function Write-Log([string]$Text) {
    $line = "{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Text
    Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8
}
function Write-Step([string]$Text) { Write-Host "▶ $Text" -ForegroundColor Cyan;   Write-Log "STEP $Text" }
function Write-Ok([string]$Text)   { Write-Host "✔ $Text" -ForegroundColor Green;  Write-Log "OK   $Text" }
function Write-Warn2([string]$Text){ Write-Host "⚠ $Text" -ForegroundColor Yellow; Write-Log "WARN $Text" }
function Write-Fail([string]$Text) { Write-Host "✖ $Text" -ForegroundColor Red;    Write-Log "FAIL $Text" }
function Write-Note([string]$Text) { Write-Host "  $Text" }

function Wait-Enter([string]$Text = '준비되면 Enter를 누르세요') { [void](Read-Host "  $Text") }

function Confirm-Typed([string]$Prompt, [string]$Word) {
    $answer = Read-Host "  $Prompt (계속하려면 $Word 입력)"
    return ($answer -ceq $Word)
}

# ---------------------------------------------------------------- 다운로드/해시
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant() }

function Get-PinnedFile([string]$Key) {
    $info = $script:Pinned[$Key]
    New-Item -ItemType Directory -Force -Path $script:Downloads | Out-Null
    $dest = Join-Path $script:Downloads $info.File
    if ((Test-Path -LiteralPath $dest) -and (Get-Sha256 $dest) -eq $info.Sha256) { return $dest }
    Write-Step "다운로드: $($info.File)"
    & curl.exe --fail --location --retry 3 --silent --show-error --output $dest $info.Url
    if ($LASTEXITCODE -ne 0) { throw "다운로드 실패: $($info.Url)" }
    $actual = Get-Sha256 $dest
    if ($actual -ne $info.Sha256) {
        Remove-Item -LiteralPath $dest -Force
        throw "해시 불일치: $($info.File)`n기대값 $($info.Sha256)`n실제값 $actual"
    }
    Write-Ok "$($info.File) 해시 확인"
    return $dest
}

# ---------------------------------------------------------------- Win32 (RKDevTool 조작)
if (-not ('TFRK' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class TFRK {
    public delegate bool EP(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EP cb, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, EP cb, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern int GetDlgCtrlID(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetParent(IntPtr h);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, string l);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, StringBuilder l);

    static string Text(IntPtr h) { var sb = new StringBuilder(1024); GetWindowText(h, sb, 1024); return sb.ToString(); }
    static string Cls(IntPtr h) { var sb = new StringBuilder(128); GetClassName(h, sb, 128); return sb.ToString(); }

    public static IntPtr MainWindow(uint pid) {
        IntPtr f = IntPtr.Zero;
        EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p);
            if (p == pid && IsWindowVisible(h) && Text(h).StartsWith("RKDevTool v")) { f = h; return false; } return true; }, IntPtr.Zero);
        return f;
    }
    public static IntPtr Control(IntPtr main, int id) {
        IntPtr f = IntPtr.Zero;
        EnumChildWindows(main, (h, l) => { if (GetDlgCtrlID(h) == id) { f = h; return false; } return true; }, IntPtr.Zero);
        return f;
    }
    public static IntPtr ControlByClass(IntPtr main, string cls) {
        IntPtr f = IntPtr.Zero;
        EnumChildWindows(main, (h, l) => { if (Cls(h) == cls) { f = h; return false; } return true; }, IntPtr.Zero);
        return f;
    }
    public static string ControlText(IntPtr main, int id) { var h = Control(main, id); return h == IntPtr.Zero ? null : Text(h); }
    public static bool IsVisible(IntPtr h) { return IsWindowVisible(h); }
    public static string EditText(IntPtr h) { var sb = new StringBuilder(2048); SendMessage(h, 0x000D, (IntPtr)2048, sb); return sb.ToString(); }
    public static void SetEditText(IntPtr h, string s) { SendMessage(h, 0x000C, IntPtr.Zero, s); }
    public static int GetCheck(IntPtr h) { return (int)SendMessage(h, 0x00F0, IntPtr.Zero, IntPtr.Zero); }
    public static void ClickButton(IntPtr h) { SendMessage(h, 0x00F5, IntPtr.Zero, IntPtr.Zero); }
    public static bool Press(IntPtr main, int id, string expected) {
        var b = Control(main, id);
        if (b == IntPtr.Zero) return false;
        if (expected != null && Text(b) != expected) return false;
        return PostMessage(GetParent(b), 0x0111, (IntPtr)id, b);   // WM_COMMAND / BN_CLICKED
    }
    public static string[] ListBoxLines(IntPtr lb) {
        int n = (int)SendMessage(lb, 0x018B, IntPtr.Zero, IntPtr.Zero);   // LB_GETCOUNT
        var o = new List<string>();
        for (int i = 0; i < n; i++) { var sb = new StringBuilder(2048); SendMessage(lb, 0x0189, (IntPtr)i, sb); o.Add(sb.ToString()); }
        return o.ToArray();
    }
    public static IntPtr[] Popups(uint pid) {
        var o = new List<IntPtr>();
        EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p);
            if (p == pid && IsWindowVisible(h) && Cls(h) == "#32770" && !Text(h).StartsWith("RKDevTool v")) o.Add(h); return true; }, IntPtr.Zero);
        return o.ToArray();
    }
    public static string PopupText(IntPtr h) {
        var o = new List<string>();
        EnumChildWindows(h, (c, l) => { if (Cls(c) == "Static") { var t = Text(c); if (t.Length > 0) o.Add(t); } return true; }, IntPtr.Zero);
        return string.Join(" ", o.ToArray());
    }
    public static bool PopupHasButton(IntPtr h, int id) { return Control(h, id) != IntPtr.Zero; }
    public static void PopupCommand(IntPtr h, int id) { PostMessage(h, 0x0111, (IntPtr)id, IntPtr.Zero); }
}
'@
}

# RKDevTool 컨트롤 ID (v2.96)
$script:RK = @{
    Status = 1004; Log = 1003; Grid = 'CVirtualGridCtrl'
    Run = 1006; DevPartition = 1052; WriteByAddress = 1062
    BootPath = 1025; DownloadBoot = 1027; TestDevice = 1032; ExportImage = 1033
    StartLba = 1035; CountLba = 1039; GoMaskrom = 1050; ReadCapability = 1051; EraseLba = 1054
}

function Get-RKProcess { Get-Process -Name RKDevTool -ErrorAction SilentlyContinue | Select-Object -First 1 }
function Stop-RK { Get-Process -Name RKDevTool -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 800 }

function Get-RKMain {
    $p = Get-RKProcess
    if (-not $p) { throw 'RKDevTool이 실행 중이 아닙니다.' }
    $h = [TFRK]::MainWindow([uint32]$p.Id)
    if ($h -eq [IntPtr]::Zero) { throw 'RKDevTool 창을 찾지 못했습니다.' }
    return $h
}

# RKDevTool config.cfg 생성
#   헤더: "CFG\0" | u16 0x1D | SYSTEMTIME(16) | u8 항목수 | u32 항목시작(0x1D) | u16 항목크기(0x262)
#   항목: u16 0x262 | 이름 UTF-16 0x50바이트 | 경로 UTF-16 0x208바이트 | u32 주소(LBA) | u32 체크(1/0)
#   주의: 항목 수 바이트와 실제 항목 수가 다르면 RKDevTool이 죽고,
#         2GB급 파일 경로가 들어 있으면 시작할 때 "内存不足"(메모리 부족)로 목록이 비어 버린다.
function New-RKConfigBytes([object[]]$Items) {
    if ($Items.Count -lt 1 -or $Items.Count -gt 255) { throw '항목 수가 잘못됐습니다.' }
    $ms = New-Object IO.MemoryStream
    $bw = New-Object IO.BinaryWriter($ms)
    $bw.Write([byte[]](0x43, 0x46, 0x47, 0x00)); $bw.Write([uint16]0x1D)
    $n = Get-Date
    foreach ($v in @($n.Year, $n.Month, [int]$n.DayOfWeek, $n.Day, $n.Hour, $n.Minute, $n.Second, $n.Millisecond)) { $bw.Write([uint16]$v) }
    $bw.Write([byte]$Items.Count); $bw.Write([uint32]0x1D); $bw.Write([uint16]0x262)
    foreach ($it in $Items) {
        $item = New-Object byte[] 0x262
        [BitConverter]::GetBytes([uint16]0x262).CopyTo($item, 0)
        $name = [Text.Encoding]::Unicode.GetBytes([string]$it.Name)
        $path = [Text.Encoding]::Unicode.GetBytes([string]$it.Path)
        if ($name.Length -ge 0x50 -or $path.Length -ge 0x208) { throw "이름/경로가 너무 깁니다: $($it.Path)" }
        $name.CopyTo($item, 2); $path.CopyTo($item, 2 + 0x50)
        [BitConverter]::GetBytes([uint32]$it.Address).CopyTo($item, 2 + 0x50 + 0x208)
        [BitConverter]::GetBytes([uint32]$(if ($it.Checked) { 1 } else { 0 })).CopyTo($item, 2 + 0x50 + 0x208 + 4)
        $bw.Write($item)
    }
    $bw.Flush(); return $ms.ToArray()
}

# RKDevTool을 지정한 목록으로 새로 띄운다. 목록 첫 줄에는 항상 "체크 안 된 Loader 줄"을 둔다.
# (Loader 줄이 아예 없으면 Run 때 "Creating image object failed"가 난다. 체크를 안 했으므로 기기에 쓰이지 않는다.)
function Start-RK([object[]]$Items = @()) {
    if (-not (Test-Path -LiteralPath $script:RKExe)) { throw 'RKDevTool이 없습니다. 메뉴의 [준비]부터 실행하세요.' }
    $all = @([pscustomobject]@{ Name = 'Loader'; Path = $script:LoaderBin; Address = 0; Checked = $false }) + @($Items)
    Stop-RK
    [IO.File]::WriteAllBytes((Join-Path $script:RKDir 'config.cfg'), (New-RKConfigBytes $all))
    Start-Process -FilePath $script:RKExe -WorkingDirectory $script:RKDir | Out-Null
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt 30) {
        Start-Sleep -Milliseconds 500
        $p = Get-RKProcess
        if (-not $p) { throw 'RKDevTool이 바로 종료됐습니다 (config.cfg 형식 문제).' }
        $pops = [TFRK]::Popups([uint32]$p.Id)
        if ($pops.Count -gt 0) { throw "RKDevTool 시작 중 오류 창: $([TFRK]::PopupText($pops[0]))" }
        $h = [TFRK]::MainWindow([uint32]$p.Id)
        if ($h -ne [IntPtr]::Zero) {
            $grid = [TFRK]::ControlByClass($h, $script:RK.Grid)
            if ($grid -ne [IntPtr]::Zero -and [TFRK]::IsVisible($grid)) { Start-Sleep -Milliseconds 800; return }
        }
    }
    throw 'RKDevTool 창이 제대로 뜨지 않았습니다.'
}

function Get-RKStatus { [string][TFRK]::ControlText((Get-RKMain), $script:RK.Status) }
function Get-RKLog { @([TFRK]::ListBoxLines([TFRK]::Control((Get-RKMain), $script:RK.Log))) }

function Invoke-RKButton([int]$Id, [string]$Expected) {
    if (-not [TFRK]::Press((Get-RKMain), $Id, $Expected)) { throw "버튼을 찾지 못했습니다: $Expected" }
}

function Set-RKEdit([int]$Id, [string]$Value) {
    $e = [TFRK]::Control((Get-RKMain), $Id)
    [TFRK]::SetEditText($e, $Value)
    if ([TFRK]::EditText($e) -ne $Value) { throw "입력값 확인 실패 (ID $Id): $Value" }
}

function Set-RKWriteByAddress {
    $c = [TFRK]::Control((Get-RKMain), $script:RK.WriteByAddress)
    if ([TFRK]::GetCheck($c) -ne 1) { [TFRK]::ClickButton($c) }
    if ([TFRK]::GetCheck($c) -ne 1) { throw 'Write by Address 체크 실패' }
}

function Get-RKPopups {
    $p = Get-RKProcess; if (-not $p) { return @() }
    @([TFRK]::Popups([uint32]$p.Id) | ForEach-Object { [pscustomobject]@{ Handle = $_; Text = [TFRK]::PopupText($_) } })
}

# 알려진 무해한 팝업만 닫는다. 나머지는 돌려준다.
function Close-RKPopups([string]$AllowPattern) {
    $left = @()
    foreach ($pp in Get-RKPopups) {
        if ($pp.Text -match 'update image download address') {
            [TFRK]::PopupCommand($pp.Handle, 7)   # 아니요 (가이드와 동일)
        } elseif ($AllowPattern -and $pp.Text -match $AllowPattern) {
            [TFRK]::PopupCommand($pp.Handle, 2); [TFRK]::PopupCommand($pp.Handle, 1)
        } else { $left += $pp }
        Start-Sleep -Milliseconds 300
    }
    return $left
}

# 로그를 보며 결과를 기다린다. RKDevTool은 동작마다 로그를 지우고 새로 쓴다.
function Wait-RKLog([string]$Success, [string]$Failure = '(?i)fail|error', [int]$TimeoutSec = 120, [string]$AllowPopup) {
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec) {
        Start-Sleep -Milliseconds 700
        $left = @(Close-RKPopups $AllowPopup)
        if ($left.Count -gt 0) { return [pscustomobject]@{ Ok = $false; Reason = "오류 창: $($left[0].Text)"; Log = @(Get-RKLog) } }
        $log = @(Get-RKLog); $joined = $log -join "`n"
        if ($joined -match $Failure) { return [pscustomobject]@{ Ok = $false; Reason = ($log | Select-Object -Last 3) -join ' | '; Log = $log } }
        if ($joined -match $Success) { return [pscustomobject]@{ Ok = $true; Reason = ''; Log = $log } }
    }
    return [pscustomobject]@{ Ok = $false; Reason = '시간 초과'; Log = @(Get-RKLog) }
}

# ---------------------------------------------------------------- 기기 상태
function Get-RockusbDevices {
    @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_2207|VID_0000&PID_0002' })
}

# RKDevTool 하단 상태가 원하는 모드가 될 때까지 기다린다. ('LOADER' / 'MASKROM' / 'LOADER|MASKROM')
function Wait-RKMode([string]$Mode, [int]$TimeoutSec = 120) {
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec) {
        $s = ''
        try { $s = Get-RKStatus } catch { }
        if ($s -match "Found One ($Mode) Device") { return $Matches[1] }
        Start-Sleep -Seconds 1
    }
    return $null
}

function Show-LoaderHowTo {
    Write-Host ''
    Write-Host '  ── Loader 모드 들어가는 법 ──' -ForegroundColor Yellow
    Write-Note '1. 기기를 끕니다. (켜져 있으면 전원 버튼을 길게 눌러 끄거나 C타입 전원을 뽑았다 다시 꽂기)'
    Write-Note '2. 하판 뚜껑을 열고 5핀(마이크로 USB) 데이터 케이블을 PC에 연결합니다.'
    Write-Note '   AMD 메인보드라면 USB 2.0 포트나 USB 허브를 권장합니다 (MaskROM 인식 문제).'
    Write-Note '3. 초기화 버튼을 누른 채로 전원 버튼을 누릅니다.'
    Write-Note '   이 창에 Loader 인식이 뜨면 버튼을 뗍니다. (토스 로고가 뜨면 실패 → 1번부터 다시)'
    Write-Host ''
}

# Loader 모드가 될 때까지 안내 + 대기
function Request-LoaderMode([string]$Why = '') {
    if (-not (Get-RKProcess)) { Start-RK }
    while ($true) {
        $m = Wait-RKMode 'LOADER' 2
        if ($m) { Write-Ok 'Loader 모드 인식'; return }
        if ($Why) { Write-Note $Why }
        Show-LoaderHowTo
        Write-Note '기다리는 중... (최대 3분)'
        $m = Wait-RKMode 'LOADER' 180
        if ($m) { Write-Ok 'Loader 모드 인식'; return }
        $pnp = Get-RockusbDevices
        if (@($pnp | Where-Object { $_.InstanceId -match 'PID_0006' }).Count) {
            Write-Warn2 '기기가 일반 부팅(PID_0006)으로 연결돼 있습니다. 초기화 버튼을 누른 채 전원을 꽂아야 합니다.'
        } elseif ($pnp.Count -eq 0) {
            Write-Warn2 'PC에서 기기가 전혀 안 보입니다. 데이터 케이블(충전 전용 X)과 포트를 확인하세요.'
        }
        Wait-Enter '다시 시도하려면 Enter'
    }
}

# ---------------------------------------------------------------- 파티션 표
# Dev Partition 버튼으로 기기의 GPT 파티션 표를 읽는다 (Loader/MaskROM+로더 상태).
function Read-RKPartitionTable {
    Invoke-RKButton $script:RK.DevPartition 'Dev  Partition'
    $r = Wait-RKLog -Success '(?m)userdata\s*$' -TimeoutSec 30 -AllowPopup 'did not find match partition|Reading partition table success'
    Start-Sleep -Seconds 1; [void](Close-RKPopups 'did not find match partition|Reading partition table success')
    if (-not $r.Ok) { throw "파티션 표 읽기 실패: $($r.Reason)" }
    $table = @()
    foreach ($line in $r.Log) {
        if ($line -match '^\s*\d+\s+0x([0-9a-fA-F]+)\s+0x([0-9a-fA-F]+)\s+(\S+)\s*$') {
            $table += [pscustomobject]@{ Name = $Matches[3]; Start = [Convert]::ToUInt64($Matches[1], 16); Count = [Convert]::ToUInt64($Matches[2], 16) }
        }
    }
    foreach ($need in 'boot', 'super', 'userdata') {
        if (-not ($table | Where-Object Name -eq $need)) { throw "파티션 표에 $need 가 없습니다. PLF02WH가 맞는지 확인하세요." }
    }
    return $table
}

function Format-Hex32([uint64]$v) { '0x{0:X8}' -f $v }
