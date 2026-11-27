# Runs PTcW against a capture file with a local model via the Ollama HTTP API.
# ASCII only (PowerShell 5.1). Writes the card as UTF-8 without BOM.
# Example:
#   .\scripts\run_local.ps1 -Capture C:\path\erfassung.md -Model gemma3:12b -Out C:\path\karte_gemma.md
# Remote machine: -Endpoint http://HOSTNAME:11434
# macOS/Linux: run with PowerShell 7 (pwsh), same parameters.
param(
    [Parameter(Mandatory = $true)][string]$Capture,
    [Parameter(Mandatory = $true)][string]$Out,
    [string]$Model = 'gemma3:12b',
    [string]$Endpoint = 'http://127.0.0.1:11434',
    [string]$Mode = 'EXT',
    [int]$NumCtx = 32768,
    [double]$Temperature = 0.2,
    [int]$TimeoutSec = 3600
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$agent = Join-Path (Join-Path $repo 'agent') 'ptc-web.md'
$utf8 = New-Object System.Text.UTF8Encoding($false)

$raw = [System.IO.File]::ReadAllText($agent, $utf8)
$parts = $raw -split "(?m)^---\s*$", 3
if ($parts.Count -lt 3) { throw 'agent frontmatter not found' }
$system = $parts[2].Trim()
$capText = [System.IO.File]::ReadAllText($Capture, $utf8)

$user = "PTcW:$Mode`n`nObjekt: siehe Erfassungsdatei. Quelle ist ausschliesslich der folgende Text (Zitate als E1, E2 usw.). Erzeuge die vollstaendige Karte nach dem Ausgabeformat (Abschnitt 8) inklusive Fliesstext-Erklaerung je Bereich (Abschnitt 8a). Antworte auf Deutsch.`n`n=== ERFASSUNGSDATEI ===`n$capText"

$body = @{
    model    = $Model
    stream   = $false
    options  = @{ num_ctx = $NumCtx; temperature = $Temperature }
    messages = @(
        @{ role = 'system'; content = $system },
        @{ role = 'user'; content = $user }
    )
} | ConvertTo-Json -Depth 6

Write-Output ("prompt chars: system={0} user={1}" -f $system.Length, $user.Length)
$started = Get-Date
$bytes = $utf8.GetBytes($body)
$resp = Invoke-RestMethod -Uri "$Endpoint/api/chat" -Method Post -ContentType 'application/json; charset=utf-8' -Body $bytes -TimeoutSec $TimeoutSec
$elapsed = [math]::Round(((Get-Date) - $started).TotalSeconds)

$header = "<!-- model: $Model | mode: $Mode | num_ctx: $NumCtx | temperature: $Temperature | seconds: $elapsed | prompt_eval_count: $($resp.prompt_eval_count) | eval_count: $($resp.eval_count) -->`n`n"
[System.IO.File]::WriteAllText($Out, $header + $resp.message.content, $utf8)
Write-Output ("done in {0}s, tokens in={1} out={2}, wrote {3}" -f $elapsed, $resp.prompt_eval_count, $resp.eval_count, $Out)
if ($resp.prompt_eval_count -ge ($NumCtx - 64)) { Write-Output 'WARNING: prompt probably truncated, raise -NumCtx' }
