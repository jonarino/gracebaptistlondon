$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$utf8 = New-Object System.Text.UTF8Encoding $false

function Write-Utf8([string]$Path, [string]$Text) {
  $dir = Split-Path $Path -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
  [System.IO.File]::WriteAllText($Path, $Text, $utf8)
}

function Read-Utf8([string]$Path) {
  return [System.IO.File]::ReadAllText($Path, $utf8)
}

function Html([string]$Text) {
  if ($null -eq $Text) { return "" }
  return [System.Net.WebUtility]::HtmlEncode($Text)
}

function Strip-Html([string]$HtmlText) {
  if ([string]::IsNullOrWhiteSpace($HtmlText)) { return "" }
  $text = [regex]::Replace($HtmlText, '<[^>]+>', ' ')
  $text = [System.Net.WebUtility]::HtmlDecode($text)
  return [regex]::Replace($text, '\s+', ' ').Trim()
}

function Get-NotePath($sermon) {
  $notesDir = Join-Path $root "data\luke-notes"
  $direct = Join-Path $notesDir ($sermon.slug + ".html")
  if (Test-Path $direct) { return $direct }
  $byDate = Get-ChildItem $notesDir -Filter ($sermon.date + "-*.html") | Select-Object -First 1
  if ($byDate) { return $byDate.FullName }
  return $null
}

