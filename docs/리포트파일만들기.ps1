# report.html 안의 응답 데이터·분석 글·인사이트·대표 그룹으로 report.docx 와 report.xlsx 를 만듭니다.
# 숫자는 이 스크립트가 원본 응답에서 직접 다시 셉니다. (실행: 저장소 폴더에서 powershell -File docs\리포트파일만들기.ps1)
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [string]$Check = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
$utf8 = New-Object System.Text.UTF8Encoding($false)
$html = [System.IO.File]::ReadAllText((Join-Path $Root 'report.html'), $utf8)

# ---------- report.html 에서 내용 꺼내기 ----------
$rawLine = ($html -split "`n" | Where-Object { $_ -like 'const RAW = *' } | Select-Object -First 1).Trim()
$RAW = $rawLine.Substring(12).TrimEnd(';') | ConvertFrom-Json
$HEAD = $RAW[0]
$ROWS = @($RAW | Select-Object -Skip 1 | Where-Object { [string]$_[10] -notmatch '^\[테스트' })
$N = $ROWS.Count

$ANALYSIS = @{}
$ablock = [regex]::Match($html, 'const ANALYSIS = \{(.*?)\n\};', 'Singleline').Groups[1].Value
foreach ($m in [regex]::Matches($ablock, "(\w+):\[\s*'([^']*)'\s*,\s*'([^']*)'\s*\]", 'Singleline')) {
  $ANALYSIS[$m.Groups[1].Value] = @($m.Groups[2].Value, $m.Groups[3].Value)
}
$dec = { param($s) [System.Net.WebUtility]::HtmlDecode(($s -replace '<[^>]+>', '').Trim()) }
$INSIGHTS = @(foreach ($m in [regex]::Matches($html, '<li>\s*<h3>(.*?)</h3>\s*<p class="ev"><span>근거</span>(.*?)</p>\s*<p class="act"><span>앱 반영</span>(.*?)</p>', 'Singleline')) {
  [pscustomobject]@{ title = & $dec $m.Groups[1].Value; ev = & $dec $m.Groups[2].Value; act = & $dec $m.Groups[3].Value }
})
$SEGMENTS = [regex]::Match($html, '<script type="application/json" id="segments-data">(.*?)</script>', 'Singleline').Groups[1].Value | ConvertFrom-Json
if ($ANALYSIS.Count -lt 14 -or $INSIGHTS.Count -ne 5 -or @($SEGMENTS).Count -ne 4) { throw "report.html 내용을 다 못 읽었어요 (분석 $($ANALYSIS.Count), 인사이트 $($INSIGHTS.Count), 그룹 $(@($SEGMENTS).Count))" }

# ---------- 집계 (보기 이름이 답 안에 들어 있는지로 셈) ----------
$OPTS = @{
  4 = @('버스 노선을 알기 어려움','버스 도착 시간을 알기 어려움','주차할 곳 찾기','갑작스러운 날씨 변화 (바람, 비, 안개)','식당·카페 대기 시간','식당·카페 영업시간을 알기 어려움','관광지 혼잡도를 미리 알기 어려움','오름·관광지가 출입 통제 중인지 알기 어려움','오름·관광지 휴무일을 알기 어려움','화장실 위치를 찾기 어려움','입장료를 미리 알기 어려움','음식값을 미리 알기 어려움','외국어 안내 부족','불편했던 점이 없었다')
  6 = @('포털 검색 (네이버, 구글 등)','지도 앱','인스타그램·유튜브 등 SNS','여행 블로그·카페','제주 공식 관광 사이트·앱','현지 사람, 숙소 직원에게 물어봄','따로 찾아보지 않았다')
  8 = @('날씨에 맞춘 코스 추천','관광지·오름 혼잡도 알림','관광지·오름 출입 통제 알림','버스 도착 시간 안내','주차장 빈자리 정보','근처 식당 대기 정보','제주 이야기(전설, 역사) 안내','쓰고 싶은 기능이 없다')
}
$MAIN = @('혼자','친구·연인','가족 (아이 동반)','가족 (아이 없음)','단체·회사')
$TYPES = $MAIN + '기타'
$SHORT = @{ '가족 (아이 동반)' = '가족·아이 동반'; '가족 (아이 없음)' = '가족·아이 없음' }
function Get-Pct($n, $d) { if ($d -eq 0) { return 0 }; [int][math]::Floor(($n / $d) * 100 + 0.5) }
function Get-Answers($row, $q) {
  $v = ([string]$row[$q]).Trim(); if (-not $v) { return @() }
  if ($OPTS.ContainsKey($q)) { return @($OPTS[$q] | Where-Object { $v.Contains($_) } | Sort-Object { $v.IndexOf($_) }) }
  if ($q -eq 2 -and -not ($MAIN -contains $v)) { return @('기타') }
  return @($v)
}
function Get-Type($row) { if ($MAIN -contains $row[2]) { $row[2] } else { '기타' } }
# 많이 나온 순서 (같으면 먼저 나온 순서), order 를 주면 그 순서대로
function Get-Tally($rows, $q, $order = $null, $exclude = @()) {
  $m = [ordered]@{}; $first = @{}; $answered = 0; $i = 0
  foreach ($r in $rows) {
    $a = @(Get-Answers $r $q); if ($a.Count) { $answered++ }
    foreach ($x in $a) { if ($exclude -contains $x) { continue }; if (-not $m.Contains($x)) { $m[$x] = 0; $first[$x] = $i++ }; $m[$x]++ }
  }
  $items = @($m.Keys | ForEach-Object { [pscustomobject]@{ label = $_; n = $m[$_]; first = $first[$_] } })
  if ($order) { $items = @($items | Sort-Object { $order.IndexOf($_.label) }) }
  else { $items = @($items | Sort-Object @{ e = { [int]($_.label -eq '기타') } }, @{ e = { $_.n }; Descending = $true }, @{ e = { $_.first } }) }
  [pscustomobject]@{ items = $items; answered = $answered }
}
$AGE = @('10대','20대','30대','40대','50대','60대 이상')
$ORDER5 = @('일정은 그대로였다','일정을 일부 바꿨다','계획한 곳을 아예 가지 못했다')
$ORDER9 = @('쓸 것 같다','잘 모르겠다','쓰지 않을 것 같다','8번에서 "없다"를 골랐다')
$QR = @{}
foreach ($q in 1..9) {
  $QR[$q] = switch ($q) { 1 { Get-Tally $ROWS 1 $AGE } 5 { Get-Tally $ROWS 5 $ORDER5 } 9 { Get-Tally $ROWS 9 $ORDER9 } default { Get-Tally $ROWS $q } }
}
$qTitle = { param($q) ([string]$HEAD[$q]) -replace '\s*\((모두 고르기|최대 2개|선택)\)\s*$', '' }
$qMeta = @{ 1 = '하나 고르기'; 2 = '하나 고르기'; 3 = '하나 고르기'; 4 = '여러 개 고르기 · 비율은 응답자 수 기준'; 5 = "4번에서 ""없었다""를 고른 $($N - $QR[5].answered)명은 건너뜀"; 6 = '여러 개 고르기 · 비율은 응답자 수 기준'; 7 = '하나 고르기'; 8 = '최대 2개 고르기 · 비율은 응답자 수 기준'; 9 = '하나 고르기' }

