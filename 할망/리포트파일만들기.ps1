# 할망/report.html 을 Word(report.docx) · Excel(report.xlsx) · PDF(report.pdf) 파일로 만듭니다.
# 숫자를 따로 다시 세지 않고, 리포트 화면이 계산한 숫자를 그대로 가져와요. (주소 끝에 ?export 를 붙이면 화면 맨 아래에 나옴)
# 필요한 것: Microsoft Edge, Word, Excel (실행: powershell -ExecutionPolicy Bypass -File 할망\리포트파일만들기.ps1)
param([string]$Dir = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)
$edge = @('C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe', 'C:\Program Files\Microsoft\Edge\Application\msedge.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
$work = Join-Path $env:TEMP ('halmang-report-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $work | Out-Null
$pageUrl = 'file:///' + (((Join-Path $Dir 'report.html') -replace '\\', '/' -split '/' | ForEach-Object { if ($_ -match ':$') { $_ } else { [uri]::EscapeDataString($_) } }) -join '/')

# ---------- 1. 리포트 화면에서 내용 꺼내기 ----------
$ErrorActionPreference = 'Continue'; Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$work\edge`"", '--virtual-time-budget=5000', '--dump-dom', "`"$pageUrl`?export`"") -RedirectStandardOutput "$work\dom.html" -RedirectStandardError "$work\edge.log" -NoNewWindow -Wait; $dom = [IO.File]::ReadAllText("$work\dom.html", $enc)   # 파일로 받아야 한글이 안 깨져요
$ErrorActionPreference = 'Stop'
$m = [regex]::Match($dom, '<pre id="export">(.*?)</pre>', 'Singleline')
if (-not $m.Success) { throw '리포트 화면에서 내용을 꺼내지 못했어요.' }
$D = [Net.WebUtility]::HtmlDecode($m.Groups[1].Value) | ConvertFrom-Json
"내용 꺼냄: 문항 $($D.questions.Count)개, 비교 $($D.cross.Count)개, 그룹 $($D.groups.Count)개, 응답 $($D.raw.Count - 1)건"
$SITE = 'https://ekfekf112-del.github.io/jeju-bootcamp/할망/'

# ---------- 2. Word ----------
function HtmlEsc($s) { [Net.WebUtility]::HtmlEncode([string]$s) }
function HtmlTable($rows, [int[]]$right = @(), [int[]]$widths = @()) {
  $o = '<table>'
  for ($i = 0; $i -lt @($rows).Count; $i++) {
    $tag = if ($i -eq 0) { 'th' } else { 'td' }
    $cells = @((0..(@($rows[$i]).Count - 1)) | ForEach-Object {
      $st = @(); if ($right -contains $_) { $st += 'text-align:right' }; if ($widths.Count -gt $_ -and $widths[$_]) { $st += "width:$($widths[$_])%" }
      $keep = if ($i -lt @($rows).Count - 1) { ';page-break-after:avoid' } else { '' }; "<$tag$(if ($st) { ' style="' + ($st -join ';') + '"' })><p style=""margin:0$keep"">$(HtmlEsc $rows[$i][$_])</p></$tag>" })
    $o += '<tr>' + ($cells -join '') + '</tr>'
  }
  $o + '</table>'
}
function AnaList($lines) { '<p class="ana">' + (($lines | ForEach-Object { '• ' + (HtmlEsc $_) }) -join '<br>') + '</p>' }
$css = @'
<style>
body{font-family:"Malgun Gothic";font-size:10pt;color:#191919}
h1{font-size:20pt;color:#1d3150;margin:0 0 4pt}
h2{font-size:14pt;color:#2f4a6d;border-bottom:1.5pt solid #d99a16;padding-bottom:2pt;margin:18pt 0 6pt}
h3{font-size:11.5pt;color:#1d3150;margin:12pt 0 2pt}
p{margin:0 0 5pt;line-height:1.45}
.meta{color:#666666;font-size:9pt}
.note{background:#fbf1dc;color:#6b4300;padding:6pt;border:0.5pt solid #e6c98a}
.ana{background:#eceff6;padding:5pt;border-left:2.5pt solid #d99a16}
.small{color:#666666;font-size:8.5pt}
table{border-collapse:collapse;width:100%;margin:3pt 0 6pt}
th{background:#2f4a6d;color:#ffffff;font-size:9pt;padding:3pt 5pt;border:0.5pt solid #2f4a6d;text-align:left}
td{font-size:9pt;padding:3pt 5pt;border:0.5pt solid #c9cfdd;vertical-align:top}
</style>
'@
$b = "<html><head><meta charset=""utf-8""><title>$(HtmlEsc $D.title)</title>$css</head><body>"
$b += "<h1>$(HtmlEsc $D.title)</h1><p class=""meta"">할망의 미완성 제주 · 앱 기획 · $(HtmlEsc $D.sub)</p><p class=""note"">⚠ $(HtmlEsc $D.notice)</p>"
$b += '<h2>요약 숫자</h2>' + (HtmlTable (@(, @('항목', '값', '설명')) + @($D.kpis | ForEach-Object { , @($_) })) @(1) @(30, 15, 55))
$b += "<h2>$(HtmlEsc $D.sections[0])</h2>"
$k = 0; foreach ($ins in $D.insights) { $k++; $b += "<h3>$k. $(HtmlEsc $ins.title)</h3><p><b>근거</b>  $(HtmlEsc $ins.ev)</p><p><b>앱 반영</b>  $(HtmlEsc $ins.act)</p>" }
$b += "<h2>$(HtmlEsc $D.sections[1])</h2><p>$(HtmlEsc $D.segNote)</p>"
$sum = @(, @('그룹', '인원', '가장 큰 망설임', '가장 원하는 기능', '앱 사용 의향')) + @($D.groups | ForEach-Object { $f = @{}; $_.facts | ForEach-Object { $f[$_[0]] = $_[1] }; , @($_.plain, $_.size, $f['가장 큰 망설임'], $f['가장 원하는 기능'], $f['앱 사용 의향']) })
$b += HtmlTable $sum @() @(22, 12, 26, 26, 14)
foreach ($g in $D.groups) {
  $p = $g.persona
  $b += "<h3>$(HtmlEsc $g.name) · $(HtmlEsc $g.size)</h3><p>$(HtmlEsc $g.desc)</p><p class=""small"">나눈 기준: $(HtmlEsc $g.rule)</p>"
  $b += HtmlTable (@(, @('특징', '설문 결과')) + @($g.facts | ForEach-Object { , @($_) })) @() @(22, 78)
  $b += HtmlTable @(@("페르소나 (가상 인물)", $p.name), @('여행 모습', $p.travel), @('바라는 것', $p.goal), @('불편한 점', $p.pain), @('원하는 기능', $p.wish), @('한마디', ([string][char]0x201C + $p.quote + [char]0x201D))) @() @(22, 78)
}
$secOf = @{ q1 = 2; q4 = 3; q7 = 4 }
foreach ($q in $D.questions) {
  if ($secOf.ContainsKey($q.id)) { $b += "<h2>$(HtmlEsc $D.sections[$secOf[$q.id]])</h2>" }
  $b += "<h3>$($q.id.Substring(1)). $(HtmlEsc $q.title)</h3><p class=""meta"">$(HtmlEsc $q.meta)</p>" + (HtmlTable $q.table @(1, 2) @(64, 18, 18)) + (AnaList $q.analysis)
}
$b += "<h2>$(HtmlEsc $D.sections[5])</h2><p>$(HtmlEsc $D.crossNote)</p>"
foreach ($x in $D.cross) { $b += "<h3>$(HtmlEsc $x.title)</h3><p class=""meta"">$(HtmlEsc $x.meta)</p>" + (HtmlTable $x.table @(1, 2, 3, 4) @(36, 16, 16, 16, 16)) + (AnaList $x.analysis) }
$b += "<h2>$(HtmlEsc $D.sections[6])</h2><p class=""meta"">$(HtmlEsc $D.q10.meta)</p>" + (HtmlTable $D.q10.table @(1, 2) @(64, 18, 18))
foreach ($g in $D.q10.groups) { $b += "<p><b>$(HtmlEsc $g.label)</b> ($(HtmlEsc $g.n))<br>" + (($g.quotes | ForEach-Object { '· ' + (HtmlEsc $_) }) -join '<br>') + '</p>' }
$b += AnaList $D.q10.analysis
$b += "<h2>함께 보기</h2><p>웹 리포트 (그래프 포함): $(HtmlEsc ($SITE + 'report.html'))<br>설문 화면: $(HtmlEsc ($SITE + 'survey.html'))<br>설문지: $(HtmlEsc ($SITE + '설문지.html'))<br>기획서: https://ekfekf112-del.github.io/jeju-bootcamp/1일차/기획서.html</p>"
$b += '</body></html>'
[IO.File]::WriteAllText("$work\doc.html", $b, (New-Object System.Text.UTF8Encoding($true)))

$wd = New-Object -ComObject Word.Application; $wd.Visible = $false; $wd.DisplayAlerts = 0
try {
  $doc = $wd.Documents.Open("$work\doc.html", $false, $false, $false)
  $ps = $doc.PageSetup; $ps.PaperSize = 7; $ps.TopMargin = 51; $ps.BottomMargin = 51; $ps.LeftMargin = 51; $ps.RightMargin = 51
  foreach ($sid in -2, -3, -4) { $doc.Styles.Item($sid).ParagraphFormat.KeepWithNext = -1 }   # 제목 1~3은 다음 줄과 같은 쪽에
  $ft = $doc.Sections.Item(1).Footers.Item(1); $ft.Range.Text = '할망의 미완성 제주 · 설문 리포트 · '; $ft.Range.Font.Size = 8; $ft.Range.Font.Color = 8947848; $ft.Range.ParagraphFormat.Alignment = 1
  $rr = $ft.Range; $rr.Collapse(0); [void]$rr.Move(1, -1); [void]$doc.Fields.Add($rr, 33)   # 쪽 번호
  $doc.SaveAs2("$work\report.docx", 16)   # 한글 폴더에 바로 저장하면 Word가 멈출 때가 있어서, 임시 폴더에 저장한 뒤 복사
  "Word: $($doc.ComputeStatistics(2))쪽, 표 $($doc.Tables.Count)개"
  $doc.Close($false); Copy-Item "$work\report.docx" (Join-Path $Dir 'report.docx') -Force
} finally { try { foreach ($od in @($wd.Documents)) { $od.Close($false) } } catch {}; $wd.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($wd) }

# ---------- 3. Excel ----------
$xl = New-Object -ComObject Excel.Application; $xl.Visible = $false; $xl.DisplayAlerts = $false
try {
  $wb = $xl.Workbooks.Add()
  while ($wb.Worksheets.Count -lt 6) { [void]$wb.Worksheets.Add([Type]::Missing, $wb.Worksheets.Item($wb.Worksheets.Count)) }
  $names = @('요약', '문항별 결과', '습관별 비교', '대표 그룹·페르소나', '자유 의견', '응답 원본')
  for ($i = 0; $i -lt 6; $i++) { $wb.Worksheets.Item($i + 1).Name = $names[$i] }
  $toNum = { param($s) $v = [string]$s; if ($v -match '^\d+$') { [double]$v } elseif ($v -match '^(\d+)%$') { [double]$Matches[1] / 100 } else { $v } }
  function Put($ws, [int]$row, $rows, [switch]$head, [switch]$conv) {
    $rc = @($rows).Count; if (-not $rc) { return $row }
    $cc = (@($rows) | ForEach-Object { @($_).Count } | Measure-Object -Maximum).Maximum
    $arr = New-Object 'object[,]' $rc, $cc
    for ($i = 0; $i -lt $rc; $i++) { for ($j = 0; $j -lt @($rows[$i]).Count; $j++) { $v = $rows[$i][$j]; $arr[$i, $j] = if ($conv -and $i -gt 0) { & $toNum $v } else { [string]$v } } }
    $rg = $ws.Range($ws.Cells.Item($row, 1), $ws.Cells.Item($row + $rc - 1, $cc)); $rg.Value2 = $arr
    if ($head) { $h = $ws.Range($ws.Cells.Item($row, 1), $ws.Cells.Item($row, $cc)); $h.Font.Bold = $true; $h.Font.Color = 16777215; $h.Interior.Color = 7162415 }
    $rg.Borders.LineStyle = 1; $rg.Borders.Color = 14536649
    return ($row + $rc)
  }
  function Title($ws, [int]$row, $text, $size = 12) { $c = $ws.Cells.Item($row, 1); $c.Value2 = [string]$text; $c.Font.Bold = $true; $c.Font.Size = $size; $c.Font.Color = 5255453; return ($row + 1) }
  function Line($ws, [int]$row, $text) { $c = $ws.Cells.Item($row, 1); $c.Value2 = [string]$text; $c.Font.Color = 6710886; return ($row + 1) }

  # 요약
  $ws = $wb.Worksheets.Item(1); $r = Title $ws 1 $D.title 16; $r = Line $ws $r $D.sub; $r = Line $ws $r ('⚠ ' + $D.notice); $r++
  $r = Title $ws $r '요약 숫자'; $r = Put $ws $r (@(, @('항목', '값', '설명')) + @($D.kpis | ForEach-Object { , @($_) })) -head; $r++
  $r = Title $ws $r $D.sections[0]; $k = 0
  $r = Put $ws $r (@(, @('번호', '인사이트', '근거', '앱 반영')) + @($D.insights | ForEach-Object { $k++; , @("$k", $_.title, $_.ev, $_.act) })) -head
  $ws.Columns.Item(1).ColumnWidth = 26; $ws.Columns.Item(2).ColumnWidth = 40; $ws.Columns.Item(3).ColumnWidth = 60; $ws.Columns.Item(4).ColumnWidth = 60
  $ws.Range("B$($r-5):D$($r-1)").WrapText = $true; $ws.Range("A$($r-5):D$($r-1)").VerticalAlignment = -4160

  # 문항별 결과
  $ws = $wb.Worksheets.Item(2); $r = 1
  foreach ($q in $D.questions) {
    $r = Title $ws $r "$($q.id.Substring(1)). $($q.title)"; $r = Line $ws $r $q.meta
    $top = $r + 1; $r = Put $ws $r $q.table -head -conv; $ws.Range("C$($top):C$($r-1)").NumberFormat = '0%'
    foreach ($a in $q.analysis) { $r = Line $ws $r ('• ' + $a) }; $r++
  }
  $ws.Columns.Item(1).ColumnWidth = 62; $ws.Columns.Item(2).ColumnWidth = 10; $ws.Columns.Item(3).ColumnWidth = 10

  # 습관별 비교: "4명 · 29%" 를 명과 비율 두 칸으로 나눔
  $ws = $wb.Worksheets.Item(3); $r = Title $ws 1 $D.sections[5] 14; $r = Line $ws $r $D.crossNote; $r++
  foreach ($x in $D.cross) {
    $r = Title $ws $r $x.title; $r = Line $ws $r $x.meta
    $hd = @('답변'); foreach ($c in @($x.table[0] | Select-Object -Skip 1)) { $hd += "$c 명"; $hd += "$c 비율" }
    $rows = @(, $hd) + @($x.table | Select-Object -Skip 1 | ForEach-Object { $o = @($_[0]); foreach ($c in @($_ | Select-Object -Skip 1)) { $mm = [regex]::Match($c, '(\d+)명 · (\d+)%'); $o += [double]$mm.Groups[1].Value; $o += [double]$mm.Groups[2].Value / 100 }; , $o })
    $top = $r + 1; $r = Put $ws $r $rows -head
    foreach ($col in 'C', 'E', 'G', 'I') { $ws.Range("$col$($top):$col$($r-1)").NumberFormat = '0%' }
    foreach ($a in $x.analysis) { $r = Line $ws $r ('• ' + $a) }; $r++
  }
  $ws.Columns.Item(1).ColumnWidth = 58; for ($c = 2; $c -le 9; $c++) { $ws.Columns.Item($c).ColumnWidth = 13 }

  # 대표 그룹·페르소나
  $ws = $wb.Worksheets.Item(4); $r = Title $ws 1 $D.sections[1] 14; $r = Line $ws $r $D.segNote; $r++
  $fk = @($D.groups[0].facts | ForEach-Object { $_[0] })
  $rows = @(, (@('그룹', '인원', '나눈 기준', '설명') + $fk + @('페르소나', '여행 모습', '바라는 것', '불편한 점', '원하는 기능', '한마디')))
  foreach ($g in $D.groups) { $p = $g.persona; $rows += , (@($g.name, $g.size, $g.rule, $g.desc) + @($g.facts | ForEach-Object { $_[1] }) + @($p.name, $p.travel, $p.goal, $p.pain, $p.wish, $p.quote)) }
  $top = $r; $r = Put $ws $r $rows -head
  $ws.Range($ws.Cells.Item($top, 1), $ws.Cells.Item($r - 1, $rows[0].Count)).WrapText = $true
  $ws.Range($ws.Cells.Item($top, 1), $ws.Cells.Item($r - 1, $rows[0].Count)).VerticalAlignment = -4160
  for ($c = 1; $c -le $rows[0].Count; $c++) { $ws.Columns.Item($c).ColumnWidth = 24 }

  # 자유 의견
  $ws = $wb.Worksheets.Item(5); $r = Title $ws 1 $D.q10.title 14; $r = Line $ws $r $D.q10.meta; $r++
  $rows = @(, @('묶음', '같은 의견 수', '의견'))
  foreach ($g in $D.q10.groups) { foreach ($qt in $g.quotes) { $mm = [regex]::Match($qt, '^(.*?)\s*×(\d+)$'); if ($mm.Success) { $rows += , @($g.label, [double]$mm.Groups[2].Value, $mm.Groups[1].Value) } else { $rows += , @($g.label, [double]1, $qt) } } }
  $r = Put $ws $r $rows -head; $r++
  foreach ($a in $D.q10.analysis) { $r = Line $ws $r ('• ' + $a) }
  $ws.Columns.Item(1).ColumnWidth = 40; $ws.Columns.Item(2).ColumnWidth = 12; $ws.Columns.Item(3).ColumnWidth = 80

  # 응답 원본 (+ 대표 그룹)
  $ws = $wb.Worksheets.Item(6)
  $rows = @(, (@($D.raw[0]) + '대표 그룹'))
  for ($i = 1; $i -lt $D.raw.Count; $i++) { $rows += , (@([double]$D.raw[$i][0]) + @($D.raw[$i] | Select-Object -Skip 1) + $D.rowGroup[$i - 1]) }
  $r = Put $ws 1 $rows -head
  $ws.Range("A2:A$($r-1)").NumberFormat = 'yyyy-mm-dd hh:mm:ss'
  $ws.Columns.Item(1).ColumnWidth = 19; for ($c = 2; $c -le 12; $c++) { $ws.Columns.Item($c).ColumnWidth = 30 }
  $ws.Rows.Item(1).WrapText = $true; $ws.Activate(); $xl.ActiveWindow.SplitRow = 1; $xl.ActiveWindow.FreezePanes = $true

  foreach ($s in @($wb.Worksheets)) { $s.Cells.Font.Name = 'Malgun Gothic' }
  $wb.Worksheets.Item(1).Activate()
  $wb.SaveAs("$work\report.xlsx", 51); "Excel: 시트 $($wb.Worksheets.Count)개"
  $wb.Close($false); Copy-Item "$work\report.xlsx" (Join-Path $Dir 'report.xlsx') -Force
} finally { try { foreach ($ow in @($xl.Workbooks)) { $ow.Close($false) } } catch {}; $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) }

# ---------- 4. PDF (그래프가 들어간 웹 리포트를 A4로 인쇄) ----------
$pdf = Join-Path $Dir 'report.pdf'
$ErrorActionPreference = 'Continue'; & $edge --headless=new --disable-gpu --no-first-run --user-data-dir="$work\edge" --no-pdf-header-footer --virtual-time-budget=5000 --print-to-pdf="$pdf" $pageUrl 2>$null | Out-Null
"PDF: $([math]::Round((Get-Item $pdf).Length / 1KB))KB"
Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