$bookDefs = @(
  @{ name = "Genesis"; testament = "OT"; aliases = @("Genesis", "Gen", "Ge") },
  @{ name = "Exodus"; testament = "OT"; aliases = @("Exodus", "Exod", "Ex") },
  @{ name = "Leviticus"; testament = "OT"; aliases = @("Leviticus", "Lev") },
  @{ name = "Numbers"; testament = "OT"; aliases = @("Numbers", "Num") },
  @{ name = "Deuteronomy"; testament = "OT"; aliases = @("Deuteronomy", "Deut", "Dt") },
  @{ name = "Joshua"; testament = "OT"; aliases = @("Joshua", "Josh") },
  @{ name = "Judges"; testament = "OT"; aliases = @("Judges", "Judg", "Jug") },
  @{ name = "Ruth"; testament = "OT"; aliases = @("Ruth") },
  @{ name = "1 Samuel"; testament = "OT"; aliases = @("1 Samuel", "1 Sam", "1 Sa", "I Samuel") },
  @{ name = "2 Samuel"; testament = "OT"; aliases = @("2 Samuel", "2 Sam", "2 Sa", "II Samuel") },
  @{ name = "1 Kings"; testament = "OT"; aliases = @("1 Kings", "1 Kgs", "1 Ki", "I Kings") },
  @{ name = "2 Kings"; testament = "OT"; aliases = @("2 Kings", "2 Kgs", "2 Ki", "II Kings") },
  @{ name = "1 Chronicles"; testament = "OT"; aliases = @("1 Chronicles", "1 Chron", "1 Chr", "I Chronicles") },
  @{ name = "2 Chronicles"; testament = "OT"; aliases = @("2 Chronicles", "2 Chron", "2 Chr", "II Chronicles") },
  @{ name = "Ezra"; testament = "OT"; aliases = @("Ezra") },
  @{ name = "Nehemiah"; testament = "OT"; aliases = @("Nehemiah", "Neh") },
  @{ name = "Esther"; testament = "OT"; aliases = @("Esther", "Est") },
  @{ name = "Job"; testament = "OT"; aliases = @("Job") },
  @{ name = "Psalms"; testament = "OT"; aliases = @("Psalms", "Psalm", "Psa", "Ps") },
  @{ name = "Proverbs"; testament = "OT"; aliases = @("Proverbs", "Proverb", "Prov") },
  @{ name = "Ecclesiastes"; testament = "OT"; aliases = @("Ecclesiastes", "Eccl") },
  @{ name = "Song of Solomon"; testament = "OT"; aliases = @("Song of Solomon", "Song of Songs", "Canticles") },
  @{ name = "Isaiah"; testament = "OT"; aliases = @("Isaiah", "Isa") },
  @{ name = "Jeremiah"; testament = "OT"; aliases = @("Jeremiah", "Jer") },
  @{ name = "Lamentations"; testament = "OT"; aliases = @("Lamentations", "Lam") },
  @{ name = "Ezekiel"; testament = "OT"; aliases = @("Ezekiel", "Ezek") },
  @{ name = "Daniel"; testament = "OT"; aliases = @("Daniel", "Dan") },
  @{ name = "Hosea"; testament = "OT"; aliases = @("Hosea", "Hos") },
  @{ name = "Joel"; testament = "OT"; aliases = @("Joel") },
  @{ name = "Amos"; testament = "OT"; aliases = @("Amos") },
  @{ name = "Obadiah"; testament = "OT"; aliases = @("Obadiah", "Obad") },
  @{ name = "Jonah"; testament = "OT"; aliases = @("Jonah") },
  @{ name = "Micah"; testament = "OT"; aliases = @("Micah", "Mic") },
  @{ name = "Nahum"; testament = "OT"; aliases = @("Nahum", "Nah") },
  @{ name = "Habakkuk"; testament = "OT"; aliases = @("Habakkuk", "Hab") },
  @{ name = "Zephaniah"; testament = "OT"; aliases = @("Zephaniah", "Zeph") },
  @{ name = "Haggai"; testament = "OT"; aliases = @("Haggai", "Hag") },
  @{ name = "Zechariah"; testament = "OT"; aliases = @("Zechariah", "Zech") },
  @{ name = "Malachi"; testament = "OT"; aliases = @("Malachi", "Mal") },
  @{ name = "Matthew"; testament = "NT"; aliases = @("Matthew", "Matt", "Mt") },
  @{ name = "Mark"; testament = "NT"; aliases = @("Mark", "Mk") },
  @{ name = "Luke"; testament = "NT"; aliases = @("Luke", "Lk") },
  @{ name = "John"; testament = "NT"; aliases = @("John", "Jn") },
  @{ name = "Acts"; testament = "NT"; aliases = @("Acts") },
  @{ name = "Romans"; testament = "NT"; aliases = @("Romans", "Rom") },
  @{ name = "1 Corinthians"; testament = "NT"; aliases = @("1 Corinthians", "1 Cor", "I Corinthians") },
  @{ name = "2 Corinthians"; testament = "NT"; aliases = @("2 Corinthians", "2 Cor", "II Corinthians") },
  @{ name = "Galatians"; testament = "NT"; aliases = @("Galatians", "Gal") },
  @{ name = "Ephesians"; testament = "NT"; aliases = @("Ephesians", "Eph") },
  @{ name = "Philippians"; testament = "NT"; aliases = @("Philippians", "Phil") },
  @{ name = "Colossians"; testament = "NT"; aliases = @("Colossians", "Col") },
  @{ name = "1 Thessalonians"; testament = "NT"; aliases = @("1 Thessalonians", "1 Thess", "1 Thes", "I Thessalonians") },
  @{ name = "2 Thessalonians"; testament = "NT"; aliases = @("2 Thessalonians", "2 Thess", "2 Thes", "II Thessalonians") },
  @{ name = "1 Timothy"; testament = "NT"; aliases = @("1 Timothy", "1 Tim", "I Timothy") },
  @{ name = "2 Timothy"; testament = "NT"; aliases = @("2 Timothy", "2 Tim", "II Timothy") },
  @{ name = "Titus"; testament = "NT"; aliases = @("Titus") },
  @{ name = "Philemon"; testament = "NT"; aliases = @("Philemon", "Philem") },
  @{ name = "Hebrews"; testament = "NT"; aliases = @("Hebrews", "Heb") },
  @{ name = "James"; testament = "NT"; aliases = @("James", "Jas") },
  @{ name = "1 Peter"; testament = "NT"; aliases = @("1 Peter", "1 Pet", "I Peter") },
  @{ name = "2 Peter"; testament = "NT"; aliases = @("2 Peter", "2 Pet", "II Peter") },
  @{ name = "1 John"; testament = "NT"; aliases = @("1 John", "1 Jn", "I John") },
  @{ name = "2 John"; testament = "NT"; aliases = @("2 John", "2 Jn", "II John") },
  @{ name = "3 John"; testament = "NT"; aliases = @("3 John", "3 Jn", "III John") },
  @{ name = "Jude"; testament = "NT"; aliases = @("Jude") },
  @{ name = "Revelation"; testament = "NT"; aliases = @("Revelation", "Rev") }
)