# 주관식 묶음 (report.html 과 같은 순서로 먼저 맞는 묶음에 넣음)
$Q10G = @(@('외국어 안내','영어|English|外国|외국어'), @('아이 동반 편의시설 (화장실·수유실)','화장실|수유실'), @('주차 정보','주차'), @('출입 통제·휴무 정보','통제|휴무'), @('날씨에 맞춘 대체 코스','비 오는|날씨'), @('식당·명소 대기와 혼잡','대기|웨이팅|혼잡'), @('버스 도착 정보','버스'), @('혼자 걷기 좋은 코스','혼자|걷기'))
$texts = @($ROWS | ForEach-Object { (([string]$_[10]) -replace '^\[가상 응답\]\s*', '').Trim() } | Where-Object { $_ })
$bucket = [ordered]@{}
foreach ($t in $texts) {
  $g = '기타'; foreach ($p in $Q10G) { if ($t -match $p[1]) { $g = $p[0]; break } }
  if (-not $bucket.Contains($g)) { $bucket[$g] = [ordered]@{} }
  if (-not $bucket[$g].Contains($t)) { $bucket[$g][$t] = 0 }; $bucket[$g][$t]++
}
$i = 0
$Q10 = @($bucket.Keys | ForEach-Object { $mm = $bucket[$_]; [pscustomobject]@{ label = $_; n = ($mm.Values | Measure-Object -Sum).Sum; first = $i++; quotes = @($mm.Keys | Sort-Object @{ e = { $mm[$_] }; Descending = $true } | ForEach-Object { if ($mm[$_] -gt 1) { "$_ (×$($mm[$_]))" } else { $_ } }) } } |
  Sort-Object @{ e = { $_.n }; Descending = $true }, @{ e = { [int]($_.label -eq '기타') } }, @{ e = { $_.first } })

# 유형별 비교
$TYPE_N = @{}; foreach ($t in $TYPES) { $TYPE_N[$t] = @($ROWS | Where-Object { (Get-Type $_) -eq $t }).Count }
function Get-Cross($q) {
  $ct = @{}; foreach ($t in $TYPES) { $ct[$t] = @{} }
  foreach ($r in $ROWS) { $t = Get-Type $r; foreach ($x in (Get-Answers $r $q)) { $ct[$t][$x] = 1 + [int]$ct[$t][$x] } }
  $ct
}
$XT = [ordered]@{
  x4 = @{ title = '유형별로 불편했던 점'; meta = '4번 응답 · 전체에서 많이 나온 불편 9가지 · 칸 = 그 유형에서 고른 비율'; ct = (Get-Cross 4); items = @($QR[4].items.label | Where-Object { $_ -ne '불편했던 점이 없었다' -and $_ -ne '기타' } | Select-Object -First 9) }
  x8 = @{ title = '유형별로 쓰고 싶은 기능'; meta = '8번 응답 · 최대 2개 고르기 · 칸 = 그 유형에서 고른 비율'; ct = (Get-Cross 8); items = @($QR[8].items.label | Where-Object { $_ -ne '쓰고 싶은 기능이 없다' -and $_ -ne '기타' }) }
  x3 = @{ title = '유형별 이동 수단'; meta = '3번 응답 · 하나 고르기'; ct = (Get-Cross 3); items = @($QR[3].items.label) }
  x9 = @{ title = '유형별 앱 사용 의향'; meta = '9번 응답 · 하나 고르기'; ct = (Get-Cross 9); items = $ORDER9 }
}

