# Appends one PTcW run to the data-path log (PTcW spec section 8b). ASCII only (PowerShell 5.1).
# The log stays local: logs\ptcw\ is ignored by git. It records WHICH data went WHERE, never the content.
# Usage:  .\scripts\log_run.ps1 -InputFile entry.json
#         .\scripts\log_run.ps1 -Show            (print the last 5 entries)
# Input file: UTF-8 JSON, see scripts\log_entry.example.json
param(
    [string]$InputFile,
    [string]$LogDir,
    [switch]$Show
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
if (-not $LogDir) { $LogDir = Join-Path (Join-Path $repo 'logs') 'ptcw' }
$utf8 = New-Object System.Text.UTF8Encoding($false)
$jsonl = Join-Path $LogDir 'datenwege.jsonl'
$md = Join-Path $LogDir 'verlauf.md'

if ($Show) {
    if (-not (Test-Path -LiteralPath $md)) { Write-Output 'no log yet'; exit 0 }
    $t = [System.IO.File]::ReadAllText($md, $utf8)
    $parts = $t -split "(?m)^## "
    $parts | Select-Object -Last 5 | ForEach-Object { if ($_.Trim()) { "## " + $_ } }
    exit 0
}
if (-not $InputFile) { throw 'give -InputFile or -Show' }

$e = [System.IO.File]::ReadAllText($InputFile, $utf8) | ConvertFrom-Json
$required = 'modus','objekt','datenwege_plan','schritte','modell','eigene_wirkung','personenbezug','zugangsdaten','abweichungen','ablage','weitergabe','offene_loeschpunkte'
$missing = @()
foreach ($k in $required) { if (-not $e.PSObject.Properties[$k]) { $missing += $k } }
if ($missing.Count -gt 0) { throw ('missing fields: ' + ($missing -join ', ')) }

New-Item -ItemType Directory -Force $LogDir | Out-Null
$date = if ($e.PSObject.Properties['datum']) { [string]$e.datum } else { Get-Date -Format 'yyyy-MM-dd' }
$n = 0
if (Test-Path -LiteralPath $jsonl) {
    $n = @(Select-String -LiteralPath $jsonl -Pattern ('"datum":"' + $date + '"') -SimpleMatch:$false).Count
}
$id = 'PTcW-{0}-{1:00}' -f $date.Replace('-', ''), ($n + 1)
$e | Add-Member -NotePropertyName datum -NotePropertyValue $date -Force
$e | Add-Member -NotePropertyName run_id -NotePropertyValue $id -Force
$e | Add-Member -NotePropertyName protokolliert_am -NotePropertyValue (Get-Date -Format 's') -Force

[System.IO.File]::AppendAllText($jsonl, (($e | ConvertTo-Json -Depth 8 -Compress) + "`n"), $utf8)

$sb = New-Object System.Text.StringBuilder
function Add-Line([string]$s) { [void]$sb.AppendLine($s) }
function Add-Items([string]$title, $items) {
    Add-Line ("**" + $title + "**")
    $arr = @($items)
    if ($arr.Count -eq 0 -or ($arr.Count -eq 1 -and -not $arr[0])) { Add-Line '- keine'; return }
    foreach ($i in $arr) {
        if ($i -is [string]) { Add-Line ("- " + $i) }
        else { Add-Line ("- " + (($i.PSObject.Properties | ForEach-Object { $_.Name + ': ' + $_.Value }) -join ' | ')) }
    }
}
Add-Line ("## " + $id + " | " + $date + " | " + $e.modus + " | " + $e.objekt)
if ($e.PSObject.Properties['nachgetragen'] -and $e.nachgetragen) { Add-Line '*nachgetragen (Protokoll erst nach dem Lauf angelegt)*' }
if ($e.PSObject.Properties['uhrzeit']) { Add-Line ("Zeit: " + $e.uhrzeit) }
if ($e.PSObject.Properties['karte']) { Add-Line ("Karte: " + $e.karte) }
Add-Line ''
Add-Items 'Datenwege-Plan' $e.datenwege_plan
Add-Items 'Schritte' $e.schritte
Add-Line ''
Add-Line ("**Modellweg:** " + (($e.modell.PSObject.Properties | ForEach-Object { $_.Name + ': ' + $_.Value }) -join ' | '))
Add-Items 'Eigene Wirkung der Pruefung' $e.eigene_wirkung
Add-Line ''
Add-Line ("**Personenbezug:** " + $e.personenbezug)
Add-Line ("**Zugangsdaten:** " + $e.zugangsdaten)
Add-Items 'Abweichungen' $e.abweichungen
Add-Items 'Ablage' $e.ablage
Add-Items 'Weitergabe' $e.weitergabe
Add-Items 'Offene Loeschpunkte' $e.offene_loeschpunkte
Add-Line ''
[System.IO.File]::AppendAllText($md, $sb.ToString() + "`n", $utf8)
Write-Output ("logged " + $id + " -> " + $LogDir)