$aliasEntries = foreach ($book in $bookDefs) {
  foreach ($alias in $book.aliases) {
    [pscustomobject]@{ alias = $alias; name = $book.name; testament = $book.testament }
  }
}
$aliasEntries = $aliasEntries | Sort-Object { $_.alias.Length } -Descending
$aliasPattern = ($aliasEntries | ForEach-Object { [regex]::Escape($_.alias) }) -join "|"
$citeRegex = [regex]::new("(?<![A-Za-z0-9])(?<book>$aliasPattern)\.?\s*(?<chapter>\d{1,3})(?::(?<verse>\d{1,3})(?:\s*[-,]\s*\d{1,3})?)?", "IgnoreCase")
$aliasMap = @{}
foreach ($entry in $aliasEntries) {
  $aliasMap[$entry.alias.ToLowerInvariant()] = $entry
}

$writerDefs = @(
  @{ name = "John MacArthur"; patterns = @("MacArthur", "John MacArthur") },
  @{ name = "Charles Spurgeon"; patterns = @("Spurgeon") },
  @{ name = "Warren Wiersbe"; patterns = @("Wiersbe") },
  @{ name = "J. C. Ryle"; patterns = @("J\.?\s*C\.?\s*Ryle", "Ryle") },
  @{ name = "William Barclay"; patterns = @("Barclay") },
  @{ name = "Matthew Henry"; patterns = @("Matthew Henry") },
  @{ name = "R. C. Sproul"; patterns = @("Sproul") },
  @{ name = "J. Vernon McGee"; patterns = @("McGee") },
  @{ name = "Adrian Rogers"; patterns = @("Adrian Rogers") },
  @{ name = "Vance Havner"; patterns = @("Havner") },
  @{ name = "Ray Pritchard"; patterns = @("Pritchard") },
  @{ name = "Darrell Bock"; patterns = @("Darrell Bock", "Bock") },
  @{ name = "Arnold Fruchtenbaum"; patterns = @("Fruchtenbaum") },
  @{ name = "Adam Clarke"; patterns = @("Adam Clarke") },
  @{ name = "J. R. Miller"; patterns = @("J\.?\s*R\.?\s*Miller") },
  @{ name = "A. W. Pink"; patterns = @("A\.?\s*W\.?\s*Pink") },
  @{ name = "G. Campbell Morgan"; patterns = @("Campbell Morgan") },
  @{ name = "Martyn Lloyd-Jones"; patterns = @("Lloyd-Jones") },
  @{ name = "John Piper"; patterns = @("Piper") },
  @{ name = "John Stott"; patterns = @("Stott") },
  @{ name = "D. A. Carson"; patterns = @("Carson") },
  @{ name = "Charles Stanley"; patterns = @("Charles Stanley") },
  @{ name = "David Guzik"; patterns = @("Guzik") },
  @{ name = "Thomas Constable"; patterns = @("Constable") },
  @{ name = "William MacDonald"; patterns = @("MacDonald") },
  @{ name = "A. T. Robertson"; patterns = @("Robertson") },
  @{ name = "Marvin Vincent"; patterns = @("Vincent") },
  @{ name = "Josephus"; patterns = @("Josephus") },
  @{ name = "Augustine"; patterns = @("Augustine") },
  @{ name = "John Calvin"; patterns = @("Calvin") },
  @{ name = "Martin Luther"; patterns = @("Luther") },
  @{ name = "Jonathan Edwards"; patterns = @("Edwards") },
  @{ name = "John Bunyan"; patterns = @("Bunyan") },
  @{ name = "A. W. Tozer"; patterns = @("Tozer") },
  @{ name = "J. I. Packer"; patterns = @("Packer") },
  @{ name = "Harry Ironside"; patterns = @("Ironside") },
  @{ name = "William Hendriksen"; patterns = @("Hendriksen") },
  @{ name = "R. C. H. Lenski"; patterns = @("Lenski") },
  @{ name = "John Phillips"; patterns = @("John Phillips") },
  @{ name = "J. Dwight Pentecost"; patterns = @("Dwight Pentecost", "D\.?\s*Pentecost") },
  @{ name = "John Walvoord"; patterns = @("Walvoord") },
  @{ name = "Lewis Sperry Chafer"; patterns = @("Chafer") },
  @{ name = "C. I. Scofield"; patterns = @("Scofield") },
  @{ name = "John Wesley"; patterns = @("John Wesley(?!\s+White)", "Charles Wesley", "Wesley:") },
  @{ name = "George Whitefield"; patterns = @("Whitefield") },
  @{ name = "D. L. Moody"; patterns = @("D\.?\s*L\.?\s*Moody", "Dwight Moody") },
  @{ name = "R. A. Torrey"; patterns = @("Torrey") },
  @{ name = "William Cowper"; patterns = @("Cowper") },
  @{ name = "J. C. Philpot"; patterns = @("Philpot") },
  @{ name = "J. N. Darby"; patterns = @("Darby") },
  @{ name = "F. F. Bruce"; patterns = @("F\.?\s*F\.?\s*Bruce") },
  @{ name = "Craig Keener"; patterns = @("Keener") },
  @{ name = "Leon Morris"; patterns = @("Leon Morris") },
  @{ name = "Norval Geldenhuys"; patterns = @("Geldenhuys") },
  @{ name = "Robert Stein"; patterns = @("Robert Stein") },
  @{ name = "Joel Green"; patterns = @("Joel Green") },
  @{ name = "Kenneth Bailey"; patterns = @("Kenneth Bailey") },
  @{ name = "Philip Yancey"; patterns = @("Yancey") },
  @{ name = "Max Lucado"; patterns = @("Lucado") },
  @{ name = "Chuck Swindoll"; patterns = @("Swindoll") },
  @{ name = "David Jeremiah"; patterns = @("David Jeremiah") },
  @{ name = "Tony Evans"; patterns = @("Tony Evans") },
  @{ name = "Alistair Begg"; patterns = @("Begg") },
  @{ name = "Sinclair Ferguson"; patterns = @("Ferguson") },
  @{ name = "John Owen"; patterns = @("John Owen") },
  @{ name = "Thomas Watson"; patterns = @("Thomas Watson") },
  @{ name = "Jeremiah Burroughs"; patterns = @("Burroughs") },
  @{ name = "Richard Sibbes"; patterns = @("Sibbes") },
  @{ name = "Stephen Charnock"; patterns = @("Charnock") },
  @{ name = "Thomas Manton"; patterns = @("Manton") },
  @{ name = "John Flavel"; patterns = @("Flavel") },
  @{ name = "Thomas Goodwin"; patterns = @("Goodwin") },
  @{ name = "William Gurnall"; patterns = @("Gurnall") },
  @{ name = "Charles Bridges"; patterns = @("Bridges") },
  @{ name = "Andrew Murray"; patterns = @("Andrew Murray") },
  @{ name = "E. M. Bounds"; patterns = @("Bounds") },
  @{ name = "Oswald Chambers"; patterns = @("Oswald Chambers") },
  @{ name = "C. S. Lewis"; patterns = @("C\.?\s*S\.?\s*Lewis") },
  @{ name = "G. K. Chesterton"; patterns = @("Chesterton") },
  @{ name = "Francis Schaeffer"; patterns = @("Schaeffer") },
  @{ name = "Josh McDowell"; patterns = @("McDowell") },
  @{ name = "Lee Strobel"; patterns = @("Strobel") },
  @{ name = "Tim Keller"; patterns = @("Tim Keller", "Timothy Keller") },
  @{ name = "Kent Hughes"; patterns = @("Kent Hughes", "K\.?\s*Hughes", "Hughes") },
  @{ name = "Ray Stedman"; patterns = @("Stedman") }
)

