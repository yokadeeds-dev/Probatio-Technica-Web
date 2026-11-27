# Derives a SHORT summary (scores, key metrics, failed audit ids, hosts) from Lighthouse JSON reports.
# Writes no page content. ASCII only (PowerShell 5.1).
# Usage: .\scripts\lh_ableiten.ps1 -Reports <report1.json>,<report2.json> -Out <ableitungen\lighthouse.md>
param(
    [Parameter(Mandatory = $true)][string[]]$Reports,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
# powershell -File passes a comma list as ONE string: split it here
$Reports = @($Reports | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$utf8 = New-Object System.Text.UTF8Encoding($false)
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('# Lighthouse-Ableitung (nur Kennzahlen)')
[void]$sb.AppendLine('')
foreach ($rp in $Reports) {
    $j = [System.IO.File]::ReadAllText($rp, $utf8) | ConvertFrom-Json
    $form = if ($j.configSettings.formFactor) { [string]$j.configSettings.formFactor } else { 'unknown' }
    [void]$sb.AppendLine(('## {0} ({1}, Lighthouse {2})' -f (Split-Path $rp -Leaf), $form, $j.lighthouseVersion))
    [void]$sb.AppendLine('')
    $err = if ($j.runtimeError -and $j.runtimeError.code) { [string]$j.runtimeError.code } else { 'keiner' }
    [void]$sb.AppendLine(('Laufzeitfehler: {0}; Warnungen: {1}' -f $err, @($j.runWarnings).Count))
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| Kategorie | Score |')
    [void]$sb.AppendLine('|---|---|')
    foreach ($c in $j.categories.PSObject.Properties) {
        $s = if ($null -ne $c.Value.score) { [string][int]($c.Value.score * 100) } else { 'n/a' }
        [void]$sb.AppendLine(('| {0} | {1} |' -f $c.Name, $s))
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| Messwert | Wert |')
    [void]$sb.AppendLine('|---|---|')
    foreach ($k in 'first-contentful-paint', 'largest-contentful-paint', 'total-blocking-time', 'cumulative-layout-shift', 'speed-index', 'interactive', 'server-response-time', 'total-byte-weight') {
        $a = $j.audits.$k
        if ($a -and $null -ne $a.numericValue) {
            [void]$sb.AppendLine(('| {0} | {1} |' -f $k, [Math]::Round([double]$a.numericValue, 3).ToString($inv)))
        }
    }
    [void]$sb.AppendLine('')
    $failed = @()
    foreach ($c in $j.categories.PSObject.Properties) {
        foreach ($ref in $c.Value.auditRefs) {
            $a = $j.audits.($ref.id)
            if ($a -and $null -ne $a.score -and $a.score -lt 0.9 -and $a.scoreDisplayMode -in 'binary', 'numeric') { $failed += ('{0}:{1}({2})' -f $c.Name, $ref.id, ([Math]::Round([double]$a.score, 2)).ToString($inv)) }
        }
    }
    [void]$sb.AppendLine('Durchgefallen (Score unter 0,9), nur IDs: ' + ($failed -join ', '))
    [void]$sb.AppendLine('')
    $hosts = @{}
    $items = $j.audits.'network-requests'.details.items
    foreach ($it in @($items)) { try { $h = ([uri]$it.url).Host; if ($h) { $hosts[$h] = 1 + [int]$hosts[$h] } } catch { } }
    [void]$sb.AppendLine(('Anfragen: {0}; Hosts (Anzahl): {1}' -f @($items).Count, (($hosts.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $_.Key + ' ' + $_.Value }) -join ', ')))
    [void]$sb.AppendLine('')
}
[System.IO.File]::WriteAllText($Out, $sb.ToString(), $utf8)
Write-Output ("wrote " + $Out)
