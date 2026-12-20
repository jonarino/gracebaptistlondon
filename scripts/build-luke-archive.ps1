$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object System.Text.UTF8Encoding $false

function Write-Utf8([string]$Path, [string]$Text) {
  $dir = Split-Path $Path -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
  [System.IO.File]::WriteAllText($Path, $Text, $utf8)
}

function Html([string]$Text) {
  if ($null -eq $Text) { return "" }
  return [System.Net.WebUtility]::HtmlEncode($Text)
}

function Slugify([string]$Text) {
  $s = $Text.ToLowerInvariant()
  $s = $s -replace "[^a-z0-9]+", "-"
  $s = $s.Trim("-")
  if ([string]::IsNullOrWhiteSpace($s)) { return "sermon" }
  if ($s.Length -gt 60) { $s = $s.Substring(0, 60).Trim("-") }
  return $s
}

function Parse-StudioDate([string]$Text) {
  return [datetime]::Parse($Text)
}

function Duration-Seconds([string]$Text) {
  if ([string]::IsNullOrWhiteSpace($Text)) { return 0 }
  $parts = $Text.Split(":")
  if ($parts.Count -eq 3) { return ([int]$parts[0] * 3600) + ([int]$parts[1] * 60) + [int]$parts[2] }
  if ($parts.Count -eq 2) { return ([int]$parts[0] * 60) + [int]$parts[1] }
  return 0
}

function Get-HeaderHtml {
  return @'
    <header class="main-header">
      <nav class="navbar">
        <h1 class="logo-container">
          <a href="/" class="logo"
            ><svg width="79" height="30" viewBox="0 0 79 30" fill="none" xmlns="http://www.w3.org/2000/svg">
              <g clip-path="url(#clip0)">
                <path opacity="0.7" d="M35.2811 20.7353L2.09786 28.7662C1.02567 29.0257 0.384786 27.6128 1.28628 26.9771L16.5598 16.2054L35.2811 20.7353Z" fill="#E6735C"/>
                <path opacity="0.8" d="M60.3412 14.6708L39.6122 19.6872L18.7734 14.6446L38.9616 0.406468C39.3072 0.162746 39.7687 0.162737 40.1143 0.406446L60.3412 14.6708Z" fill="#527ACC"/>
                <path opacity="0.7" d="M77.714 26.9232C78.6155 27.559 77.9746 28.9718 76.9025 28.7124L44.0073 20.7517L62.5869 16.2545L77.714 26.9232Z" fill="#E5CB44"/>
              </g>
              <defs><clipPath id="clip0"><rect width="79" height="30" fill="white"/></clipPath></defs>
            </svg>
            <div>
              <div class="logo__primary-name">Grace Baptist Church</div>
              <div class="logo__secondary-name">London, Ohio</div>
            </div>
          </a>
        </h1>
        <div class="navbar__menu-container">
          <svg class="navbar__menu-button" width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
            <path d="M3 12H21" stroke="#2B3442" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
            <path d="M3 6H21" stroke="#2B3442" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
            <path d="M3 18H21" stroke="#2B3442" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
          </svg>
          <div class="navbar__links-container">
            <ul class="navbar__links">
              <li><a href="/services-events">Service Times</a></li>
              <li><a href="/current-series">Current Series</a></li>
            </ul>
          </div>
        </div>
      </nav>
    </header>
'@
}

function Get-SeriesBar([string]$CurrentChapter) {
  $options = ""
  1..24 | ForEach-Object {
    $n = "{0:d2}" -f $_
    $sel = if ($CurrentChapter -eq $n) { " selected" } else { "" }
    $options += "<option value=""/luke/chapter-$n/""$sel>Luke $_</option>"
  }
  $hubCurrent = if (-not $CurrentChapter) { ' aria-current="page"' } else { "" }
  $analyticsCurrent = if ($CurrentChapter -eq "analytics") { ' aria-current="page"' } else { "" }
  return @"
    <div class="luke-series-bar">
      <div class="luke-series-bar__inner">
        <a href="/luke/"$hubCurrent>Luke Hub</a>
        <a href="/luke/analytics/"$analyticsCurrent>Analytics</a>
        <button class="luke-drawer-toggle" type="button" data-luke-drawer>Chapters</button>
        <nav class="luke-chapter-nav">
          <label>
            Jump to chapter
            <select onchange="if(this.value) location.href=this.value">
              <option value="">Luke 1-24</option>
              $options
            </select>
          </label>
        </nav>
        <form class="luke-series-bar__search" action="/luke/" method="get">
          <input type="search" name="q" data-luke-search placeholder="Search title, date, passage, notes" />
        </form>
      </div>
    </div>
"@
}

function Get-RefTaggerHtml {
  return @'
    <script>
    var refTagger = {
      settings: {
        bibleVersion: "ESV",
        roundCorners: true,
        socialSharing: ["google"],
        customStyle: {
          heading: {
            backgroundColor: "#ffffff",
            color: "#131a26",
            fontFamily: "Verdana, Geneva, sans-serif",
          },
          body: {
            color: "#131a26",
            fontFamily: "Georgia, Times, 'Times New Roman', serif",
            fontSize: "16px",
          },
        },
      },
    };
    (function (d, t) {
      var n = d.querySelector("[nonce]");
      refTagger.settings.nonce = n && (n.nonce || n.getAttribute("nonce"));
      var g = d.createElement(t),
        s = d.getElementsByTagName(t)[0];
      g.src = "https://api.reftagger.com/v2/RefTagger.js";
      g.nonce = refTagger.settings.nonce;
      s.parentNode.insertBefore(g, s);
    })(document, "script");
    </script>
'@
}

function Get-PageShell([string]$Title, [string]$Body, [string]$Chapter, [switch]$RefTagger, [switch]$Dashboard) {
  $header = Get-HeaderHtml
  $bar = Get-SeriesBar $Chapter
  $refTaggerHtml = if ($RefTagger) { Get-RefTaggerHtml } else { "" }
  $chartHtml = ""
  return @"
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>$Title | Luke Series | Grace Baptist Church</title>
    <link rel="icon" href="/favicon.png" type="image/png" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,500;9..144,600;9..144,700&family=Fragment+Mono&family=Proza+Libre:wght@400;500;600;700&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="/css/main.css" />
    <link rel="stylesheet" href="/css/luke.css" />
$chartHtml
  </head>
  <body class="luke-body">
$header
$bar
    <main class="luke-main">
$Body
    </main>
    <footer>
      <img src="/assets/footer-logo.png" alt="Grace Baptist Church" class="footer-logo" />
    </footer>
    <script src="/js/main.js"></script>
    <script src="/js/luke.js"></script>
    <script src="/js/luke-analytics.js"></script>
$refTaggerHtml
  </body>
</html>
"@
}

function Format-NoteText([string]$Text) {
  $encoded = Html $Text
  $encoded = [regex]::Replace($encoded, '(?i)<a\b[^>]*>(.*?)</a>', '$1')
  $encoded = [regex]::Replace($encoded, 'https?://\S+', '')
  return $encoded
}

$spellingPath = Join-Path $root "data\luke-spelling-corrections.json"
$spellingCorrections = $null
if (Test-Path $spellingPath) {
  $spellingCorrections = [System.IO.File]::ReadAllText($spellingPath, $utf8) | ConvertFrom-Json
}

function Get-CorrectedCase([string]$Original, [string]$Replacement) {
  if ($Original -cmatch '^[A-Z0-9]+$') { return $Replacement.ToUpperInvariant() }
  if ($Original -cmatch '^[A-Z]') {
    if ($Replacement.Length -eq 1) { return $Replacement.ToUpperInvariant() }
    return $Replacement.Substring(0, 1).ToUpperInvariant() + $Replacement.Substring(1)
  }
  return $Replacement
}