$stopWords = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
  "a","an","the","and","or","but","if","of","to","in","on","for","from","with","by","at","as","is","are","was","were","be","been","being","it","its","this","that","these","those","he","she","they","we","you","i","his","her","their","our","your","my","me","him","them","us","who","whom","which","what","when","where","why","how","not","no","yes","do","does","did","done","have","has","had","will","would","can","could","shall","should","may","might","must","than","then","so","too","very","just","also","into","over","after","before","about","up","out","off","down","again","further","once","here","there","all","any","both","each","few","more","most","other","some","such","only","own","same","too","s","t","don","now","part","week","jesus","christ","luke","john","lord","god","they","them"
), [StringComparer]::OrdinalIgnoreCase)

$skipHeadings = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
  "introduction","conclusion","transition","scripture reading","call to worship","outline","illustration"
), [StringComparer]::OrdinalIgnoreCase)

$cloudStopWords = [System.Collections.Generic.HashSet[string]]::new([string[]]@(
  "a","an","the","and","or","but","if","of","to","in","on","for","from","with","by","at","as","is","are","was","were","be","been","being","it","its","this","that","these","those","he","she","they","we","you","i","his","her","their","our","your","my","me","him","them","us","who","whom","which","what","when","where","why","how","not","no","yes","do","does","did","done","have","has","had","will","would","can","could","shall","should","may","might","must","than","then","so","too","very","just","also","into","over","after","before","about","up","out","off","down","again","further","once","here","there","all","any","both","each","few","more","most","other","some","such","only","own","same","now","part","week","luke","john",
  "because","through","even","still","never","another","much","every","always","without","while","until","upon","around","cannot","between","against","under","often","really","well","ever","dont","doesnt","didnt","isnt","wasnt","arent","werent","havent","hasnt","hadnt","wont","wouldnt","cant","couldnt","shouldnt","that's","there's",
  "people","things","thing","something","nothing","someone","anyone","everyone","like","come","came","comes","coming","know","knew","known","said","says","say","make","made","take","took","taken","give","given","gives","used","using","look","looking","looked","going","went","gone","want","wants","wanted","told","tell","heard","hear","find","found","call","called","bring","brought","become","became","means","meant","point","place","first","last","many","great","good","right","little","away","back","present","years","year","times","time","today","others","himself","herself","themselves","person","ones","whole","different","need","needs","needed","think","thought","see","seen","saw","get","got","getting","let","lets","put","puts","keep","kept","seem","seems","seemed","words",
  "introduction","conclusion","transition","outline","illustration","scripture",
  "jesus","christ","lord","god"
), [StringComparer]::OrdinalIgnoreCase)

