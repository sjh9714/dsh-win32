# dsh-win32 one-line installer for Windows.
#   irm https://raw.githubusercontent.com/sjh9714/dsh-win32/master/install.ps1 | iex
# Checks Node, then runs the current DSH doctor and desktop shortcut setup.
$ErrorActionPreference = 'Stop'

$nodeRange = '^24.22.3 || >=26.13.1'
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
  Write-Host "Current DSH needs Node.js $nodeRange. Install it first:" -ForegroundColor Yellow
  Write-Host '  winget install OpenJS.NodeJS.LTS'
  exit 1
}
$version = (& node --version).TrimStart('v')
# This shortcut launches the current DSH, whose engine is stricter than the CLI's.
$supported = $version -match '^\d+\.\d+\.\d+$' -and (
  ([version]$version).Major -eq 24 -and [version]$version -ge [version]'24.22.3' -or
  [version]$version -ge [version]'26.13.1'
)
if (-not $supported) {
  Write-Host "Node $version found, but current DSH needs $nodeRange. Upgrade:" -ForegroundColor Yellow
  Write-Host '  winget install OpenJS.NodeJS.LTS'
  exit 1
}

Write-Host 'Running dsh-win32 setup (official DSH checks + shortcut)...'
npx --yes dsh-win32@latest setup
if ($LASTEXITCODE -ne 0) {
  Write-Host ''
  Write-Host 'setup failed (see the error above). Please report it: https://github.com/sjh9714/dsh-win32/issues' -ForegroundColor Yellow
  exit 1
}
Write-Host ''
Write-Host 'Done. Start DeepSeek Harness with the desktop shortcut or: npx @deepseek-ai/dsh web'
Write-Host 'https://github.com/sjh9714/dsh-win32  (docs, known Windows traps, and where to report what broke)'
