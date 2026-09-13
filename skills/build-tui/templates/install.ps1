# Install: powershell -c "irm https://raw.githubusercontent.com/{{OWNER}}/{{REPO}}/main/install.ps1 | iex"
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$App = '{{APP}}'
$Repo = '{{OWNER}}/{{REPO}}'
# Release naming: the only lines to change for a non-GoReleaser tool.
function Get-AssetName([string]$Arch) { "${App}_windows_$Arch.zip" }
function Get-SumsName([string]$Asset) { 'checksums.txt' }

$Prefix = $App.ToUpper().Replace('-', '_')
$Base = [Environment]::GetEnvironmentVariable("${Prefix}_INSTALL_BASE")
if (-not $Base) { $Base = "https://github.com/$Repo/releases/latest/download" }
$BinDir = [Environment]::GetEnvironmentVariable("${Prefix}_INSTALL_DIR")
if (-not $BinDir) { $BinDir = Join-Path $env:LOCALAPPDATA "Programs\$App" }
# keep in sync with release targets
$Arch = switch ($env:PROCESSOR_ARCHITECTURE) {
  'AMD64' { 'amd64' }
  'ARM64' { 'arm64' }
  default { throw "unsupported architecture: $env:PROCESSOR_ARCHITECTURE" }
}
$Asset = Get-AssetName $Arch
$Sums = Get-SumsName $Asset
$Tmp = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $Tmp | Out-Null

function Get-File([string]$Url, [string]$OutFile) {
  if ($Url.StartsWith('file://')) { Copy-Item -LiteralPath $Url.Substring(7) -Destination $OutFile }
  else { Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing }
}

try {
  $archive = Join-Path $Tmp $Asset
  $sumsFile = Join-Path $Tmp 'sums'
  Get-File "$Base/$Asset" $archive
  Get-File "$Base/$Sums" $sumsFile
  $line = Get-Content -LiteralPath $sumsFile | Where-Object { $_ -match "\s\*?$([regex]::Escape($Asset))$" } | Select-Object -First 1
  if (-not $line) { throw "no checksum listed for $Asset" }
  $expected = ($line -split '\s+')[0].ToLower()
  $actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLower()
  if ($expected -ne $actual) { throw "checksum mismatch for $Asset, aborting" }
  $extracted = Join-Path $Tmp 'x'
  Expand-Archive -LiteralPath $archive -DestinationPath $extracted
  $exe = Get-ChildItem -LiteralPath $extracted -Recurse -Filter "$App.exe" | Select-Object -First 1
  if (-not $exe) { throw "$App.exe not found in $Asset" }
  New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
  Copy-Item -LiteralPath $exe.FullName -Destination $BinDir -Force
  # Raw registry value, so %VAR% entries in the user PATH survive.
  $userPath = (Get-Item -LiteralPath 'HKCU:\Environment').GetValue('Path', '', 'DoNotExpandEnvironmentNames')
  if (-not (($userPath -split ';') -contains $BinDir)) {
    $newPath = if ($userPath) { "$userPath;$BinDir" } else { $BinDir }
    Set-ItemProperty -LiteralPath 'HKCU:\Environment' -Name Path -Value $newPath -Type ExpandString
    [Environment]::SetEnvironmentVariable("${Prefix}_INSTALL_NOTIFY", $null, 'User') # broadcasts the environment change
    Write-Host "Added $BinDir to your PATH. Open a new terminal to use $App."
  }
  Write-Host "Installed $App to $BinDir"
} finally {
  Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