foreach ($book in $bookDefs) {
  foreach ($token in (($book.name + " " + ($book.aliases -join " ")) -split "[^A-Za-z]+")) {
    $bookToken = $token.ToLowerInvariant()
    if ($bookToken.Length -lt 4) { continue }
    if (@("peter","james","john","luke","job") -contains $bookToken) { continue }
    [void]$cloudStopWords.Add($bookToken)
  }
}
foreach ($writer in $writerDefs) {
  $writerTokens = @($writer.name -split "[^A-Za-z]+" | Where-Object { $_ })
  if ($writerTokens.Count -gt 0) {
    $surname = $writerTokens[-1].ToLowerInvariant()
    if ($surname.Length -ge 4) { [void]$cloudStopWords.Add($surname) }
  }
}

$series = Read-Utf8 (Join-Path $root "data\luke-series.json") | ConvertFrom-Json
$sermons = @($series.sermons)
$reused = @{}
$reusedPath = Join-Path $root "data\luke-reused-notes.json"
if (Test-Path $reusedPath) {
  $reusedData = Read-Utf8 $reusedPath | ConvertFrom-Json
  foreach ($row in @($reusedData.sermons)) {
    $reuseDate = $row.date
    if ($reuseDate -is [datetime]) { $reuseDate = $reuseDate.ToString("yyyy-MM-dd") }
    $reused[[string]$reuseDate] = $row.from
  }
}

$bookCounts = @{}
$bookMeta = @{}
foreach ($book in $bookDefs) {
  $bookCounts[$book.name] = 0
  $bookMeta[$book.name] = $book.testament
}
$writerCounts = @{}
foreach ($writer in $writerDefs) { $writerCounts[$writer.name] = 0 }
$headingWordCounts = @{}
$headingWordYearCounts = @{}
$headingWordChapterSets = @{}
$noteWordCounts = @{}
$noteWordYearCounts = @{}
$noteWordChapterSets = @{}
$yearCounts = @{}
$titleGroups = @{}
$heatmap = @()
$guestWeeks = New-Object System.Collections.Generic.List[object]
$questionTitles = New-Object System.Collections.Generic.List[object]
$noteLengths = New-Object System.Collections.Generic.List[object]
$lukeCrossRefs = 0
$otCount = 0
$ntOtherCount = 0
$gospelParallels = @{ Matthew = 0; Mark = 0; John = 0 }
$reusedNoteWeeks = 0

