$root = "c:\Users\jondh\OneDrive\Websites\Grace Baptist London\Website"
$live = Get-Content -Raw (Join-Path $root "data\luke-build\studio-live-all.json") | ConvertFrom-Json
$ids = @("r6R_cABwRNE", "3CpS2Je6xVE", "gAbNjwIcYxE", "TkUPDROyxEI")
foreach ($id in $ids) {
  $row = @($live) | Where-Object { $_.id -eq $id } | Select-Object -First 1
  $dateIso = ([datetime]::Parse($row.date)).ToString("yyyy-MM-dd")
  $parts = $row.duration.Split(":")
  $sec = if ($parts.Count -eq 3) { [int]$parts[0]*3600 + [int]$parts[1]*60 + [int]$parts[2] } else { [int]$parts[0]*60 + [int]$parts[1] }
  $blob = $row.title + " " + $row.text
  $non = $blob -match '(?i)technical test|processing will begin|guest speaker|missionar|lifewise|from the book of Titus|Job 19|1 Peter|Lord.?s Supper|Mystery of Christmas|Thanksgiving Leftovers|To Be Continued|Hebrews|Virgin Birth|Christmas Doxology|Chorus of Hallelujahs|Babylon 2.0|Promise and Pledge|Profession and Practice|Kenosis|Resurrection at Work|Jim Young|Ben Moses|Benjamin Hill|Sermon Title|Tom Schakat|Dead to Life|raising Lazarus'
  Write-Output ("id=$id date=$dateIso sec=$sec nonLuke=$non title=$($row.title)")
  if ($non) {
    if ($blob -match '(?i)(technical test|processing will begin|guest speaker|missionar|lifewise|from the book of Titus|Job 19|1 Peter|Lord.?s Supper|Mystery of Christmas|Thanksgiving Leftovers|To Be Continued|Hebrews|Virgin Birth|Christmas Doxology|Chorus of Hallelujahs|Babylon 2.0|Promise and Pledge|Profession and Practice|Kenosis|Resurrection at Work|Jim Young|Ben Moses|Benjamin Hill|Sermon Title|Tom Schakat|Dead to Life|raising Lazarus)') {
      Write-Output ("  matched skip token: " + $Matches[1])
    }
  }
}
