# Android logical-partition (super) metadata reader.
# Reads the primary LP geometry/metadata of a super image and returns its layout.
# Used by the builder (to compute the target layout from the device's own stock super)
# and by the flasher (to validate an image before writing it).

function Get-LpMetadata {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path)

    $stream = [IO.File]::OpenRead($Path)
    try {
        $fileSize = $stream.Length
        $buf = New-Object byte[] 0x40000
        $read = $stream.Read($buf, 0, $buf.Length)
    } finally {
        $stream.Dispose()
    }
    if ($read -lt 0x4000) { throw "Too small to be a super image: $Path" }

    $g = 0x1000
    if ([Text.Encoding]::ASCII.GetString($buf, $g, 4) -ne 'gDla') {
        throw "LP geometry magic (gDla) not found at 0x1000: $Path"
    }
    $metadataMax = [BitConverter]::ToUInt32($buf, $g + 40)
    $slots = [BitConverter]::ToUInt32($buf, $g + 44)
    $blockSize = [BitConverter]::ToUInt32($buf, $g + 48)

    # Primary metadata slot 0 follows the reserved area (4 KiB) and two geometry copies (2 x 4 KiB).
    $h = 0x3000
    if ([Text.Encoding]::ASCII.GetString($buf, $h, 4) -ne '0PLA') {
        throw "LP metadata header magic (0PLA) not found at 0x3000: $Path"
    }
    $major = [BitConverter]::ToUInt16($buf, $h + 4)
    $minor = [BitConverter]::ToUInt16($buf, $h + 6)
    $headerSize = [BitConverter]::ToUInt32($buf, $h + 8)
    $tables = $h + $headerSize

    function Read-Desc([int]$offset) {
        [pscustomobject]@{
            Offset = [BitConverter]::ToUInt32($buf, $h + $offset)
            Count  = [BitConverter]::ToUInt32($buf, $h + $offset + 4)
            Size   = [BitConverter]::ToUInt32($buf, $h + $offset + 8)
        }
    }
    $pd = Read-Desc 80; $ed = Read-Desc 92; $gd = Read-Desc 104; $bd = Read-Desc 116
    function Read-Name([int]$o) { ([Text.Encoding]::ASCII.GetString($buf, $o, 36)).TrimEnd([char]0) }

    $groups = @()
    for ($i = 0; $i -lt $gd.Count; $i++) {
        $o = $tables + $gd.Offset + $i * $gd.Size
        $groups += [pscustomobject]@{ Name = (Read-Name $o); MaxSize = [BitConverter]::ToUInt64($buf, $o + 40) }
    }

    $extents = @()
    for ($i = 0; $i -lt $ed.Count; $i++) {
        $o = $tables + $ed.Offset + $i * $ed.Size
        $extents += [pscustomobject]@{
            Sectors    = [BitConverter]::ToUInt64($buf, $o)
            TargetType = [BitConverter]::ToUInt32($buf, $o + 8)
            TargetData = [BitConverter]::ToUInt64($buf, $o + 12)
        }
    }

    $partitions = @()
    $lastUsed = [uint64]0
    for ($i = 0; $i -lt $pd.Count; $i++) {
        $o = $tables + $pd.Offset + $i * $pd.Size
        $first = [BitConverter]::ToUInt32($buf, $o + 40)
        $num = [BitConverter]::ToUInt32($buf, $o + 44)
        $groupIndex = [BitConverter]::ToUInt32($buf, $o + 48)
        $sectors = [uint64]0
        for ($k = 0; $k -lt $num; $k++) {
            $e = $extents[$first + $k]
            $sectors += $e.Sectors
            if ($e.TargetType -eq 0) {
                $end = ($e.TargetData + $e.Sectors) * 512
                if ($end -gt $lastUsed) { $lastUsed = $end }
            }
        }
        $partitions += [pscustomobject]@{
            Name  = (Read-Name $o)
            Size  = [int64]($sectors * 512)
            Group = $groups[$groupIndex].Name
        }
    }

    $devices = @()
    for ($i = 0; $i -lt $bd.Count; $i++) {
        $o = $tables + $bd.Offset + $i * $bd.Size
        $devices += [pscustomobject]@{
            Name      = (Read-Name ($o + 24))
            Size      = [int64][BitConverter]::ToUInt64($buf, $o + 16)
            Alignment = [BitConverter]::ToUInt32($buf, $o + 8)
        }
    }

    [pscustomobject]@{
        Path            = $Path
        FileSize        = [int64]$fileSize
        MetadataMaxSize = $metadataMax
        MetadataSlots   = $slots
        LogicalBlock    = $blockSize
        Version         = "$major.$minor"
        Groups          = $groups
        Partitions      = $partitions
        BlockDevices    = $devices
        LastUsedByte    = [int64]$lastUsed
    }
}