foreach ($ch in 1..24) {
  $heatmap += [pscustomobject]@{ chapter = $ch; sermons = @() }
}

foreach ($sermon in $sermons) {
  $year = [int]$sermon.date.Substring(0, 4)
  if (-not $yearCounts.ContainsKey($year)) { $yearCounts[$year] = 0 }
  $yearCounts[$year]++

  if (-not $titleGroups.ContainsKey($sermon.title)) {
    $titleGroups[$sermon.title] = @()
  }
  $titleGroups[$sermon.title] += @([pscustomobject]@{
    date = $sermon.date
    dateLabel = $sermon.dateLabel
    title = $sermon.title
    passage = $sermon.passage
    url = $sermon.url
  })

  if ($sermon.title -match '\?') {
    $questionTitles.Add([pscustomobject]@{
      date = $sermon.date
      dateLabel = $sermon.dateLabel
      title = $sermon.title
      url = $sermon.url
    })
  }

  if ($sermon.preacher) {
    $guestWeeks.Add([pscustomobject]@{
      date = $sermon.date
      dateLabel = $sermon.dateLabel
      title = $sermon.title
      preacher = $sermon.preacher
      passage = $sermon.passage
      url = $sermon.url
    })
  }

  if ($reused.ContainsKey($sermon.date)) { $reusedNoteWeeks++ }

  $chapterIndex = [int]$sermon.chapter - 1
  $heatSermons = @($heatmap[$chapterIndex].sermons) + @([pscustomobject]@{
    date = $sermon.date
    dateLabel = $sermon.dateLabel
    title = $sermon.title
    passage = $sermon.passage
    url = $sermon.url
    year = $year
  })
  $heatmap[$chapterIndex].sermons = $heatSermons

  $notePath = Get-NotePath $sermon
  $plain = ""
  $htmlNotes = ""
  if ($notePath) {
    $htmlNotes = Read-Utf8 $notePath
    $plain = Strip-Html $htmlNotes
  } elseif ($sermon.searchText) {
    $plain = [string]$sermon.searchText
  }

  $noteLengths.Add([pscustomobject]@{
    date = $sermon.date
    dateLabel = $sermon.dateLabel
    title = $sermon.title
    url = $sermon.url
    chars = $plain.Length
  })

  if ($plain) {
    foreach ($match in $citeRegex.Matches($plain)) {
      $alias = $match.Groups["book"].Value
      $key = $alias.ToLowerInvariant()
      if (-not $aliasMap.ContainsKey($key)) { continue }
      $book = $aliasMap[$key]
      $chapterNum = [int]$match.Groups["chapter"].Value
      if ($book.name -eq "Luke") {
        if ($chapterNum -ne [int]$sermon.chapter) { $lukeCrossRefs++ }
        continue
      }
      $bookCounts[$book.name]++
      if ($book.testament -eq "OT") { $otCount++ } else { $ntOtherCount++ }
      if ($gospelParallels.ContainsKey($book.name)) { $gospelParallels[$book.name]++ }
    }

    foreach ($writer in $writerDefs) {
      $found = $false
      foreach ($pattern in $writer.patterns) {
        if ([regex]::IsMatch($plain, "(?<![A-Za-z])(?:$pattern)(?![A-Za-z])")) {
          $found = $true
          break
        }
      }
      if ($found) { $writerCounts[$writer.name]++ }
    }

    foreach ($word in ($plain -split '\s+')) {
      $token = ($word -replace '[^A-Za-z]', '').ToLowerInvariant()
      if ($token -eq "gods") { $token = "god" }
      elseif ($token -eq "christs") { $token = "christ" }
      elseif ($token -eq "lords") { $token = "lord" }
      if ($token.Length -lt 4) { continue }
      if ($cloudStopWords.Contains($token)) { continue }
      if (-not $noteWordCounts.ContainsKey($token)) { $noteWordCounts[$token] = 0 }
      $noteWordCounts[$token]++
      if (-not $noteWordYearCounts.ContainsKey($token)) {
        $noteWordYearCounts[$token] = @{}
        $noteWordChapterSets[$token] = @{}
      }
      $yearKey = [string]$year
      if (-not $noteWordYearCounts[$token].ContainsKey($yearKey)) { $noteWordYearCounts[$token][$yearKey] = 0 }
      $noteWordYearCounts[$token][$yearKey]++
      $noteWordChapterSets[$token][[int]$sermon.chapter] = $true
    }
  }

  if ($htmlNotes) {
    $headingMatches = [regex]::Matches($htmlNotes, '<h2[^>]*>(.*?)</h2>')
    $first = $true
    foreach ($hm in $headingMatches) {
      $heading = Strip-Html $hm.Groups[1].Value
      if ($first) { $first = $false; continue }
      $plainHeading = ($heading -replace '[^A-Za-z0-9\s]', ' ').Trim()
      if ($skipHeadings.Contains($plainHeading)) { continue }
      if ($plainHeading -eq $sermon.title) { continue }
      if (($plainHeading -replace '\s+', ' ') -eq (($sermon.title -replace '[^A-Za-z0-9\s]', ' ') -replace '\s+', ' ').Trim()) { continue }
      foreach ($word in ($plainHeading -split '\s+')) {
        $token = ($word -replace '[^A-Za-z]', '').ToLowerInvariant()
        if ($token.Length -lt 4) { continue }
        if ($stopWords.Contains($token)) { continue }
        if (-not $headingWordCounts.ContainsKey($token)) { $headingWordCounts[$token] = 0 }
        $headingWordCounts[$token]++
        if (-not $headingWordYearCounts.ContainsKey($token)) {
          $headingWordYearCounts[$token] = @{}
          $headingWordChapterSets[$token] = @{}
        }
        $yearKey = [string]$year
        if (-not $headingWordYearCounts[$token].ContainsKey($yearKey)) { $headingWordYearCounts[$token][$yearKey] = 0 }
        $headingWordYearCounts[$token][$yearKey]++
        $headingWordChapterSets[$token][[int]$sermon.chapter] = $true
      }
    }
  }
}