# 요약 숫자
$changed = ($QR[5].items | Where-Object { $_.label -ne '일정은 그대로였다' } | Measure-Object n -Sum).Sum
$top8 = $QR[8].items[0]
$use = ($QR[9].items | Where-Object { $_.label -eq '쓸 것 같다' }).n
$KPI = @(
  @('응답 수', "${N}명", '가상 응답 · 테스트 1개 제외', $N, $null),
  @('불편 때문에 일정 변경', "$(Get-Pct $changed $QR[5].answered)%", "불편을 겪은 $($QR[5].answered)명 중 ${changed}명", $changed, $QR[5].answered),
  @('가장 원하는 기능', "$(Get-Pct $top8.n $QR[8].answered)%", $top8.label, $top8.n, $QR[8].answered),
  @('앱 사용 의향', "$(Get-Pct $use $QR[9].answered)%", '"쓸 것 같다"', $use, $QR[9].answered)
)
$serials = @($ROWS | ForEach-Object { [double]$_[0] } | Sort-Object)
$toDate = { param($s) ([datetime]'1899-12-30').AddDays($s) }
$d1 = (& $toDate $serials[0]).ToString('yyyy.M.d'); $d2 = (& $toDate $serials[-1]).ToString('yyyy.M.d')
$period = if ($d1 -eq $d2) { $d1 } else { "$d1 ~ $d2" }

