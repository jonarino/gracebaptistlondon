param(
  [Parameter(Mandatory = $true)][string]$SourceFile,
  [Parameter(Mandatory = $true)][string]$DestFile
)

$raw = Get-Content -Raw $SourceFile
$start = $raw.IndexOf('{')
$meta = $raw.LastIndexOf('{"type":"metadata"')
if ($meta -lt 0) { $meta = $raw.Length }
$firstObj = $raw.Substring($start, $meta - $start).Trim()
$obj = $firstObj | ConvertFrom-Json
$inner = $obj.result.value
Set-Content -Encoding utf8 -Path $DestFile -Value $inner
$parsed = $inner | ConvertFrom-Json
Write-Output ("saved rows=" + $parsed.rowCount + " footer=" + $parsed.footer + " first=" + $parsed.first + " last=" + $parsed.last)