$books = New-Object System.Collections.Generic.List[object]
foreach ($entry in ($bookCounts.GetEnumerator() | Sort-Object Value -Descending)) {
  if ($entry.Value -gt 0 -and $entry.Key -ne "Luke") {
    $books.Add([pscustomobject]@{
      book = $entry.Key
      count = $entry.Value
      testament = $bookMeta[$entry.Key]
    })
  }
}

$writers = New-Object System.Collections.Generic.List[object]
foreach ($entry in ($writerCounts.GetEnumerator() | Sort-Object Value -Descending)) {
  if ($entry.Value -gt 0) {
    $writers.Add([pscustomobject]@{ name = $entry.Key; count = $entry.Value })
  }
}

$headingWords = New-Object System.Collections.Generic.List[object]
$headingSorted = @($headingWordCounts.GetEnumerator() | Sort-Object Value -Descending)
$headingLimit = [Math]::Min(40, $headingSorted.Count)
for ($i = 0; $i -lt $headingLimit; $i++) {
  $headingWords.Add([pscustomobject]@{ word = $headingSorted[$i].Key; count = $headingSorted[$i].Value })
}

$noteWords = New-Object System.Collections.Generic.List[object]
$noteSorted = @($noteWordCounts.GetEnumerator() | Sort-Object Value -Descending)
$timelineLimit = [Math]::Min(16, $noteSorted.Count)
for ($i = 0; $i -lt $timelineLimit; $i++) {
  $noteWords.Add([pscustomobject]@{ word = $noteSorted[$i].Key; count = $noteSorted[$i].Value })
}