function Restore-DroppedApostrophes([string]$Text) {
  if ([string]::IsNullOrEmpty($Text)) { return $Text }
  $result = $Text
  $special = @(
    @{ from = 'sin s of'; to = 'sins of' },
    @{ from = 'two Jericho s'; to = 'two Jerichos' },
    @{ from = 'doctor s call'; to = 'doctors call' },
    @{ from = 'Roman s made'; to = 'Romans made' },
    @{ from = 'how to s'; to = 'how-tos' },
    @{ from = 'Matthews s'; to = "Matthew's" },
    @{ from = 'American s First'; to = "America's First" },
    @{ from = 'Moses s'; to = "Moses'" },
    @{ from = 'parent s home'; to = "parents' home" }
  )
  foreach ($item in $special) {
    $result = [regex]::Replace($result, [regex]::Escape($item.from), $item.to, 'IgnoreCase')
  }
  $result = [regex]::Replace($result, '\b((?:1[0-9]{3}|20[0-9]{2})) s\b', '$1s')
  $result = [regex]::Replace($result, '\b(Don|Doesn|Didn|Isn|Aren|Wasn|Weren|Won|Wouldn|Couldn|Shouldn|Can|Haven|Hasn|Hadn|Mustn|Needn) t\b', {
    param($m)
    $stem = $m.Groups[1].Value
    $ending = if ($stem -cmatch '^[A-Z]{2,}$') { 'T' } else { 't' }
    return ($stem + "'" + $ending)
  }, 'IgnoreCase')
  $contractions = @(
    @{ pattern = '\bI m\b'; lower = "I'm"; upper = "I'M" },
    @{ pattern = '\bI ll\b'; lower = "I'll"; upper = "I'LL" },
    @{ pattern = '\bI ve\b'; lower = "I've"; upper = "I'VE" },
    @{ pattern = '\bI d\b'; lower = "I'd"; upper = "I'D" },
    @{ pattern = '\bYou re\b'; lower = "You're"; upper = "YOU'RE" },
    @{ pattern = '\bYou ve\b'; lower = "You've"; upper = "YOU'VE" },
    @{ pattern = '\bYou ll\b'; lower = "You'll"; upper = "YOU'LL" },
    @{ pattern = '\bYou d\b'; lower = "You'd"; upper = "YOU'D" },
    @{ pattern = '\bWe re\b'; lower = "We're"; upper = "WE'RE" },
    @{ pattern = '\bWe ve\b'; lower = "We've"; upper = "WE'VE" },
    @{ pattern = '\bWe ll\b'; lower = "We'll"; upper = "WE'LL" },
    @{ pattern = '\bWe d\b'; lower = "We'd"; upper = "WE'D" },
    @{ pattern = '\bThey re\b'; lower = "They're"; upper = "THEY'RE" },
    @{ pattern = '\bThey ve\b'; lower = "They've"; upper = "THEY'VE" },
    @{ pattern = '\bThey ll\b'; lower = "They'll"; upper = "THEY'LL" },
    @{ pattern = '\bThey d\b'; lower = "They'd"; upper = "THEY'D" },
    @{ pattern = '\bHe ll\b'; lower = "He'll"; upper = "HE'LL" },
    @{ pattern = '\bHe d\b'; lower = "He'd"; upper = "HE'D" },
    @{ pattern = '\bShe ll\b'; lower = "She'll"; upper = "SHE'LL" },
    @{ pattern = '\bShe d\b'; lower = "She'd"; upper = "SHE'D" }
  )
  foreach ($item in $contractions) {
    $lower = $item.lower
    $upper = $item.upper
    $result = [regex]::Replace($result, $item.pattern, {
      param($m)
      if ($m.Value -cmatch '^[A-Z ]+$') { return $upper }
      if ($m.Value -cmatch '^[A-Z]') {
        return ($lower.Substring(0, 1).ToUpperInvariant() + $lower.Substring(1))
      }
      return $lower
    }.GetNewClosure(), 'IgnoreCase')
  }
  $result = [regex]::Replace($result, '\bJesus  (?=\S)', "Jesus' ")
  $result = [regex]::Replace($result, '\bJESUS  (?=\S)', "JESUS' ")
  $result = [regex]::Replace($result, '\bDISCIPLES  (?=\S)', "DISCIPLES' ")
  $skipPossessive = @{ peirasm = $true; rescue = $true }
  $result = [regex]::Replace($result, '\b([A-Z]{2,}) S\b', {
    param($m)
    return ($m.Groups[1].Value + "'S")
  })
  $result = [regex]::Replace($result, '\b([A-Za-z]{2,}) s\b', {
    param($m)
    $word = $m.Groups[1].Value
    if ($skipPossessive.ContainsKey($word.ToLowerInvariant())) { return $m.Value }
    return ($word + "'s")
  })
  return $result
}

function Apply-SpellingCorrections([string]$Text) {
  if ([string]::IsNullOrEmpty($Text)) { return $Text }
  $result = $Text
  if ($null -ne $spellingCorrections) {
    foreach ($phrase in @($spellingCorrections.phrases)) {
      $pattern = [regex]::Escape([string]$phrase.from)
      $result = [regex]::Replace($result, $pattern, [string]$phrase.to, 'IgnoreCase')
    }
    foreach ($prop in $spellingCorrections.words.PSObject.Properties) {
      $wrong = [string]$prop.Name
      $right = [string]$prop.Value
      $result = [regex]::Replace($result, ('\b' + [regex]::Escape($wrong) + '\b'), {
        param($m)
        Get-CorrectedCase $m.Value $right
      }, 'IgnoreCase')
    }
  }
  return (Restore-DroppedApostrophes $result)
}

function ConvertTo-SermonTitleCase([string]$Title) {
  if ([string]::IsNullOrWhiteSpace($Title)) { return $Title }
  $smallWords = @{
    a = $true; an = $true; the = $true; and = $true; but = $true; or = $true; nor = $true
    for = $true; so = $true; yet = $true; as = $true; at = $true; by = $true; in = $true
    of = $true; on = $true; to = $true; up = $true; with = $true; from = $true
    into = $true; onto = $true; over = $true; than = $true; via = $true
  }
  $acronyms = @{ nt = $true }
  $wordMatches = [regex]::Matches($Title, "[A-Za-z0-9]+(?:['’][A-Za-z]+)*")
  if ($wordMatches.Count -eq 0) { return $Title }

  $forceCap = New-Object 'System.Collections.Generic.HashSet[int]'
  [void]$forceCap.Add(0)
  [void]$forceCap.Add($wordMatches.Count - 1)
  for ($i = 0; $i -lt $wordMatches.Count - 1; $i++) {
    $gapStart = $wordMatches[$i].Index + $wordMatches[$i].Length
    $gapLen = $wordMatches[$i + 1].Index - $gapStart
    if ($gapLen -gt 0) {
      $gap = $Title.Substring($gapStart, $gapLen)
      if ($gap -match '[:\?\!·•]') { [void]$forceCap.Add($i + 1) }
    }
  }

  $builder = New-Object System.Text.StringBuilder
  $cursor = 0
  for ($i = 0; $i -lt $wordMatches.Count; $i++) {
    $match = $wordMatches[$i]
    if ($match.Index -gt $cursor) {
      [void]$builder.Append($Title.Substring($cursor, $match.Index - $cursor))
    }
    $word = $match.Value
    $lower = $word.ToLowerInvariant()
    if ($acronyms.ContainsKey($lower)) {
      [void]$builder.Append($word.ToUpperInvariant())
    } elseif ($lower -eq 'i') {
      [void]$builder.Append('I')
    } elseif ($word -match '^\d+$') {
      [void]$builder.Append($word)
    } elseif ($word.Length -eq 1) {
      if ($forceCap.Contains($i) -or -not $smallWords.ContainsKey($lower)) {
        [void]$builder.Append($word.ToUpperInvariant())
      } else {
        [void]$builder.Append($lower)
      }
    } elseif ((-not $forceCap.Contains($i)) -and $smallWords.ContainsKey($lower)) {
      [void]$builder.Append($lower)
    } else {
      $cased = $lower.Substring(0, 1).ToUpperInvariant() + $lower.Substring(1)
      if ($cased -match "^(.*)(['’])S$") {
        $cased = $Matches[1] + $Matches[2] + 's'
      }
      [void]$builder.Append($cased)
    }
    $cursor = $match.Index + $match.Length
  }
  if ($cursor -lt $Title.Length) {
    [void]$builder.Append($Title.Substring($cursor))
  }
  return $builder.ToString()
}