# 대표 그룹
$segOf = { param($r) for ($k = 0; $k -lt @($SEGMENTS).Count; $k++) { if (@($SEGMENTS[$k].who) -contains $r[2]) { return $k } }; -1 }
$MEMBERS = @(for ($k = 0; $k -lt 4; $k++) { , @($ROWS | Where-Object { (& $segOf $_) -eq $k }) })
function Get-TopK($rows, $q, $k) { $t = Get-Tally $rows $q; (@($t.items | Select-Object -First $k | ForEach-Object { "$($_.label) $(Get-Pct $_.n $rows.Count)%" })) -join ' · ' }
function Get-Ties($rows, $q, $ex) { $t = @((Get-Tally $rows $q $null $ex).items); $top = @($t | Where-Object { $_.n -eq $t[0].n }); (($top.label) -join ' · ') + " ($(if ($top.Count -gt 1) { '각 ' })$(Get-Pct $top[0].n $rows.Count)%)" }
$FACTS = @(foreach ($rs in $MEMBERS) {
  , @(
    @('동행', (Get-TopK $rs 2 3)), @('연령', (Get-TopK $rs 1 2)), @('이동 수단', (Get-TopK $rs 3 2)),
    @('가장 큰 불편', (Get-Ties $rs 4 @('불편했던 점이 없었다'))), @('가장 원하는 기능', (Get-Ties $rs 8 @('쓰고 싶은 기능이 없다'))),
    @('앱 사용 의향', """쓸 것 같다"" $(Get-Pct @($rs | Where-Object { $_[9] -eq '쓸 것 같다' }).Count $rs.Count)%")
  )
})
# 2번의 원래 답으로 동행 비율을 세야 하므로 동행만 다시 계산 (기타로 묶지 않음)
for ($k = 0; $k -lt 4; $k++) {
  $rs = $MEMBERS[$k]; $m = [ordered]@{}
  foreach ($r in $rs) { $m[[string]$r[2]] = 1 + [int]$m[[string]$r[2]] }
  $FACTS[$k][0][1] = (@($m.Keys | Sort-Object @{ e = { $m[$_] }; Descending = $true } | Select-Object -First 3 | ForEach-Object { "$_ $(Get-Pct $m[$_] $rs.Count)%" })) -join ' · '
}
# 확인: 한 사람씩 가장 닮은 그룹에 다시 넣어 보기
$tok = { param($r) @(@("T:$($r[3])") + @(Get-Answers $r 4 | Where-Object { $_ -ne '불편했던 점이 없었다' } | ForEach-Object { "P:$_" }) + @(Get-Answers $r 8 | ForEach-Object { "F:$_" }) | Select-Object -Unique) }
$prof = @(foreach ($rs in $MEMBERS) { $p = @{}; foreach ($r in $rs) { foreach ($t in (& $tok $r)) { $p[$t] = [double]$p[$t] + 1.0 / $rs.Count } }; , $p })
$same = 0
foreach ($r in $ROWS) { $t = & $tok $r; $sc = @(foreach ($p in $prof) { ($t | ForEach-Object { [double]$p[$_] } | Measure-Object -Sum).Sum }); if ([array]::IndexOf($sc, ($sc | Measure-Object -Maximum).Maximum) -eq (& $segOf $r)) { $same++ } }

# ---------- Word 문서 조각 ----------
function X($s) { [System.Security.SecurityElement]::Escape([string]$s) }
function Rn($t, [switch]$b, $color = '', $sz = 0) {
  $p = '<w:rPr>' + $(if ($b) { '<w:b/>' }) + $(if ($color) { "<w:color w:val=""$color""/>" }) + $(if ($sz) { "<w:sz w:val=""$sz""/><w:szCs w:val=""$sz""/>" }) + '</w:rPr>'
  "<w:r>$p<w:t xml:space=""preserve"">$(X $t)</w:t></w:r>"
}
function P($runs, $style = '', [switch]$keep) { '<w:p><w:pPr>' + $(if ($style) { "<w:pStyle w:val=""$style""/>" }) + $(if ($keep) { '<w:keepNext/>' }) + "</w:pPr>$runs</w:p>" }
function T($text, $style = '') { P (Rn $text) $style }
$W = 9638
function Tbl($head, $rows, $widths, $right = @(), $sz = 19) {
  $grid = ($widths | ForEach-Object { "<w:gridCol w:w=""$_""/>" }) -join ''
  $cell = { param($text, $k, $hdr, $keep)
    $al = if ($right -contains $k) { '<w:jc w:val="right"/>' } else { '' }
    $shd = if ($hdr) { '<w:shd w:val="clear" w:color="auto" w:fill="E3F0EF"/>' } else { '' }
    "<w:tc><w:tcPr><w:tcW w:w=""$($widths[$k])"" w:type=""dxa""/>$shd</w:tcPr><w:p><w:pPr><w:spacing w:before=""0"" w:after=""0"" w:line=""264"" w:lineRule=""auto""/>$(if ($keep) { '<w:keepNext/>' })$al</w:pPr>$(Rn $text -b:$hdr -sz $sz)</w:p></w:tc>"
  }
  $all = @(, $head) + $rows; $out = ''
  for ($ri = 0; $ri -lt $all.Count; $ri++) {
    $hdr = ($ri -eq 0); $keep = ($ri -lt $all.Count - 1)   # 표 전체를 한 페이지에 (중간에서 안 잘리게)
    $out += '<w:tr><w:trPr><w:cantSplit/>' + $(if ($hdr) { '<w:tblHeader/>' }) + '</w:trPr>'
    for ($k = 0; $k -lt $widths.Count; $k++) { $out += & $cell $all[$ri][$k] $k $hdr $keep }
    $out += '</w:tr>'
  }
  $b = '<w:top w:val="single" w:sz="4" w:color="BFBFBF"/><w:left w:val="single" w:sz="4" w:color="BFBFBF"/><w:bottom w:val="single" w:sz="4" w:color="BFBFBF"/><w:right w:val="single" w:sz="4" w:color="BFBFBF"/><w:insideH w:val="single" w:sz="4" w:color="BFBFBF"/><w:insideV w:val="single" w:sz="4" w:color="BFBFBF"/>'
  "<w:tbl><w:tblPr><w:tblW w:w=""$W"" w:type=""dxa""/><w:tblBorders>$b</w:tblBorders><w:tblLayout w:type=""fixed""/><w:tblCellMar><w:top w:w=""50"" w:type=""dxa""/><w:left w:w=""90"" w:type=""dxa""/><w:bottom w:w=""50"" w:type=""dxa""/><w:right w:w=""90"" w:type=""dxa""/></w:tblCellMar></w:tblPr><w:tblGrid>$grid</w:tblGrid>$out</w:tbl>" + (P '' 'Gap')
}
function Ana($id) { ($ANALYSIS[$id] | ForEach-Object { P ((Rn '• ' -b -color 'B45300') + (Rn $_)) 'Ana' }) -join '' }

$body = ''
$body += T '제주 여행 경험 설문 리포트' 'Title'
$body += T "구글 폼 응답 ${N}개 · 응답일 $period · 문항 10개" 'Subtitle'
$body += P ((Rn '연습용 가상 응답으로 만든 리포트예요. ' -b) + (Rn "이 응답 ${N}개는 설문 흐름을 시험하려고 만든 가상 데이터라서 실제 여행자의 의견이 아니에요. 연결 확인용 테스트 응답 1개는 집계에서 뺐어요. 그래프 대신 결과 숫자를 표로 넣었어요.")) 'Note'

$body += T '1. 요약' 'Heading1'
$body += Tbl @('항목', '값', '설명') @($KPI | ForEach-Object { , @($_[0], $_[1], $_[2]) }) @(3000, 1400, 5238) @(1)

$body += T '2. 핵심 인사이트 5가지' 'Heading1'
$k = 0
foreach ($ins in $INSIGHTS) {
  $k++
  $body += T "$k. $($ins.title)" 'Heading2'
  $body += P ((Rn '근거  ' -b -color '0E5F6E') + (Rn $ins.ev)) 'Body' -keep
  $body += P ((Rn '앱 반영  ' -b -color 'B45300') + (Rn $ins.act)) 'Body'
}

$body += T '3. 대표 그룹 4가지' 'Heading1'
$body += T "동행·이동 수단·불편·원하는 기능이 비슷한 사람끼리 묶었어요. 한 사람씩 가장 닮은 그룹에 다시 넣어 보면 ${N}명 중 ${same}명($(Get-Pct $same $N)%)이 원래 그룹에 들어가요." 'Body'
$body += Tbl @('그룹', '인원', '비율', '어떤 사람들인가요') @(for ($k = 0; $k -lt 4; $k++) { , @($SEGMENTS[$k].name, "$($MEMBERS[$k].Count)명", "$(Get-Pct $MEMBERS[$k].Count $N)%", $SEGMENTS[$k].desc) }) @(2300, 900, 900, 5538) @(1, 2)
for ($k = 0; $k -lt 4; $k++) {
  $s = $SEGMENTS[$k]
  $body += T "그룹 $($k + 1). $($s.name) ($($MEMBERS[$k].Count)명 · $(Get-Pct $MEMBERS[$k].Count $N)%)" 'Heading2'
  $body += T "$($s.desc) (2번 답: $(@($s.who) -join ', '))" 'Small'
  $body += Tbl @('항목', '내용 (그룹 안에서의 비율)') @($FACTS[$k] | ForEach-Object { , @($_[0], $_[1]) }) @(2200, 7438)
}

$body += T '4. 페르소나' 'Heading1'
$body += T '그룹의 특징을 한 사람으로 그려 본 가상 인물이에요. 실제 응답자가 아니에요.' 'Small'
for ($k = 0; $k -lt 4; $k++) {
  $p = $SEGMENTS[$k].persona
  $body += T "$($p.name) — $($SEGMENTS[$k].name)" 'Heading2'
  $body += Tbl @('항목', '내용') @(@('여행 방식', $p.travel), @('바라는 것', $p.goal), @('불편한 점', $p.pain), @('원하는 기능', $p.wish), @('한마디', ('“' + $p.quote + '”'))) @(2200, 7438)
}

$body += T '5. 문항별 결과' 'Heading1'
foreach ($q in 1..9) {
  $r = $QR[$q]
  $body += T (& $qTitle $q) 'Heading2'
  $body += T "응답 $($r.answered)명 · $($qMeta[$q])" 'Small'
  $body += Tbl @('답변', '응답 수', '비율') @($r.items | ForEach-Object { , @($_.label, "$($_.n)명", "$(Get-Pct $_.n $r.answered)%") }) @(6638, 1500, 1500) @(1, 2)
  $body += Ana "q$q"
}
$body += T (& $qTitle 10) 'Heading2'
$body += T "내용이 있는 응답 $($texts.Count)개 · 비어 있는 응답 $($N - $texts.Count)개 제외 · 비슷한 내용끼리 묶어 많은 순서로 정렬" 'Small'
$body += Tbl @('묶음', '개수', '비율', '의견') @($Q10 | ForEach-Object { , @($_.label, "$($_.n)개", "$(Get-Pct $_.n $texts.Count)%", ($_.quotes -join "  /  ")) }) @(2300, 800, 800, 5738) @(1, 2) 18
$body += Ana 'q10'

$body += T '6. 여행자 유형별 비교' 'Heading1'
$body += T '2번 "누구와 함께했나요?"의 답으로 여행자 유형을 나눴어요. 칸의 숫자는 그 유형 안에서 고른 사람 수와 비율이에요. 가족(아이 없음) 4명, 단체·회사 5명, 기타 5명은 인원이 적어서 한두 명만 달라도 비율이 크게 바뀌어요.' 'Body'
foreach ($id in $XT.Keys) {
  $x = $XT[$id]
  $body += T $x.title 'Heading2'
  $body += T $x.meta 'Small'
  $hdrRow = @('답변') + @($TYPES | ForEach-Object { "$(if ($SHORT[$_]) { $SHORT[$_] } else { $_ }) ($($TYPE_N[$_])명)" })
  $xrows = @($x.items | ForEach-Object { $it = $_; , (@($it) + @($TYPES | ForEach-Object { $cn = [int]$x.ct[$_][$it]; "$cn ($(Get-Pct $cn $TYPE_N[$_])%)" })) })
  $body += Tbl $hdrRow $xrows @(2662, 1163, 1163, 1163, 1163, 1162, 1162) @(1, 2, 3, 4, 5, 6) 17
  $body += Ana $id
}

$body += T '7. 조사 개요' 'Heading1'
foreach ($line in @("조사 방법: 구글 폼 설문 (문항 10개)", "응답 수: ${N}명 (연결 확인용 테스트 응답 1개 제외) · 응답일 $period", '집계 방법: 여러 개 고르는 문항의 비율은 응답자 수를 기준으로 계산해서, 합이 100%를 넘을 수 있어요.', '주의: 가상 응답으로 만든 결과라서 실제 응답을 받으면 숫자와 인사이트를 다시 확인해야 해요.')) {
  $body += P ((Rn '• ' -b -color '0E5F6E') + (Rn $line)) 'Ana'
}

$docXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><w:body>' + $body +
  '<w:sectPr><w:footerReference w:type="default" r:id="rId2"/><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="567" w:footer="567" w:gutter="0"/></w:sectPr></w:body></w:document>'
$font = '<w:rFonts w:ascii="Malgun Gothic" w:hAnsi="Malgun Gothic" w:eastAsia="Malgun Gothic" w:cs="Malgun Gothic"/>'
function St($id, $name, $ppr, $rpr, $type = 'paragraph') { "<w:style w:type=""$type"" w:styleId=""$id""><w:name w:val=""$name""/><w:basedOn w:val=""Normal""/><w:qFormat/><w:pPr>$ppr</w:pPr><w:rPr>$rpr</w:rPr></w:style>" }
$stylesXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">' +
  "<w:docDefaults><w:rPrDefault><w:rPr>$font<w:sz w:val=""20""/><w:szCs w:val=""20""/><w:lang w:val=""ko-KR"" w:eastAsia=""ko-KR""/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after=""100"" w:line=""288"" w:lineRule=""auto""/></w:pPr></w:pPrDefault></w:docDefaults>" +
  '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>' +
  (St 'Title' 'Title' '<w:spacing w:after="60"/>' '<w:b/><w:color w:val="0E5F6E"/><w:sz w:val="44"/><w:szCs w:val="44"/>') +
  (St 'Subtitle' 'Subtitle' '<w:spacing w:after="200"/>' '<w:color w:val="666666"/><w:sz w:val="21"/>') +
  (St 'Heading1' 'heading 1' '<w:keepNext/><w:keepLines/><w:spacing w:before="400" w:after="140"/><w:pBdr><w:bottom w:val="single" w:sz="8" w:space="4" w:color="0E5F6E"/></w:pBdr><w:outlineLvl w:val="0"/>' '<w:b/><w:color w:val="0E5F6E"/><w:sz w:val="30"/><w:szCs w:val="30"/>') +
  (St 'Heading2' 'heading 2' '<w:keepNext/><w:keepLines/><w:spacing w:before="260" w:after="80"/><w:outlineLvl w:val="1"/>' '<w:b/><w:color w:val="191919"/><w:sz w:val="23"/><w:szCs w:val="23"/>') +
  (St 'Body' 'Body Text' '<w:spacing w:after="80"/>' '') +
  (St 'Small' 'Table Caption' '<w:keepNext/><w:spacing w:after="60"/>' '<w:color w:val="666666"/><w:sz w:val="18"/><w:szCs w:val="18"/>') +
  (St 'Ana' 'Analysis' '<w:spacing w:after="40"/><w:ind w:left="200"/>' '') +
  (St 'Gap' 'Table Gap' '<w:spacing w:after="0" w:line="160" w:lineRule="exact"/>' '<w:sz w:val="8"/>') +
  (St 'Note' 'Notice' '<w:shd w:val="clear" w:color="auto" w:fill="FFF4E5"/><w:spacing w:after="200"/><w:ind w:left="120" w:right="120"/>' '<w:color w:val="8A4B00"/>') +
  '</w:styles>'
$footerXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:t xml:space="preserve">제주 여행 경험 설문 리포트 · </w:t></w:r><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:t>1</w:t></w:r><w:r><w:rPr><w:color w:val="888888"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="end"/></w:r></w:p></w:ftr>'
$now = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
$core = { param($title) "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><cp:coreProperties xmlns:cp=""http://schemas.openxmlformats.org/package/2006/metadata/core-properties"" xmlns:dc=""http://purl.org/dc/elements/1.1/"" xmlns:dcterms=""http://purl.org/dc/terms/"" xmlns:xsi=""http://www.w3.org/2001/XMLSchema-instance""><dc:title>$title</dc:title><dc:creator>제주 여행자 앱 기획</dc:creator><dcterms:created xsi:type=""dcterms:W3CDTF"">$now</dcterms:created><dcterms:modified xsi:type=""dcterms:W3CDTF"">$now</dcterms:modified></cp:coreProperties>" }
$app = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties"><Application>PowerShell</Application></Properties>'

function Save-Zip($path, $parts) {
  if (Test-Path $path) { Remove-Item $path -Force }
  $fs = [System.IO.File]::Open($path, 'Create')
  $zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
  foreach ($name in $parts.Keys) {
    $e = $zip.CreateEntry($name, [System.IO.Compression.CompressionLevel]::Optimal)
    $w = New-Object System.IO.StreamWriter($e.Open(), $utf8); $w.Write($parts[$name]); $w.Close()
  }
  $zip.Dispose(); $fs.Close()
}
$ct = 'http://schemas.openxmlformats.org/package/2006/content-types'
$rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
$pkgRels = { param($main) "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Relationships xmlns=""http://schemas.openxmlformats.org/package/2006/relationships""><Relationship Id=""rId1"" Type=""$rel/officeDocument"" Target=""$main""/><Relationship Id=""rId2"" Type=""http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties"" Target=""docProps/core.xml""/><Relationship Id=""rId3"" Type=""$rel/extended-properties"" Target=""docProps/app.xml""/></Relationships>" }

Save-Zip (Join-Path $Root 'report.docx') ([ordered]@{
  '[Content_Types].xml' = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Types xmlns=""$ct""><Default Extension=""rels"" ContentType=""application/vnd.openxmlformats-package.relationships+xml""/><Default Extension=""xml"" ContentType=""application/xml""/><Override PartName=""/word/document.xml"" ContentType=""application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml""/><Override PartName=""/word/styles.xml"" ContentType=""application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml""/><Override PartName=""/word/footer1.xml"" ContentType=""application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml""/><Override PartName=""/docProps/core.xml"" ContentType=""application/vnd.openxmlformats-package.core-properties+xml""/><Override PartName=""/docProps/app.xml"" ContentType=""application/vnd.openxmlformats-officedocument.extended-properties+xml""/></Types>"
  '_rels/.rels' = (& $pkgRels 'word/document.xml')
  'word/document.xml' = $docXml
  'word/styles.xml' = $stylesXml
  'word/footer1.xml' = $footerXml
  'word/_rels/document.xml.rels' = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Relationships xmlns=""http://schemas.openxmlformats.org/package/2006/relationships""><Relationship Id=""rId1"" Type=""$rel/styles"" Target=""styles.xml""/><Relationship Id=""rId2"" Type=""$rel/footer"" Target=""footer1.xml""/></Relationships>"
  'docProps/core.xml' = (& $core '제주 여행 경험 설문 리포트')
  'docProps/app.xml' = $app
})

# ---------- Excel ----------
# 칸 스타일: 0 기본, 1 제목줄, 2 비율(0%), 3 큰 제목, 4 줄바꿈, 5 날짜
function ColName($i) { $s = ''; $i++; while ($i -gt 0) { $m = ($i - 1) % 26; $s = [char](65 + $m) + $s; $i = [math]::Floor(($i - 1) / 26) }; $s }
function New-Sheet($widths) { [pscustomobject]@{ widths = $widths; rows = New-Object System.Collections.ArrayList; freeze = $false } }
function Add-Row($sh, $cells) { [void]$sh.rows.Add($cells) }   # 칸: 문자열 / 숫자 / @{v=..; s=..}
function Sheet-Xml($sh) {
  $sb = New-Object System.Text.StringBuilder
  [void]$sb.Append('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
  if ($sh.freeze) { [void]$sb.Append('<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>') }
  [void]$sb.Append('<cols>'); for ($c = 0; $c -lt $sh.widths.Count; $c++) { [void]$sb.Append("<col min=""$($c+1)"" max=""$($c+1)"" width=""$($sh.widths[$c])"" customWidth=""1""/>") }; [void]$sb.Append('</cols><sheetData>')
  for ($r = 0; $r -lt $sh.rows.Count; $r++) {
    [void]$sb.Append("<row r=""$($r+1)"">")
    $cells = @($sh.rows[$r])
    for ($c = 0; $c -lt $cells.Count; $c++) {
      $v = $cells[$c]; $s = 0
      if ($v -is [hashtable]) { $s = $v.s; $v = $v.v }
      if ($null -eq $v -or "$v" -eq '') { if ($s) { [void]$sb.Append("<c r=""$(ColName $c)$($r+1)"" s=""$s""/>") }; continue }
      $ref = "$(ColName $c)$($r+1)"
      if ($v -is [int] -or $v -is [double] -or $v -is [long] -or $v -is [decimal]) { [void]$sb.Append("<c r=""$ref"" s=""$s""><v>$([string]::Format([cultureinfo]::InvariantCulture, '{0}', $v))</v></c>") }
      else { [void]$sb.Append("<c r=""$ref"" s=""$s"" t=""inlineStr""><is><t xml:space=""preserve"">$(X $v)</t></is></c>") }
    }
    [void]$sb.Append('</row>')
  }
  [void]$sb.Append('</sheetData></worksheet>'); $sb.ToString()
}
$H = { param($t) @{ v = $t; s = 1 } }
$Pc = { param($n, $d) @{ v = [math]::Round($n / $d, 4); s = 2 } }
$Tt = { param($t) @{ v = $t; s = 3 } }
$Wr = { param($t) @{ v = $t; s = 4 } }

$s1 = New-Sheet @(26, 12, 46)
Add-Row $s1 @((& $Tt '제주 여행 경험 설문 결과'))
Add-Row $s1 @("구글 폼 응답 ${N}개 · 응답일 $period · 가상 응답 (테스트 1개 제외)")
Add-Row $s1 @()
Add-Row $s1 @((& $H '항목'), (& $H '값'), (& $H '설명'))
Add-Row $s1 @($KPI[0][0], $N, $KPI[0][2])
foreach ($kp in $KPI[1..3]) { Add-Row $s1 @($kp[0], (& $Pc $kp[3] $kp[4]), $kp[2]) }

$s2 = New-Sheet @(52, 10, 10)
foreach ($q in 1..9) {
  $r = $QR[$q]
  Add-Row $s2 @((& $Tt (& $qTitle $q)))
  Add-Row $s2 @("응답 $($r.answered)명 · $($qMeta[$q])")
  Add-Row $s2 @((& $H '답변'), (& $H '응답 수'), (& $H '비율'))
  foreach ($it in $r.items) { Add-Row $s2 @($it.label, [int]$it.n, (& $Pc $it.n $r.answered)) }
  Add-Row $s2 @()
}
Add-Row $s2 @((& $Tt (& $qTitle 10)))
Add-Row $s2 @("내용이 있는 응답 $($texts.Count)개 기준")
Add-Row $s2 @((& $H '묶음'), (& $H '개수'), (& $H '비율'), (& $H '의견'))
foreach ($it in $Q10) { Add-Row $s2 @($it.label, [int]$it.n, (& $Pc $it.n $texts.Count), ($it.quotes -join ' / ')) }
$s2.widths = @(52, 10, 10, 90)

$s3 = New-Sheet (@(40) + @(1..12 | ForEach-Object { 11 }))
foreach ($id in $XT.Keys) {
  $x = $XT[$id]
  Add-Row $s3 @((& $Tt $x.title))
  Add-Row $s3 @($x.meta)
  Add-Row $s3 (@((& $H '답변')) + @($TYPES | ForEach-Object { $nm = if ($SHORT[$_]) { $SHORT[$_] } else { $_ }; (& $H "$nm ($($TYPE_N[$_])명)"), (& $H '비율') }))
  foreach ($it in $x.items) { Add-Row $s3 (@($it) + @($TYPES | ForEach-Object { $cn = [int]$x.ct[$_][$it]; $cn, (& $Pc $cn $TYPE_N[$_]) })) }
  Add-Row $s3 @()
}

$s4 = New-Sheet @(26, 8, 8, 34, 22, 30, 52, 46, 16, 50)
Add-Row $s4 @((& $Tt '대표 그룹 4가지'))
Add-Row $s4 @("한 사람씩 가장 닮은 그룹에 다시 넣어 보면 ${N}명 중 ${same}명이 원래 그룹에 들어가요.")
Add-Row $s4 (@('그룹', '인원', '비율') + @($FACTS[0] | ForEach-Object { $_[0] }) + @('설명') | ForEach-Object { & $H $_ })
for ($k = 0; $k -lt 4; $k++) { Add-Row $s4 (@($SEGMENTS[$k].name, [int]$MEMBERS[$k].Count, (& $Pc $MEMBERS[$k].Count $N)) + @($FACTS[$k] | ForEach-Object { & $Wr $_[1] }) + @((& $Wr $SEGMENTS[$k].desc))) }
Add-Row $s4 @()
Add-Row $s4 @((& $Tt '페르소나 (가상 인물)'))
Add-Row $s4 (@('그룹', '이름', '', '여행 방식', '', '바라는 것', '불편한 점', '원하는 기능', '', '한마디') | ForEach-Object { & $H $_ })
for ($k = 0; $k -lt 4; $k++) { $p = $SEGMENTS[$k].persona; Add-Row $s4 @($SEGMENTS[$k].name, (& $Wr $p.name), '', (& $Wr $p.travel), '', (& $Wr $p.goal), (& $Wr $p.pain), (& $Wr $p.wish), '', (& $Wr $p.quote)) }

$s5 = New-Sheet @(5, 44, 70, 70)
Add-Row $s5 @((& $H '#'), (& $H '인사이트'), (& $H '근거'), (& $H '앱 반영'))
$k = 0; foreach ($ins in $INSIGHTS) { $k++; Add-Row $s5 @($k, (& $Wr $ins.title), (& $Wr $ins.ev), (& $Wr $ins.act)) }

$s6 = New-Sheet @(17, 10, 16, 20, 60, 22, 60, 40, 46, 24, 50, 22)
$s6.freeze = $true
Add-Row $s6 (@($HEAD | ForEach-Object { & $H $_ }) + @((& $H '대표 그룹')))
foreach ($r in $ROWS) { Add-Row $s6 (@(@{ v = [double]$r[0]; s = 5 }) + @(1..10 | ForEach-Object { [string]$r[$_] }) + @($SEGMENTS[(& $segOf $r)].name)) }

$sheets = [ordered]@{ '요약' = $s1; '문항별 결과' = $s2; '유형별 비교' = $s3; '대표 그룹·페르소나' = $s4; '핵심 인사이트' = $s5; '응답 원본' = $s6 }
$parts = [ordered]@{}
$ov = ''; $wb = ''; $wrel = ''; $i = 0
foreach ($name in $sheets.Keys) {
  $i++
  $parts["xl/worksheets/sheet$i.xml"] = Sheet-Xml $sheets[$name]
  $ov += "<Override PartName=""/xl/worksheets/sheet$i.xml"" ContentType=""application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml""/>"
  $wb += "<sheet name=""$(X $name)"" sheetId=""$i"" r:id=""rId$i""/>"
  $wrel += "<Relationship Id=""rId$i"" Type=""$rel/worksheet"" Target=""worksheets/sheet$i.xml""/>"
}
$stylesX = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">' +
  '<numFmts count="1"><numFmt numFmtId="164" formatCode="yyyy-mm-dd hh:mm"/></numFmts>' +
  '<fonts count="3"><font><sz val="10"/><name val="Malgun Gothic"/><family val="2"/></font><font><b/><sz val="10"/><name val="Malgun Gothic"/><family val="2"/></font><font><b/><sz val="12"/><color rgb="FF0E5F6E"/><name val="Malgun Gothic"/><family val="2"/></font></fonts>' +
  '<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FFE3F0EF"/><bgColor indexed="64"/></patternFill></fill></fills>' +
  '<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border><border><left/><right/><top/><bottom style="thin"><color rgb="FF9BBFBD"/></bottom><diagonal/></border></borders>' +
  '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>' +
  '<cellXfs count="6"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>' +
  '<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center" wrapText="1"/></xf>' +
  '<xf numFmtId="9" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>' +
  '<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>' +
  '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf>' +
  '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs>' +
  '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>'
$parts['[Content_Types].xml'] = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Types xmlns=""$ct""><Default Extension=""rels"" ContentType=""application/vnd.openxmlformats-package.relationships+xml""/><Default Extension=""xml"" ContentType=""application/xml""/><Override PartName=""/xl/workbook.xml"" ContentType=""application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml""/><Override PartName=""/xl/styles.xml"" ContentType=""application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml""/>$ov<Override PartName=""/docProps/core.xml"" ContentType=""application/vnd.openxmlformats-package.core-properties+xml""/><Override PartName=""/docProps/app.xml"" ContentType=""application/vnd.openxmlformats-officedocument.extended-properties+xml""/></Types>"
$parts['_rels/.rels'] = & $pkgRels 'xl/workbook.xml'
$parts['xl/workbook.xml'] = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><workbook xmlns=""http://schemas.openxmlformats.org/spreadsheetml/2006/main"" xmlns:r=""$rel""><sheets>$wb</sheets></workbook>"
$parts['xl/_rels/workbook.xml.rels'] = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Relationships xmlns=""http://schemas.openxmlformats.org/package/2006/relationships"">$wrel<Relationship Id=""rId$($i+1)"" Type=""$rel/styles"" Target=""styles.xml""/></Relationships>"
$parts['xl/styles.xml'] = $stylesX
$parts['docProps/core.xml'] = & $core '제주 여행 경험 설문 결과'
$parts['docProps/app.xml'] = $app
Save-Zip (Join-Path $Root 'report.xlsx') $parts

# ---------- 대조용 숫자 (선택) ----------
if ($Check) {
  $out = [ordered]@{
    q = [ordered]@{}; x = [ordered]@{}; q10 = @($Q10 | ForEach-Object { @($_.label, $_.n) }); kpi = @($KPI | ForEach-Object { $_[1] })
    seg = @(for ($k = 0; $k -lt 4; $k++) { , (@("$($MEMBERS[$k].Count)명 · $(Get-Pct $MEMBERS[$k].Count $N)%") + @($FACTS[$k] | ForEach-Object { $_[1] })) }); same = $same
  }
  foreach ($q in 1..9) { $out.q["q$q"] = @($QR[$q].items | ForEach-Object { , @($_.label, $_.n, (Get-Pct $_.n $QR[$q].answered)) }) }
  foreach ($id in $XT.Keys) { $out.x[$id] = @($XT[$id].items | ForEach-Object { $it = $_; , (@($it) + @($TYPES | ForEach-Object { "$([int]$XT[$id].ct[$_][$it])명 · $(Get-Pct ([int]$XT[$id].ct[$_][$it]) $TYPE_N[$_])%" })) }) }
  [System.IO.File]::WriteAllText($Check, (ConvertTo-Json $out -Depth 6 -Compress), $utf8)
}
"report.docx, report.xlsx 를 만들었어요. (응답 ${N}명, 그룹 일치 ${same}명)"