$wordTimeline = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $noteWords.Count; $i++) {
  $word = [string]$noteWords[$i].word
  $byYear = New-Object System.Collections.Generic.List[object]
  $peakYear = 2021
  $peakCount = -1
  foreach ($timelineYear in 2021..2026) {
    $yearCount = 0
    $timelineYearKey = [string]$timelineYear
    if ($noteWordYearCounts.ContainsKey($word) -and $noteWordYearCounts[$word].ContainsKey($timelineYearKey)) {
      $yearCount = [int]$noteWordYearCounts[$word][$timelineYearKey]
    }
    $byYear.Add([pscustomobject]@{ year = [int]$timelineYear; count = $yearCount })
    if ($yearCount -gt $peakCount) {
      $peakCount = $yearCount
      $peakYear = [int]$timelineYear
    }
  }
  $chapters = @()
  if ($noteWordChapterSets.ContainsKey($word)) {
    $chapters = @($noteWordChapterSets[$word].Keys | ForEach-Object { [int]$_ } | Sort-Object)
  }
  $wordTimeline.Add([pscustomobject]@{
    word = $word
    count = [int]$noteWords[$i].count
    peakYear = $peakYear
    chapters = @($chapters)
    byYear = $byYear.ToArray()
  })
}

$sermonsByYear = New-Object System.Collections.Generic.List[object]
foreach ($entry in ($yearCounts.GetEnumerator() | Sort-Object Name)) {
  $sermonsByYear.Add([pscustomobject]@{ year = [int]$entry.Name; count = $entry.Value })
}

$multiWeekTitles = New-Object System.Collections.Generic.List[object]
$titleRows = New-Object System.Collections.Generic.List[object]
foreach ($titleKey in @($titleGroups.Keys)) {
  $group = $titleGroups[$titleKey]
  $groupCount = @($group).Count
  if ($groupCount -gt 1) {
    $titleRows.Add([pscustomobject]@{
      title = [string]$titleKey
      count = [int]$groupCount
      sermons = @($group)
    })
  }
}
foreach ($row in @($titleRows | Sort-Object count -Descending)) {
  $multiWeekTitles.Add($row)
}

$sortedLengths = @($noteLengths | Sort-Object chars -Descending)
$longestNotes = @($sortedLengths | Select-Object -First 5)
$shortestNotes = @($noteLengths | Where-Object { $_.chars -gt 0 } | Sort-Object chars | Select-Object -First 5)

$analytics = [pscustomobject]@{
  generated = (Get-Date).ToString("yyyy-MM-dd")
  note = "Counts are per preached week. Weeks that reused notes are included. Scripture and writer counts are approximate because the notes use mixed abbreviations and informal citations."
  overview = [pscustomobject]@{
    sermonCount = $sermons.Count
    start = $series.start
    end = $series.end
    startLabel = "September 26, 2021"
    endLabel = "November 29, 2026"
    chapterCount = 24
    guestWeeks = $guestWeeks.Count
    avgSermonsPerChapter = [math]::Round(($sermons.Count / 24), 1)
    reusedNoteWeeks = $reusedNoteWeeks
  }
  heatmap = @($heatmap)
  sermonsByYear = $sermonsByYear.ToArray()
  multiWeekTitles = $multiWeekTitles.ToArray()
  books = $books.ToArray()
  lukeCrossRefs = $lukeCrossRefs
  testamentMix = [pscustomobject]@{
    oldTestament = $otCount
    newTestament = $ntOtherCount
  }
  gospelParallels = [pscustomobject]@{
    Matthew = $gospelParallels.Matthew
    Mark = $gospelParallels.Mark
    John = $gospelParallels.John
  }
  writers = $writers.ToArray()
  guestWeeks = $guestWeeks.ToArray()
  headingWords = $headingWords.ToArray()
  wordTimeline = $wordTimeline.ToArray()
  questionTitles = $questionTitles.ToArray()
  longestNotes = @($longestNotes)
  shortestNotes = @($shortestNotes)
}

$json = $analytics | ConvertTo-Json -Depth 8
Write-Utf8 (Join-Path $root "data\luke-analytics.json") $json

Write-Output "Wrote data/luke-analytics.json"
Write-Output "Sermons: $($sermons.Count)"
Write-Output "Books cited: $($books.Count)"
Write-Output "Writers cited: $($writers.Count)"
Write-Output "Luke cross-refs: $lukeCrossRefs"
Write-Output "Top books:"
$books.ToArray() | Select-Object -First 8 | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.book, $_.count) }
Write-Output "Top writers:"
$writers.ToArray() | Select-Object -First 8 | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.name, $_.count) }
Write-Output "Top heading words:"
$headingWords.ToArray() | Select-Object -First 8 | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.word, $_.count) }