function Format-LukePassage([string]$Passage) {
  if ([string]::IsNullOrWhiteSpace($Passage)) { return $Passage }
  return [regex]::Replace($Passage.Trim(), '(?i)\bLuke\b', 'Luke')
}

function Format-LukeReferences([string]$Text) {
  if ([string]::IsNullOrEmpty($Text)) { return $Text }
  return [regex]::Replace($Text, '\bLUKE\b', 'Luke')
}

function Strip-Notes([string]$Body) {
  $text = $Body -replace "`r`n", "`n"
  $text = [regex]::Replace($text, '(?im)^From:\s*.+$', '')
  $text = [regex]::Replace($text, '(?im)^Sent:\s*.+$', '')
  $text = [regex]::Replace($text, '(?im)^To:\s*.+$', '')
  $text = [regex]::Replace($text, '(?im)^Subject:\s*.+$', '')
  $text = [regex]::Replace($text, '(?im)^Get Outlook for .+$', '')
  $text = [regex]::Replace($text, 'https://nam\d+\.safelinks\.protection\.outlook\.com/\S+', '')
  $text = [regex]::Replace($text, '<https://na\d+\.safelinks\.protection\.outlook\.com/[^>]+>', '')
  $text = [regex]::Replace($text, '(?im)^Dwain A\.? Hill\s*$', '')
  $lines = New-Object System.Collections.Generic.List[string]
  $started = $false
  foreach ($line in ($text -split "`n")) {
    $trim = $line.Trim()
    if (-not $started) {
      if ($trim -eq "") { continue }
      if ($trim -match '(?i)^(if you can|could you|this will only be|sorry for the lateness|do you need help picking songs|communion (after|before)|hope are feeling|i would like to use|the temple picture|we can video|let the lower lights|open my eyes|open our eyes|be thou my vision|jon,|please find|i anticipate this|i will use this quote)') { continue }
      $started = $true
    }
    if ($trim -match '(?i)^From:\s*Jonathan Hill') { break }
    $lines.Add($line.TrimEnd())
  }
  return (($lines -join "`n").Trim())
}

