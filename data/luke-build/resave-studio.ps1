$utf8 = New-Object System.Text.UTF8Encoding $false
$root = "c:\Users\jondh\OneDrive\Websites\Grace Baptist London\Website\data\luke-build"
$map = @{
  1 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\3f17f092-0815-4bdf-92e1-a5d41f258d19.txt"
  2 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\6ff4d367-0df8-4a6d-a7fa-1cc9189bc1e5.txt"
  3 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\b60ec502-4080-437f-a2a4-293da8be5a2f.txt"
  4 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\a38a4716-3f72-4294-9f49-3cd35f64c39f.txt"
  5 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\21d84657-0ac1-4cbe-b3eb-5a821fe6898d.txt"
  6 = "C:\Users\jondh\.cursor\projects\c-Users-jondh-OneDrive-Websites-Grace-Baptist-London-Website\agent-tools\f1e2bc72-5b3a-4097-824a-6cbf9979e33d.txt"
}
$all = @()
1..6 | ForEach-Object {
  $raw = [System.IO.File]::ReadAllText($map[$_])
  $start = $raw.IndexOf("{")
  $meta = $raw.LastIndexOf('{"type":"metadata"')
  $obj = $raw.Substring($start, $meta - $start).Trim() | ConvertFrom-Json
  [System.IO.File]::WriteAllText("$root\studio-live-page$_.json", $obj.result.value, $utf8)
  $parsed = $obj.result.value | ConvertFrom-Json
  $all += $parsed.rows
  Write-Output ("page $_ rows=" + $parsed.rowCount)
}
$json = $all | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText("$root\studio-live-all.json", $json, $utf8)
Write-Output ("merged=" + $all.Count)
Write-Output ("sample title=" + $all[80].title)
