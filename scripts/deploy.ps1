# Deploys agent/ptc-web.md to the Claude agents folder. ASCII only (PowerShell 5.1).
# The repo file is canonical; the deployed copy is never edited by hand.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$src = Join-Path $repo 'agent\ptc-web.md'
$dstDir = Join-Path $env:USERPROFILE '.claude\agents'
$dst = Join-Path $dstDir 'ptc-web.md'

if (-not (Select-String -Path $src -Pattern '^name: ptc-web$' -Quiet)) { Write-Output 'frontmatter name missing'; exit 1 }

if (Test-Path $dst) {
    if ((Get-FileHash $dst).Hash -eq (Get-FileHash $src).Hash) { Write-Output "already current: $dst"; exit 0 }
    # backups must not end in .md (would be loaded as an agent)
    $stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
    Copy-Item $dst (Join-Path $dstDir "ptc-web.md.backup_$stamp.bak")
}
New-Item -ItemType Directory -Force $dstDir | Out-Null
Copy-Item $src $dst -Force
if ((Get-FileHash $dst).Hash -ne (Get-FileHash $src).Hash) { Write-Output 'hash mismatch after copy'; exit 1 }
Write-Output "deployed: $dst"
exit 0
