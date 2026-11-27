# Local language check without any model. ASCII only (PowerShell 5.1).
# Reads lesson texts (*.en.txt, *.de.txt) from a raw folder and a glossary JSON, writes a SHORT error list
# (topic, language, kind, wrong word, correction, <= 60 chars of context). The raw texts never leave the folder.
# Usage: .\scripts\sprachpruefung_lokal.ps1 -RohDir <roh> -Glossar <glossar.json> -Out <ableitungen\fehlerliste.md>
param(
    [Parameter(Mandatory = $true)][string]$RohDir,
    [Parameter(Mandatory = $true)][string]$Glossar,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$g = [System.IO.File]::ReadAllText($Glossar, $utf8) | ConvertFrom-Json
$rows = New-Object System.Collections.ArrayList

# Quotes contain WHOLE WORDS only: cut at word boundaries, never in the middle of a word.
function Get-Context([string]$text, [int]$index, [int]$len) {
    $start = [Math]::Max(0, $index - 28)
    $end = [Math]::Min($text.Length, $index + $len + 28)
    while ($start -gt 0 -and $start -lt $index -and -not [char]::IsWhiteSpace($text[$start - 1])) { $start++ }
    while ($end -lt $text.Length -and $end -gt ($index + $len) -and -not [char]::IsWhiteSpace($text[$end])) { $end-- }
    $c = ($text.Substring($start, $end - $start) -replace '\s+', ' ').Trim()
    if ($c.Length -gt 90) {
        $cut = $c.LastIndexOf(' ', 90)
        if ($cut -gt 0) { $c = $c.Substring(0, $cut) }
    }
    return $c
}
function Get-WholeWord([string]$text, [int]$index, [int]$len) {
    $s = $index
    while ($s -gt 0 -and [char]::IsLetterOrDigit($text[$s - 1])) { $s-- }
    $e = $index + $len
    while ($e -lt $text.Length -and [char]::IsLetterOrDigit($text[$e])) { $e++ }
    return $text.Substring($s, $e - $s)
}
function Add-Row([string]$topic, [string]$lang, [string]$kind, [string]$wrong, [string]$right, [string]$ctx) {
    [void]$rows.Add([pscustomobject]@{ Thema = $topic; Sprache = $lang; Art = $kind; Fehlwort = $wrong; Korrektur = $right; Kontext = $ctx })
}

$files = Get-ChildItem -LiteralPath $RohDir -File -Filter '*.txt' | Where-Object { $_.Name -match '\.(en|de)\.txt$' } | Sort-Object Name
if (@($files).Count -eq 0) { throw 'no *.en.txt / *.de.txt files found' }

foreach ($f in $files) {
    $lang = if ($f.Name -match '\.de\.txt$') { 'de' } else { 'en' }
    $topic = $f.Name -replace '\.(en|de)\.txt$', ''
    $text = [System.IO.File]::ReadAllText($f.FullName, $utf8)
    $rules = if ($lang -eq 'de') { @($g.de_falsch) } else { @($g.en_fehler) }
    foreach ($r in $rules) {
        if (-not $r) { continue }
        $pat = if ($r.PSObject.Properties['regex'] -and $r.regex) { [string]$r.regex } else { '(?<!\p{L})' + [regex]::Escape([string]$r.wort) + '(?!\p{L})' }
        $hits = [regex]::Matches($text, $pat)
        foreach ($m in $hits) {
            if ($r.PSObject.Properties['kontext'] -and $r.kontext) {
                $w0 = [Math]::Max(0, $m.Index - 150)
                $w1 = [Math]::Min($text.Length, $m.Index + $m.Length + 150)
                if ($text.Substring($w0, $w1 - $w0) -notmatch [string]$r.kontext) { continue }
            }
            $wrong = if ($r.PSObject.Properties['wort'] -and $r.wort) { [string]$r.wort } else { $m.Value }
            Add-Row $topic $lang ([string]$r.art) $wrong ([string]$r.richtig) (Get-Context $text $m.Index $m.Length)
        }
    }
    if ($lang -eq 'de') {
        foreach ($p in @($g.de_muster)) {
            if (-not $p) { continue }
            foreach ($m in [regex]::Matches($text, [string]$p.regex, 'Multiline')) {
                $shown = if ([string]$p.art -eq 'angeklebtes Wort') { Get-WholeWord $text $m.Index $m.Length } else { $m.Value.Trim() }
                Add-Row $topic $lang ([string]$p.art) $shown ([string]$p.richtig) (Get-Context $text $m.Index $m.Length)
            }
        }
        if ($g.PSObject.Properties['sie_du']) {
            $sie = [regex]::IsMatch($text, [string]$g.sie_du.sie)
            $du = [regex]::IsMatch($text, [string]$g.sie_du.du)
            if ($sie -and $du) { Add-Row $topic $lang 'Anrede' 'Sie und du gemischt' 'einheitliche Anrede' '' }
        }
    }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('# Fehlerliste aus der lokalen Sprachpruefung')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('Erzeugt von scripts/sprachpruefung_lokal.ps1 ohne Modell, nur nach Glossar und Mustern. Kontext nur ganze Woerter, hoechstens etwa 90 Zeichen. Die Rohtexte liegen im Ordner roh und wurden nicht ausgegeben.')
[void]$sb.AppendLine('')
[void]$sb.AppendLine(('Dateien gelesen: {0}; Treffer: {1}' -f @($files).Count, $rows.Count))
[void]$sb.AppendLine('')
[void]$sb.AppendLine('| Thema | Sprache | Art | Fehlwort | Korrektur | Kontext |')
[void]$sb.AppendLine('|---|---|---|---|---|---|')
foreach ($r in ($rows | Sort-Object Thema, Sprache, Art, Fehlwort)) {
    $line = '| {0} | {1} | {2} | {3} | {4} | {5} |' -f $r.Thema, $r.Sprache, $r.Art, ($r.Fehlwort -replace '\|', '/'), ($r.Korrektur -replace '\|', '/'), ($r.Kontext -replace '\|', '/')
    [void]$sb.AppendLine($line)
}
[void]$sb.AppendLine('')
[void]$sb.AppendLine('## Treffer je Thema')
[void]$sb.AppendLine('')
foreach ($grp in ($rows | Group-Object Thema, Sprache | Sort-Object Name)) { [void]$sb.AppendLine(('- {0}: {1}' -f $grp.Name, $grp.Count)) }
[System.IO.File]::WriteAllText($Out, $sb.ToString(), $utf8)
Write-Output ("files: {0}, hits: {1}, wrote {2}" -f @($files).Count, $rows.Count, $Out)
