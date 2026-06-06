param(
  [Parameter(Mandatory = $true)]
  [string]$ExePath
)

if (!(Test-Path $ExePath)) {
  throw "Built executable not found: $ExePath"
}

$bytes = [System.IO.File]::ReadAllBytes($ExePath)
if ($bytes.Length -lt 0x40) {
  throw "File is too small to be a valid Windows executable: $ExePath"
}

$mz = [System.Text.Encoding]::ASCII.GetString($bytes, 0, 2)
if ($mz -ne "MZ") {
  throw "Invalid executable signature for $ExePath. Expected MZ, got $mz"
}

$peOffset = [BitConverter]::ToInt32($bytes, 0x3C)
if ($peOffset -lt 0 -or $bytes.Length -lt ($peOffset + 94)) {
  throw "Invalid PE header offset in $ExePath"
}

$pe = [System.Text.Encoding]::ASCII.GetString($bytes, $peOffset, 4)
if ($pe -ne "PE`0`0") {
  throw "Invalid PE signature for $ExePath"
}

$optionalHeaderOffset = $peOffset + 24
$subsystem = [BitConverter]::ToUInt16($bytes, $optionalHeaderOffset + 68)

if ($subsystem -ne 2) {
  throw "Expected Windows GUI subsystem (2), got $subsystem. The app may open a console window on startup."
}

Write-Host "Verified Windows GUI subsystem for $ExePath"