function Get-LeadLines([string]$Notes) {
  return @($Notes -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" } | Select-Object -First 18)
}

function Test-LukeSermon([string]$Notes, [string]$DateIso) {
  if ($DateIso -eq "2026-12-06") { return $false }
  if ([string]::IsNullOrWhiteSpace($Notes)) { return $false }
  $lead = Get-LeadLines $Notes
  $joined = ($lead -join " ")
  if ($Notes.Length -lt 400 -and $joined -notmatch '(?i)Luke|\d+:\d+') { return $false }
  if ($joined -match '(?i)Let the Lower Lights|Open My Eyes') { return $false }

  $primary = ($lead | Select-Object -First 3) -join " "
  if ($primary -match '(?i)\bLuke\s*\d') { return $true }
  if ($primary -match '(?i)\b(Job|Acts|Titus|Hebrews|Psalms?|Isaiah|Philippians|Revelation|Malachi|1\s*Peter|1\s*Corinthians|1Corinthians|1\s*Timothy|1\s*Samuel|1\s*Johnn?)\s*\d') {
    return $false
  }
  if ($joined -match '(?i)\bLuke\s*\d') { return $true }
  if ($joined -match '(?i)gospel of Luke|study of the gospel of Luke|in Luke') { return $true }

  $seriesDate = [datetime]$DateIso
  if ($seriesDate -ge [datetime]"2021-09-26" -and $seriesDate -le [datetime]"2026-11-29") {
    if ($primary -match '(?i)\b([1-9]|1[0-9]|2[0-4]):\d+') { return $true }
  }
  return $false
}

function Get-CleanPassage([string]$Text) {
  if ($Text -match '(?i)\bLuke\s*(\d+)(?::\s*[\d]+(?:\s*[-–,]\s*\d+(?::\d+)?)*)?') {
    return (Format-LukePassage (($Matches[0] -replace '\s+', ' ').Trim()))
  }
  if ($Text -match '(?i)Luke chapter (\d+)') {
    return "Luke " + $Matches[1]
  }
  if ($Text -match '^(?:Luke\s*)?([1-9]|1[0-9]|2[0-4]):\s*\d+') {
    return ("Luke " + ($Matches[0] -replace '^(?i)Luke\s*', '')).Trim()
  }
  return ""
}

function Get-HeadingPassage([string]$Notes) {
  $lead = @(Get-LeadLines $Notes | Select-Object -First 5)
  foreach ($line in $lead) {
    $fromLuke = Get-CleanPassage $line
    if ($fromLuke) { return $fromLuke }
    if ($line -match '(?<![\dA-Za-z:])((?:[1-9]|1[0-9]|2[0-4])\s*:\s*\d+(?:\s*[-–,]\s*\d+(?::\d+)?)*)') {
      $ref = ($Matches[1] -replace '\s+', '')
      $ref = $ref -replace '[–—]', '-'
      return "Luke $ref"
    }
  }
  return ""
}

function Get-PassageKey([string]$Passage) {
  if ([string]::IsNullOrWhiteSpace($Passage)) { return "" }
  $key = $Passage.ToLowerInvariant()
  $key = $key -replace '[–—]', '-'
  return ($key -replace '\s+', '')
}

function Get-TitleAndPassage([string]$Notes, [string]$FallbackTitle) {
  $lead = Get-LeadLines $Notes
  $title = $FallbackTitle
  $passage = ""
  $headingPassage = Get-HeadingPassage $Notes
  if ($headingPassage) { $passage = $headingPassage }
  foreach ($line in $lead) {
    if (-not $passage) { $passage = Get-CleanPassage $line }
  }
  foreach ($raw in $lead) {
    $line = ($raw -replace '\s+', ' ').Trim()
    if ($line -match '(?i)^(introduction|review:?|conclusion:?)$') { continue }
    if ($line -match '(?i)^Luke\s*\d') { continue }
    if ($line -match '^\d+:\d+') { continue }
    if ($line -match '[.]$' -and $line -cmatch '[a-z]') { continue }
    $candidate = $line
    if ($candidate -match '(?i)^(.+?)\s+(?:Luke\s*)?\d+:\d+') {
      $candidate = $Matches[1].Trim()
    }
    if ($candidate.Length -lt 3 -or $candidate.Length -gt 70) { continue }
    if ($candidate -match '^[A-Z0-9][A-Z0-9\s\?\!\:\,''\.\-/]{2,}$') {
      $title = $candidate
      break
    }
    if ($candidate -cmatch '^[A-Z].{2,60}$' -and $candidate -notmatch '\s[a-z]{3,}\s[a-z]{3,}\s[a-z]{3,}') {
      $title = $candidate
      break
    }
  }
  if (-not $passage) { $passage = Get-CleanPassage $Notes }
  return @{ Title = $title; Passage = $passage }
}

function Get-Chapter([string]$Passage, [string]$Notes) {
  if ($Passage -match '(?i)Luke\s*(\d+)') { return [int]$Matches[1] }
  if ($Notes -match '(?i)Luke\s*(\d+)') { return [int]$Matches[1] }
  if ($Notes -match '(?i)(?:last )?chapter \(?(\d+)\)?') { return [int]$Matches[1] }
  if ($Passage -match '^(\d+):') { return [int]$Matches[1] }
  return 0
}

function Format-NotesHtml([string]$Notes) {
  $lines = $Notes -split "`n"
  $html = New-Object System.Collections.Generic.List[string]
  $para = New-Object System.Collections.Generic.List[string]
  $inList = $false
  $headingIndex = 0

  function Flush-Para {
    if ($para.Count -gt 0) {
      $text = ($para -join " ").Trim()
      if ($text) { $html.Add("<p>" + (Format-NoteText $text) + "</p>") }
      $para.Clear()
    }
  }

  foreach ($raw in $lines) {
    $line = $raw.Trim()
    if ($line -eq "") {
      Flush-Para
      if ($inList) { $html.Add("</ul>"); $inList = $false }
      continue
    }
    $isHeading = $false
    if ($line -match '^(INTRODUCTION|Introduction|REVIEW:?|Review:?|CONCLUSION:?|Conclusion:?|CONCLUSON:?)$') { $isHeading = $true }
    elseif ($line.Length -le 70 -and $line -cmatch '^[A-Z0-9][A-Z0-9\s\?\!\:\,''\.\-/\u2019]{2,}$' -and $line -notmatch '^\d') { $isHeading = $true }

    if ($isHeading) {
      Flush-Para
      if ($inList) { $html.Add("</ul>"); $inList = $false }
      $headingIndex++
      $id = "h$headingIndex"
      $tag = if ($headingIndex -eq 1 -and $line -notmatch '(?i)introduction') { "h2" } else { "h2" }
      $html.Add("<$tag id=""$id"">" + (Html $line) + "</$tag>")
      continue
    }

    $isItem = $false
    if ($raw -match '^\s{2,}\S' -or $line -match '^[\-\*\u2022]\s+' -or $line -match '^\d+[\.\)]\s+') { $isItem = $true }
    if ($isItem) {
      Flush-Para
      if (-not $inList) { $html.Add("<ul>"); $inList = $true }
      $item = $line -replace '^[\-\*\u2022]\s+', '' -replace '^\d+[\.\)]\s+', ''
      $html.Add("<li>" + (Format-NoteText $item) + "</li>")
      continue
    }

    if ($inList) { $html.Add("</ul>"); $inList = $false }
    $prevHtml = if ($html.Count -gt 0) { $html[$html.Count - 1] } else { "" }
    if ($prevHtml -match '^<p>(.*)</p>$') {
      $prev = $Matches[1]
      if ($line -cmatch '^[a-z]') {
        $html[$html.Count - 1] = "<p>" + $prev + " " + (Format-NoteText $line) + "</p>"
      } else {
        $html.Add("<p>" + (Format-NoteText $line) + "</p>")
      }
    } else {
      $html.Add("<p>" + (Format-NoteText $line) + "</p>")
    }
  }
  Flush-Para
  if ($inList) { $html.Add("</ul>") }
  return ($html -join "`n")
}

function Get-Outline([string]$NotesHtml) {
  $matches = [regex]::Matches($NotesHtml, '<h2 id="(h\d+)">([^<]+)</h2>')
  if ($matches.Count -eq 0) { return "" }
  $items = foreach ($m in $matches) {
    "<li><a href=""#$($m.Groups[1].Value)"">$($m.Groups[2].Value)</a></li>"
  }
  return "<ol>" + ($items -join "") + "</ol>"
}

function Format-GuestNotesHtml([string]$Notes) {
  $text = ($Notes -replace "`r`n", "`n" -replace "`r", "`n").Trim()
  $lines = $text -split "`n"
  $html = New-Object System.Collections.Generic.List[string]
  $inList = $false
  $headingIndex = 0
  $seenContent = $false

  foreach ($raw in $lines) {
    $line = ($raw -replace '\s+', ' ').Trim()
    if ($line -eq "") { continue }

    $isMain = $false
    $isSub = $false
    if (-not $seenContent -and $line -match '^["“].+["”]$') { $isMain = $true }
    elseif ($line -match '^(?:\d+\.\s+)?Validated by .+$') { $isMain = $true }
    elseif ($line.Length -le 55 -and $line -match ':$') { $isSub = $true }
    elseif ($line -match '^(The report of the women|The passion of Paul)$') { $isSub = $true }
    $seenContent = $true

    if ($isMain -or $isSub) {
      if ($inList) { $html.Add("</ul>"); $inList = $false }
      if ($isMain) {
        $headingIndex++
        $html.Add("<h2 id=""h$headingIndex"">" + (Format-NoteText $line) + "</h2>")
      } else {
        $html.Add("<h3>" + (Format-NoteText $line) + "</h3>")
      }
      continue
    }

    $isItem = $line -match '^\d+[\.\)]\s+'
    if ($isItem) {
      if (-not $inList) { $html.Add("<ul>"); $inList = $true }
      $item = $line -replace '^\d+[\.\)]\s+', ''
      $html.Add("<li>" + (Format-NoteText $item) + "</li>")
      continue
    }

    if ($inList) { $html.Add("</ul>"); $inList = $false }
    $html.Add("<p>" + (Format-NoteText $line) + "</p>")
  }
  if ($inList) { $html.Add("</ul>") }
  return ($html -join "`n")
}

# ----- parse source -----
$sourcePath = Join-Path $root "data\All-Sermons-Sorted.txt"
$source = [System.IO.File]::ReadAllText($sourcePath)
$chunks = [regex]::Split($source, '(?m)^=============================================\s*$')
$parsed = @()
for ($i = 0; $i -lt $chunks.Count; $i++) {
  $chunk = $chunks[$i]
  if ($chunk -notmatch '(?m)^=== DATE:\s*(.+)$') { continue }
  $dateText = $Matches[1].Trim()
  $date = [datetime]::Parse(($dateText -replace '^Sunday,\s*', ''))
  $body = ""
  if ($i + 1 -lt $chunks.Count) { $body = $chunks[$i + 1] }
  $notes = Strip-Notes $body
  $parsed += [pscustomobject]@{
    DateIso = $date.ToString("yyyy-MM-dd")
    DateLabel = $date.ToString("MMMM d, yyyy")
    Notes = $notes
    Length = $notes.Length
  }
}

$lukeNotes = @()
foreach ($entry in $parsed) {
  if (Test-LukeSermon $entry.Notes $entry.DateIso) {
    $lukeNotes += $entry
  }
}

# keep fuller notes when a date is duplicated
$byDate = @{}
foreach ($entry in $lukeNotes) {
  if (-not $byDate.ContainsKey($entry.DateIso) -or $entry.Length -gt $byDate[$entry.DateIso].Length) {
    $byDate[$entry.DateIso] = $entry
  }
}

# ----- videos -----
$live = [System.IO.File]::ReadAllText((Join-Path $root "data\luke-build\studio-live-all.json"), $utf8) | ConvertFrom-Json
$uploads = [System.IO.File]::ReadAllText((Join-Path $root "data\luke-build\studio-videos.json"), $utf8) | ConvertFrom-Json
$videos = @()
foreach ($row in $live) {
  $videos += [pscustomobject]@{
    Id = $row.id
    DateIso = (Parse-StudioDate $row.date).ToString("yyyy-MM-dd")
    Title = $row.title
    Text = $row.text
    Duration = $row.duration
    Seconds = Duration-Seconds $row.duration
    Source = "live"
    Visibility = $row.vis
  }
}
foreach ($row in $uploads.rows) {
  $videos += [pscustomobject]@{
    Id = $row.id
    DateIso = (Parse-StudioDate $row.date).ToString("yyyy-MM-dd")
    Title = $row.title
    Text = $row.text
    Duration = $row.duration
    Seconds = Duration-Seconds $row.duration
    Source = "upload"
    Visibility = $row.vis
  }
}

function Get-VideoDisplayTitle($video) {
  $title = [string]$video.Title
  $title = $title -replace '\s*[·•]\s*Grace Baptist Church.*$', ''
  $title = $title -replace 'Â', ''
  $title = $title.Trim().Trim([char]34).Trim("'").Trim()
  $title = $title -replace '^"+|"+$', ''
  $title = $title -replace '"', ''
  $title = $title.Trim()
  if ($title -match '(?i)^Grace Baptist Church' -or [string]::IsNullOrWhiteSpace($title)) {
    $text = [string]$video.Text
    if ($text -match 'titled[, ]+"([^"]+)"') { return $Matches[1].Trim() }
    if ($text -match "titled[, ]+'([^']+)'") { return $Matches[1].Trim() }
    if ($text -match 'conclude "([^"]+)"') { return $Matches[1].Trim() }
    if ($text -match '(?i)Luke chapter \d+ and (?:the )?([^.]+)') {
      $topic = $Matches[1].Trim()
      if ($topic.Length -gt 2 -and $topic.Length -lt 60) {
        return (Get-Culture).TextInfo.ToTitleCase($topic.ToLowerInvariant())
      }
    }
    if ($text -match '(?i)Luke\s*\d+') { return "Luke message" }
  }
  return $title
}

function Test-NonLukeVideo($video) {
  $blob = ($video.Title + " " + $video.Text)
  if ($video.Seconds -gt 0 -and $video.Seconds -lt 1200) { return $true }
  if ($blob -match '(?i)technical test|processing will begin|guest speaker|missionar|lifewise|from the book of Titus|Job 19|1 Peter|Lord.?s Supper|Mystery of Christmas|Thanksgiving Leftovers|To Be Continued|Hebrews|Virgin Birth|Christmas Doxology|Chorus of Hallelujahs|Babylon 2.0|Promise and Pledge|Profession and Practice|Kenosis|Resurrection at Work|Jim Young|Ben Moses|Benjamin Hill|Tom Schakat|Dead to Life|raising Lazarus') { return $true }
  if ($video.Title -match '(?i)"Sermon Title"') { return $true }
  if ($blob -match '(?i)detour from (our study through )?luke|take a detour from the book of luke|It.?s a Matter of Perspective') { return $true }
  return $false
}

function Test-LukeVideo($video) {
  if (Test-NonLukeVideo $video) { return $false }
  $blob = ($video.Title + " " + $video.Text)
  if ($blob -match '(?i)\bLuke\b|gospel of Luke') { return $true }
  if ($video.Title -match '(?i)Who is This|Sunday School With Jesus|Return to Heaven|Fright Night|Final Words|Dress for Success|Civil Trial|At the Cross|Salvation at the Cross|View of the Cross|Peter.?s Trial|The Beatings|Out of the Shadows|Necessity of the Resurrection|Living One is Not Here|Wimps to Warriors|Scene With Angels') { return $true }
  return $false
}

$usedVideoIds = @{}

function Select-VideoForDate([string]$DateIso, [string]$TitleHint) {
  $d = [datetime]$DateIso
  $sameDay = @($videos | Where-Object {
    $_.DateIso -eq $DateIso -and
    $_.Seconds -ge 1200 -and
    -not $usedVideoIds.ContainsKey($_.Id) -and
    -not (Test-NonLukeVideo $_)
  })
  $liveSame = @($sameDay | Where-Object { $_.Source -eq "live" })
  if ($liveSame.Count -gt 0) { $sameDay = $liveSame }
  if ($sameDay.Count -gt 0) {
    return ($sameDay | Sort-Object Seconds -Descending | Select-Object -First 1)
  }

  $nearDates = @(
    $d.AddDays(-1).ToString("yyyy-MM-dd"),
    $d.AddDays(1).ToString("yyyy-MM-dd")
  )
  $near = @($videos | Where-Object {
    $nearDates -contains $_.DateIso -and
    $_.Seconds -ge 1200 -and
    -not $usedVideoIds.ContainsKey($_.Id) -and
    (Test-LukeVideo $_)
  })
  if ($near.Count -gt 0) {
    return ($near | Sort-Object Seconds -Descending | Select-Object -First 1)
  }

  if ($TitleHint) {
    $hint = ($TitleHint -replace '[^A-Za-z0-9 ]', ' ').Trim()
    $words = @($hint -split '\s+' | Where-Object { $_.Length -gt 3 })
    $week = @($videos | Where-Object {
      $delta = [math]::Abs((([datetime]$_.DateIso) - $d).TotalDays)
      $delta -le 7 -and
      $_.Seconds -ge 1200 -and
      -not $usedVideoIds.ContainsKey($_.Id) -and
      (Test-LukeVideo $_)
    })
    $titled = @($week | Where-Object {
      $blob = $_.Title + " " + $_.Text
      $hit = $false
      foreach ($w in $words) { if ($blob -match [regex]::Escape($w)) { $hit = $true } }
      $hit
    })
    if ($titled.Count -gt 0) {
      return ($titled | Sort-Object Seconds -Descending | Select-Object -First 1)
    }
  }
  return $null
}

# Manual fallbacks: Studio Live is missing these Sundays; Sent-folder emails supplied the IDs.
$manualVideos = @{
  "2023-05-07" = "KKpgNKPjHxM"
  "2022-01-02" = "oVocHBWafMI"
  "2022-11-27" = "nUtozb0lKnI"
}
$fallbackVideos = @(
  [pscustomobject]@{
    Id = "oVocHBWafMI"
    DateIso = "2022-01-02"
    Title = "His Wonders to Perform"
    Text = "Today's Message His Wonders to Perform Luke 2:1-7"
    Duration = "1:00:00"
    Seconds = 3600
    Source = "sent"
    Visibility = "Unlisted"
  }
)
foreach ($row in $fallbackVideos) { $videos += $row }

$seriesStart = [datetime]"2021-09-26"
$seriesEnd = [datetime]"2026-11-29"
$sermons = @()

foreach ($dateIso in ($byDate.Keys | Sort-Object)) {
  $entry = $byDate[$dateIso]
  $meta = Get-TitleAndPassage $entry.Notes ""
  $title = $meta.Title
  if ([string]::IsNullOrWhiteSpace($title)) { $title = "Luke sermon" }
  $passage = $meta.Passage
  $chapter = Get-Chapter $passage $entry.Notes
  $video = $null
  if ($manualVideos.ContainsKey($dateIso)) {
    $video = $videos | Where-Object { $_.Id -eq $manualVideos[$dateIso] } | Select-Object -First 1
  }
  if (-not $video) { $video = Select-VideoForDate $dateIso $title }
  if ($video) { $usedVideoIds[$video.Id] = $true }
  $slug = "$dateIso-" + (Slugify $title)
  $correctedNotes = Format-LukeReferences (Apply-SpellingCorrections $entry.Notes)
  $title = ConvertTo-SermonTitleCase (Apply-SpellingCorrections $title)
  $passage = Format-LukePassage $passage
  $notesHtml = Format-NotesHtml $correctedNotes
  $sermons += [pscustomobject]@{
    date = $dateIso
    dateLabel = $entry.DateLabel
    title = $title
    passage = $passage
    chapter = $chapter
    slug = $slug
    url = "/luke/sermons/$slug/"
    notesAvailable = $true
    videoAvailable = [bool]$video
    videoId = if ($video) { $video.Id } else { "" }
    videoUrl = if ($video) { "https://youtu.be/$($video.Id)" } else { "" }
    notesHtml = $notesHtml
    searchText = $correctedNotes
    outlineHtml = Get-Outline $notesHtml
    preacher = ""
    notesSource = ""
  }
}

# Video-only Luke weeks
$noteDates = @{}
foreach ($s in $sermons) { $noteDates[$s.date] = $true }
$lukeVideosByDate = @{}
foreach ($video in $videos) {
  $d = [datetime]$video.DateIso
  if ($d -lt $seriesStart -or $d -gt $seriesEnd) { continue }
  if (-not (Test-LukeVideo $video)) { continue }
  if ($noteDates.ContainsKey($video.DateIso)) { continue }
  if ($usedVideoIds.ContainsKey($video.Id)) { continue }
  $vd = [datetime]$video.DateIso
  $nearNotes = $false
  foreach ($nd in $noteDates.Keys) {
    $delta = [math]::Abs(([datetime]$nd - $vd).TotalDays)
    if ($delta -le 1) { $nearNotes = $true }
  }
  if ($nearNotes) { continue }
  if (-not $lukeVideosByDate.ContainsKey($video.DateIso) -or $video.Seconds -gt $lukeVideosByDate[$video.DateIso].Seconds) {
    $lukeVideosByDate[$video.DateIso] = $video
  }
}

foreach ($dateIso in ($lukeVideosByDate.Keys | Sort-Object)) {
  $video = $lukeVideosByDate[$dateIso]
  $title = ConvertTo-SermonTitleCase (Apply-SpellingCorrections (Get-VideoDisplayTitle $video))
  $passage = ""
  if ($video.Text -match '(?i)\bLuke\s*\d+(?::\s*[\d]+(?:\s*[-–,]\s*\d+(?::\d+)?)*)?') { $passage = Format-LukePassage (($Matches[0] -replace '\s+', ' ').Trim()) }
  elseif ($video.Text -match '(?i)Luke chapter (\d+)') { $passage = "Luke " + $Matches[1] }
  elseif ($video.Text -match '(?i)(?:last )?chapter \((\d+)\)') { $passage = "Luke " + $Matches[1] }
  $chapter = Get-Chapter $passage $video.Text
  $date = [datetime]$dateIso
  $slug = "$dateIso-" + (Slugify $title)
  $sermons += [pscustomobject]@{
    date = $dateIso
    dateLabel = $date.ToString("MMMM d, yyyy")
    title = $title
    passage = $passage
    chapter = $chapter
    slug = $slug
    url = "/luke/sermons/$slug/"
    notesAvailable = $false
    videoAvailable = $true
    videoId = $video.Id
    videoUrl = "https://youtu.be/$($video.Id)"
    notesHtml = ""
    searchText = $video.Text
    outlineHtml = ""
    preacher = ""
    notesSource = ""
  }
}

$guestIndexPath = Join-Path $root "data\luke-guest-notes\index.json"
if (Test-Path $guestIndexPath) {
  $guestIndex = [System.IO.File]::ReadAllText($guestIndexPath, $utf8) | ConvertFrom-Json
  foreach ($guest in @($guestIndex.sermons)) {
    $match = $sermons | Where-Object { $_.date -eq $guest.date } | Select-Object -First 1
    if (-not $match) { continue }
    if ($match.notesAvailable) { continue }
    $notePath = Join-Path $root ("data\luke-guest-notes\" + $guest.file)
    if (-not (Test-Path $notePath)) { continue }
    $guestNotes = Format-LukeReferences (Apply-SpellingCorrections ([System.IO.File]::ReadAllText($notePath, $utf8)))
    $notesHtml = Format-GuestNotesHtml $guestNotes
    $match.notesAvailable = $true
    $match.notesHtml = $notesHtml
    $match.outlineHtml = Get-Outline $notesHtml
    $match.searchText = ($guest.preacher + "`n" + $guestNotes).Trim()
    $match.preacher = [string]$guest.preacher
    if ($guest.passage) {
      $match.passage = [string]$guest.passage
      $match.chapter = Get-Chapter $match.passage $guestNotes
    }
  }
}

$recoveredIndexPath = Join-Path $root "data\luke-recovered-notes\index.json"
if (Test-Path $recoveredIndexPath) {
  $recoveredIndex = [System.IO.File]::ReadAllText($recoveredIndexPath, $utf8) | ConvertFrom-Json
  foreach ($recovered in @($recoveredIndex.sermons)) {
    $match = $sermons | Where-Object { $_.date -eq $recovered.date } | Select-Object -First 1
    if (-not $match) { continue }
    if ($match.notesAvailable) { continue }
    $notePath = Join-Path $root ("data\luke-recovered-notes\" + $recovered.file)
    if (-not (Test-Path $notePath)) { continue }
    $recoveredNotes = Format-LukeReferences (Apply-SpellingCorrections ([System.IO.File]::ReadAllText($notePath, $utf8)))
    $notesHtml = Format-NotesHtml $recoveredNotes
    $match.notesAvailable = $true
    $match.notesHtml = $notesHtml
    $match.outlineHtml = Get-Outline $notesHtml
    $match.searchText = $recoveredNotes
    if ($recovered.passage) {
      $match.passage = [string]$recovered.passage
      $match.chapter = Get-Chapter $match.passage $recoveredNotes
    }
  }
}

$reusedIndexPath = Join-Path $root "data\luke-reused-notes.json"
if (Test-Path $reusedIndexPath) {
  $reusedIndex = [System.IO.File]::ReadAllText($reusedIndexPath, $utf8) | ConvertFrom-Json
  foreach ($reuse in @($reusedIndex.sermons)) {
    $match = $sermons | Where-Object { $_.date -eq $reuse.date } | Select-Object -First 1
    $source = $sermons | Where-Object { $_.date -eq $reuse.from } | Select-Object -First 1
    if (-not $match -or -not $source) { continue }
    if ($match.notesAvailable) { continue }
    if (-not $source.notesAvailable) { continue }
    $match.notesAvailable = $true
    $match.notesHtml = $source.notesHtml
    $match.outlineHtml = $source.outlineHtml
    $match.searchText = $source.searchText
    $match.notesSource = [string]$source.dateLabel
  }
}

$passageOverridePath = Join-Path $root "data\luke-passage-overrides.json"
if (Test-Path $passageOverridePath) {
  $passageOverrides = [System.IO.File]::ReadAllText($passageOverridePath, $utf8) | ConvertFrom-Json
  foreach ($override in @($passageOverrides.sermons)) {
    $match = $sermons | Where-Object { $_.date -eq $override.date } | Select-Object -First 1
    if (-not $match) { continue }
    if ($override.passage) {
      $match.passage = Format-LukePassage ([string]$override.passage)
      $match.chapter = Get-Chapter $match.passage $match.searchText
    }
    if ($override.replaceLeadPassage -and $override.passage) {
      $from = [string]$override.replaceLeadPassage
      $to = [string]$override.passage
      if ($match.notesHtml) { $match.notesHtml = $match.notesHtml.Replace($from, $to) }
      if ($match.searchText) { $match.searchText = $match.searchText.Replace($from, $to) }
      if ($match.outlineHtml) { $match.outlineHtml = $match.outlineHtml.Replace($from, $to) }
    }
  }
}

$sermons = @($sermons | Sort-Object date, title)
# fill missing chapters from neighbors
for ($i = 0; $i -lt $sermons.Count; $i++) {
  if ($sermons[$i].chapter -lt 1) {
    if ($i -gt 0) { $sermons[$i].chapter = $sermons[$i - 1].chapter }
    else { $sermons[$i].chapter = 1 }
  }
  if (-not $sermons[$i].passage -and $sermons[$i].chapter -gt 0) {
    $sermons[$i].passage = "Luke " + $sermons[$i].chapter
  }
  $sermons[$i].passage = Format-LukePassage $sermons[$i].passage
}

# write notes files and catalog
$notesDir = Join-Path $root "data\luke-notes"
if (Test-Path $notesDir) { Remove-Item $notesDir -Recurse -Force }
New-Item -ItemType Directory -Path $notesDir | Out-Null
foreach ($s in $sermons) {
  if ($s.notesAvailable) {
    Write-Utf8 (Join-Path $notesDir ($s.slug + ".html")) $s.notesHtml
  }
}

$catalogSermons = foreach ($s in $sermons) {
  [pscustomobject]@{
    date = $s.date
    dateLabel = $s.dateLabel
    title = $s.title
    passage = $s.passage
    chapter = $s.chapter
    slug = $s.slug
    url = $s.url
    notesAvailable = $s.notesAvailable
    videoAvailable = $s.videoAvailable
    videoId = $s.videoId
    videoUrl = $s.videoUrl
    preacher = $s.preacher
    searchText = $s.searchText
  }
}
$catalog = [pscustomobject]@{
  series = "Luke"
  start = "2021-09-26"
  end = "2026-11-29"
  count = $sermons.Count
  sermons = $catalogSermons
}
Write-Utf8 (Join-Path $root "data\luke-series.json") ($catalog | ConvertTo-Json -Depth 6)

# clean old generated pages
$lukeRoot = Join-Path $root "luke"
if (Test-Path $lukeRoot) { Remove-Item $lukeRoot -Recurse -Force }
New-Item -ItemType Directory -Path $lukeRoot | Out-Null

function Sermon-ListHtml($items) {
  $lis = foreach ($s in $items) {
    $badges = ""
    if (-not $s.notesAvailable) { $badges += ' <span class="luke-badge luke-badge--gap">Notes unavailable</span>' }
    if (-not $s.videoAvailable) { $badges += ' <span class="luke-badge luke-badge--gap">Video unavailable</span>' }
    @"
      <li>
        <a href="$($s.url)">
          <span class="luke-list__date">$($s.dateLabel)</span>
          <span class="luke-list__title">$(Html $s.title)$badges</span>
          <span class="luke-meta">$(Html $s.passage)</span>
        </a>
      </li>
"@
  }
  return "<ul class=""luke-list"">" + ($lis -join "`n") + "</ul>"
}

function Sermon-CardHtml($items) {
  $seenChapters = @{}
  $cards = foreach ($s in $items) {
    $badges = ""
    if (-not $s.notesAvailable) { $badges += ' <span class="luke-badge luke-badge--gap">Notes unavailable</span>' }
    if (-not $s.videoAvailable) { $badges += ' <span class="luke-badge luke-badge--gap">Video unavailable</span>' }
    $videoLabel = if ($s.videoAvailable) { "Video" } else { "No video" }
    $notesLabel = if ($s.notesAvailable) { "Notes" } else { "No notes" }
    $search = Html (($s.title, $s.dateLabel, $s.passage, "Luke $($s.chapter)", $s.searchText) -join " ")
    $idAttr = ""
    $chapterNumber = [int]$s.chapter
    if (-not $seenChapters.ContainsKey($chapterNumber)) {
      $seenChapters[$chapterNumber] = $true
      $idAttr = ' id="luke-chapter-' + $chapterNumber + '"'
    }
    @"
        <a class="luke-sermon-card"$idAttr href="$($s.url)" data-luke-card data-chapter="$($s.chapter)" data-search="$search">
          <span class="luke-sermon-card__top">
            <span class="luke-sermon-card__title">$(Html $s.title)$badges</span>
            <span class="luke-sermon-card__passage">$(Html $s.passage)</span>
          </span>
          <span class="luke-sermon-card__bottom">
            <span class="luke-meta">$($s.dateLabel)</span>
            <span class="luke-meta">$videoLabel · $notesLabel</span>
          </span>
        </a>
"@
  }
  return "<div class=""luke-card-grid"" data-luke-archive>" + ($cards -join "`n") + "</div>"
}

# hub
$chapterCounts = @{}
1..24 | ForEach-Object {
  $chapterNumber = $_
  $chapterCounts[$chapterNumber] = @($sermons | Where-Object { $_.chapter -eq $chapterNumber }).Count
}
$infancyCount = @($sermons | Where-Object { $_.chapter -in 1, 2 }).Count
$galileeCount = @($sermons | Where-Object { $_.chapter -ge 3 -and $_.chapter -le 9 }).Count
$journeyCount = @($sermons | Where-Object { $_.chapter -ge 10 -and $_.chapter -le 19 }).Count
$passionCount = @($sermons | Where-Object { $_.chapter -ge 20 -and $_.chapter -le 24 }).Count
$chipHtml = '<button type="button" class="luke-chip" data-luke-chip="all" aria-pressed="true">All (' + $sermons.Count + ')</button>'
1..24 | ForEach-Object {
  $chipHtml += '<button type="button" class="luke-chip" data-luke-chip="' + $_ + '" aria-pressed="false">Luke ' + $_ + ' (' + $chapterCounts[$_] + ')</button>'
}
$hubBody = @"
      <section class="luke-hub-hero">
        <div>
          <p class="luke-kicker">Study Archive • Gospel of Luke</p>
          <h1>The Gospel of Luke</h1>
          <p class="luke-lead">Sermon notes, outlines, and weekly videos from Grace Baptist Church’s five-year verse-by-verse study of Luke, September 26, 2021 through November 29, 2026.</p>
          <div class="luke-hub-actions">
            <button class="luke-btn luke-btn--primary" type="button" data-luke-begin>Begin at Luke 1</button>
            <a class="luke-btn luke-btn--secondary" href="/luke/analytics/">Explore Series Analytics</a>
          </div>
        </div>
        <div class="luke-stat-grid">
          <article class="luke-stat-card"><span class="luke-stat-card__label">Total Messages</span><span class="luke-stat-card__value">$($sermons.Count)</span><span class="luke-stat-card__hint">Videos &amp; outlines</span></article>
          <article class="luke-stat-card"><span class="luke-stat-card__label">Chapters Covered</span><span class="luke-stat-card__value">24</span><span class="luke-stat-card__hint">Luke 1:1–24:53</span></article>
          <article class="luke-stat-card"><span class="luke-stat-card__label">Avg. per Chapter</span><span class="luke-stat-card__value">8.9</span><span class="luke-stat-card__hint">Peak: Ch. 9 ($($chapterCounts[9]))</span></article>
          <article class="luke-stat-card"><span class="luke-stat-card__label">Series Span</span><span class="luke-stat-card__value">2021–2026</span><span class="luke-stat-card__hint">Sep 26 – Nov 29</span></article>
        </div>
      </section>
      <div data-luke-results hidden class="luke-search-results"></div>
      <div data-luke-browse>
        <section class="luke-heatmap-panel">
          <div class="luke-heatmap-panel__head">
            <div>
              <h2>Sermons by Chapter</h2>
              <p class="luke-lead">Each block is one sermon. Select a block to open that message.</p>
            </div>
            <a class="luke-analytics-link" href="/luke/analytics/">View Series Analytics</a>
          </div>
          <div data-luke-heatmap></div>
        </section>
        <section class="luke-paths">
          <div class="luke-archive-head">
            <h2 class="luke-section-title">Explore by Gospel Movement</h2>
            <p class="luke-lead">Select a section to focus your reading</p>
          </div>
          <div class="luke-path-grid">
            <a class="luke-path-card" href="#luke-chapter-1" data-luke-path="1,2"><span class="luke-path-card__range">Luke 1–2</span><h3>The Infancy Narrative</h3><p>Prologue to Theophilus, John’s birth, and the Nativity.</p><span class="luke-path-card__count">$infancyCount sermons →</span></a>
            <a class="luke-path-card" href="#luke-chapter-3" data-luke-path="3,4,5,6,7,8,9"><span class="luke-path-card__range">Luke 3–9</span><h3>Galilean Ministry</h3><p>Temptation, calling the Twelve, miracles, and transfiguration.</p><span class="luke-path-card__count">$galileeCount sermons →</span></a>
            <a class="luke-path-card" href="#luke-chapter-10" data-luke-path="10,11,12,13,14,15,16,17,18,19"><span class="luke-path-card__range">Luke 10–19</span><h3>Journey to Jerusalem</h3><p>Parables of grace, prayer, and the cost of following Christ.</p><span class="luke-path-card__count">$journeyCount sermons →</span></a>
            <a class="luke-path-card" href="#luke-chapter-20" data-luke-path="20,21,22,23,24"><span class="luke-path-card__range">Luke 20–24</span><h3>Passion &amp; Resurrection</h3><p>Holy Week, Gethsemane, the Cross, and the Emmaus road.</p><span class="luke-path-card__count">$passionCount sermons →</span></a>
          </div>
        </section>
        <section id="luke-archive">
          <div class="luke-archive-head">
            <div>
              <h2>Sermon Archive</h2>
              <p class="luke-archive-count" data-luke-archive-count>Showing all $($sermons.Count) messages</p>
            </div>
            <button class="luke-chip" type="button" data-luke-reset hidden>Reset filter</button>
          </div>
          <div class="luke-chip-row" role="group" aria-label="Filter by chapter">$chipHtml</div>
          $(Sermon-CardHtml $sermons)
          <div class="luke-empty" data-luke-empty hidden>
            <p>No sermons matched your current filter.</p>
            <button class="luke-btn luke-btn--primary" type="button" data-luke-reset>View all chapters</button>
          </div>
        </section>
      </div>
"@
Write-Utf8 (Join-Path $lukeRoot "index.html") (Get-PageShell "Luke Series" $hubBody "")

$analyticsBody = @"
      <section class="luke-hero">
        <p class="luke-kicker">Luke Series • Study Patterns</p>
        <h1>Luke Series Analytics</h1>
        <p class="luke-lead">A public look at the 214-message study of Luke: where the sermons lingered, which Scriptures and writers appear in the notes, and a few lighter patterns from the outlines.</p>
      </section>
      <div data-luke-results hidden class="luke-search-results"></div>
      <div data-luke-analytics>
        <p class="luke-analytics-status">Loading analytics…</p>
      </div>
"@
Write-Utf8 (Join-Path $lukeRoot "analytics\index.html") (Get-PageShell "Luke Analytics" $analyticsBody "analytics")

# chapters
foreach ($ch in 1..24) {
  $n = "{0:d2}" -f $ch
  $items = @($sermons | Where-Object { $_.chapter -eq $ch })
  $prev = if ($ch -gt 1) { "<a href=""/luke/chapter-$('{0:d2}' -f ($ch-1))/"">Luke $($ch-1)</a>" } else { "<span></span>" }
  $next = if ($ch -lt 24) { "<a href=""/luke/chapter-$('{0:d2}' -f ($ch+1))/"">Luke $($ch+1)</a>" } else { "<span></span>" }
  $list = if ($items.Count) { Sermon-CardHtml $items } else { "<p class=""luke-gap"">No archived Luke sermons are filed under this chapter.</p>" }
  $body = @"
      <p class="luke-kicker"><a href="/luke/">Luke Series</a></p>
      <h1 class="luke-page-title">Luke $ch</h1>
      <p class="luke-lead">$($items.Count) sermon$(if($items.Count -eq 1){''}else{'s'}) in this chapter.</p>
      $list
      <div class="luke-pager">$prev $next</div>
"@
  Write-Utf8 (Join-Path $lukeRoot "chapter-$n\index.html") (Get-PageShell "Luke $ch" $body $n)
}

# sermons
for ($i = 0; $i -lt $sermons.Count; $i++) {
  $s = $sermons[$i]
  $prev = if ($i -gt 0) { $sermons[$i - 1] } else { $null }
  $next = if ($i -lt $sermons.Count - 1) { $sermons[$i + 1] } else { $null }
  $same = @($sermons | Where-Object { $_.passage -and (Get-PassageKey $_.passage) -eq (Get-PassageKey $s.passage) -and $_.slug -ne $s.slug })
  $videoBlock = if ($s.videoAvailable) {
    "<div class=""luke-video""><iframe src=""https://www.youtube.com/embed/$($s.videoId)"" title=""$(Html $s.title)"" allow=""accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"" allowfullscreen></iframe></div>"
  } else {
    "<p class=""luke-gap"">The weekly video for this sermon is not available in the archive.</p>"
  }
  $youtubeLink = if ($s.videoAvailable) { "<a class=""luke-btn luke-btn--secondary"" href=""$($s.videoUrl)"">Watch on YouTube</a>" } else { "" }
  $sourceNote = if ($s.notesAvailable -and $s.notesSource) { "<p class=""luke-note"">These notes are the same outline used on $($s.notesSource).</p>" } else { "" }
  $notesBlock = if ($s.notesAvailable) {
    "<article class=""luke-notes"">$($s.notesHtml)</article>"
  } else {
    "<p class=""luke-gap"">Sermon notes for this week are not in the source file. The video is included so the passage can still be studied.</p>"
  }
  $outline = if ($s.outlineHtml) { "<aside class=""luke-outline""><h2>Outline</h2>$($s.outlineHtml)</aside>" } else { "<aside class=""luke-outline""><h2>Outline</h2><p>No notes outline is available for this week.</p></aside>" }
  $related = ""
  if ($same.Count) {
    $related = "<section class=""luke-related""><h2>Other sermons on this passage</h2>$(Sermon-ListHtml $same)</section>"
  }
  $prevLink = if ($prev) { "<a class=""luke-btn luke-btn--secondary"" href=""$($prev.url)"">&larr; $(Html $prev.title)</a>" } else { "<a class=""luke-btn luke-btn--secondary"" href=""/luke/"">Luke Hub</a>" }
  $nextLink = if ($next) { "<a class=""luke-btn luke-btn--primary"" href=""$($next.url)"">Next: $(Html $next.title) &rarr;</a>" } else { "<a class=""luke-btn luke-btn--primary"" href=""/luke/"">Luke Hub</a>" }
  $ch = "{0:d2}" -f $s.chapter
  $messageNumber = $i + 1
  $body = @"
      <nav class="luke-breadcrumb" aria-label="Breadcrumb"><a href="/luke/">Luke Series</a><span>/</span><a href="/luke/chapter-$ch/">Luke $($s.chapter)</a><span>/</span><span>Message $messageNumber of $($sermons.Count)</span></nav>
      <div class="luke-sermon-head">
        <div>
          <h1 class="luke-page-title">$(Html $s.title)</h1>
          <p class="luke-meta">$($s.dateLabel) · <span class="luke-passage-chip">$(Html $s.passage)</span>$(if ($s.preacher) { " · " + (Html $s.preacher) })</p>
        </div>
        $youtubeLink
      </div>
      $videoBlock
      $sourceNote
      <div class="luke-layout">
        $outline
        $notesBlock
      </div>
      $related
      <div class="luke-pager">$prevLink $nextLink</div>
"@
  Write-Utf8 (Join-Path $lukeRoot "sermons\$($s.slug)\index.html") (Get-PageShell $s.title $body $ch -RefTagger)
}

# report
$report = @()
$report += "Parsed entries: $($parsed.Count)"
$report += "Luke notes kept: $($byDate.Count)"
$report += "Archive sermons: $($sermons.Count)"
$report += "Notes missing: $(@($sermons | Where-Object { -not $_.notesAvailable }).Count)"
$report += "Video missing: $(@($sermons | Where-Object { -not $_.videoAvailable }).Count)"
$report += "---- notes without video ----"
$sermons | Where-Object { -not $_.videoAvailable } | ForEach-Object { $report += "$($_.date) $($_.title)" }
$report += "---- video without notes ----"
$sermons | Where-Object { -not $_.notesAvailable } | ForEach-Object { $report += "$($_.date) $($_.title) $($_.videoId) $($_.passage)" }
$report += "---- skipped source dates ----"
foreach ($entry in $parsed) {
  if (-not $byDate.ContainsKey($entry.DateIso)) {
    $lead = ((Get-LeadLines $entry.Notes) | Select-Object -First 2) -join " / "
    $report += "$($entry.DateIso) $lead"
  }
}
Write-Utf8 (Join-Path $root "data\luke-build\build-report.txt") ($report -join "`n")
$report | ForEach-Object { Write-Output $_ }

& (Join-Path $PSScriptRoot "build-luke-analytics.ps1")
