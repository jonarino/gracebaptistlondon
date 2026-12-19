$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$source = Join-Path $root "data\All-Sermons-Sorted.txt"
$raw = [System.IO.File]::ReadAllText($source)

$blocks = [regex]::Split($raw, '(?m)^=============================================\r?\n=== SERMON:')
$entries = @()
foreach ($block in $blocks) {
  if ($block -notmatch '=== DATE:') { continue }
  if ($block -notmatch '(?m)^=== DATE:\s*(.+)$') { continue }
  $dateText = $Matches[1].Trim()
  $date = [datetime]::Parse(($dateText -replace '^Sunday,\s*', ''))
  $body = $block
  $body = [regex]::Replace($body, '(?s)^.*?(?:\r?\n){2}', '', 1)
  # strip email headers if present
  if ($body -match '(?im)^Subject:\s*.+$') {
    $body = [regex]::Replace($body, '(?s)^.*?^Subject:\s*.+?\r?\n+', '')
  }
  $lines = @($body -split '\r?\n' | ForEach-Object { $_.TrimEnd() } | Where-Object { $_.Trim() -ne '' })
  $lead = ($lines | Select-Object -First 12) -join ' | '
  $entries += [pscustomobject]@{
    Date = $date.ToString('yyyy-MM-dd')
    DateText = $dateText
    LineCount = $lines.Count
    CharCount = ($lines -join "`n").Length
    Lead = $lead.Substring(0, [Math]::Min(220, $lead.Length))
    HasLukeLead = [bool]($lead -match 'Luke\s*\d')
    HasOtherBookLead = [bool]($lead -match '(?i)\b(Job|Acts|Titus|Hebrews|Psalm|1\s*Peter|1\s*Corinthians|1Corinthians|Romans|Exodus)\s*\d')
  }
}

$entries | ForEach-Object {
  "{0}`t{1}`t{2}`tLukeLead={3}`tOther={4}`t{5}" -f $_.Date, $_.LineCount, $_.CharCount, $_.HasLukeLead, $_.HasOtherBookLead, $_.Lead
}
Write-Output ("TOTAL=" + $entries.Count)
Write-Output ("LUKE_LEAD=" + @($entries | Where-Object HasLukeLead).Count)
