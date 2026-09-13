# Install: powershell -c "irm https://raw.githubusercontent.com/{{OWNER}}/{{REPO}}/main/install.ps1 | iex"
$ErrorActionPreference = 'Stop'
$App = '{{APP}}'
$Repo = '{{OWNER}}/{{REPO}}'
$Base = if ($env:INSTALL_BASE) { $env:INSTALL_BASE } else { "https://github.com/$Repo/releases/latest/download" }
$BinDir = if ($env:INSTALL_DIR) { $env:INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "Programs\$App" }
$Arch = switch ($env:PROCESSOR_ARCHITECTURE) {
  'AMD64' { 'amd64' }
  'ARM64' { 'arm64' }
  default { throw "unsupported architecture: $env:PROCESSOR_ARCHITECTURE" }
}
$Asset = "${App}_windows_$Arch.zip"
$Tmp = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $Tmp | Out-Null

function Get-File([string]$Url, [string]$OutFile) {
  if ($Url.StartsWith('file://')) { Copy-Item -LiteralPath $Url.Substring(7) -Destination $OutFile }
  else { Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing }
}

try {
  $archive = Join-Path $Tmp $Asset
  $sums = Join-Path $Tmp 'checksums.txt'
  Get-File "$Base/$Asset" $archive
  Get-File "$Base/checksums.txt" $sums
  $line = Get-Content -LiteralPath $sums | Where-Object { $_ -match "\s$([regex]::Escape($Asset))$" } | Select-Object -First 1
  if (-not $line) { throw "no checksum listed for $Asset" }
  $expected = ($line -split '\s+')[0].ToLower()
  $actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLower()
  if ($expected -ne $actual) { throw "checksum mismatch for $Asset, aborting" }
  New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
  Expand-Archive -LiteralPath $archive -DestinationPath $BinDir -Force
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (-not (($userPath -split ';') -contains $BinDir)) {
    $newPath = if ($userPath) { "$userPath;$BinDir" } else { $BinDir }
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    Write-Host "Added $BinDir to your PATH. Open a new terminal to use $App."
  }
  Write-Host "Installed $App to $BinDir"
} finally {
  Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
