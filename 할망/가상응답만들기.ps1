# 할망/설문지.md 의 10문항에 대한 "연습용 가상 응답" 50건을 만들어 할망/설문결과.xlsx 로 저장합니다.
# 실제 사람의 응답이 아니에요. 리포트를 미리 만들어 보려고, 그럴듯한 여행자 유형 5가지를 정해 놓고 무작위로 답을 골랐어요.
# 같은 숫자(Seed)로 실행하면 언제나 같은 응답이 나와요. (실행: powershell -File 할망\가상응답만들기.ps1)
param([int]$Seed = 20261216, [string]$Out = (Join-Path $PSScriptRoot '설문결과.xlsx'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
$rnd = New-Object System.Random($Seed)
$utf8 = New-Object System.Text.UTF8Encoding($false)

# ---------- 문항 제목 (구글 폼 내려받기와 같은 모양) ----------
$HEAD = @('타임스탬프',
  '1. 나이대를 골라 주세요.',
  '2. 이번(또는 가장 최근) 제주 여행은 누구와 함께했나요?',
  '3. 평소 달리기나 걷기 운동을 얼마나 자주 하나요?',
  '4. 여행 중 달리기나 걷기(산책·올레길·오름)를 망설이게 하는 것을 모두 골라 주세요.',
  '5. 제주 오름이나 바다에 얽힌 이야기(예: 설문대할망 신화)를 알고 있나요?',
  '6. 여행 중 들른 장소에 얽힌 이야기를 들려주는 안내가 있다면 들어 볼 생각이 있나요?',
  '7. 여행에서 돌아온 뒤, 그 여행지와 관련해 해 본 것을 모두 골라 주세요.',
  '8. 제주 달리기·걷기 앱에 다음 기능이 있다면 쓰고 싶은 것을 골라 주세요. (최대 2개)',
  '9. 다음에 제주를 여행한다면, 8번에서 고른 기능이 있는 앱을 쓸 생각이 있나요?',
  '10. 제주에서 달리거나 걸으면서 "이런 게 있었으면" 싶었던 순간이 있었다면 자유롭게 적어 주세요. (선택)')

# 보기 이름 (설문지.md 와 똑같이)
$P_NUM = '거리·속도 같은 숫자가 부담스럽다'; $P_BORE = '혼자 하면 지루하다'; $P_WHERE = '어디서 하면 좋을지 모른다'
$P_SAFE = '길이 안전한지 모른다 (차도, 어두운 길)'; $P_WEATHER = '날씨가 걱정된다 (바람, 비)'; $P_TIME = '여행 일정에 시간이 없다'
$P_FIT = '체력이 걱정된다'; $P_NONE = '망설여지는 것이 없다'
$A_SNS = '사진·영상을 SNS에 올렸다'; $A_REC = '친구에게 여행지를 추천했다'; $A_PLAN = '다시 갈 계획을 세웠다'
$A_APP = '여행지 관련 앱·커뮤니티를 계속 이용했다'; $A_GIFT = '기념품·엽서를 주변에 선물했다'; $A_NONE = '특별히 한 것이 없다'
$F_REST = '거리(km) 대신 쉬는 곳 개수로 세어 주는 안내'; $F_VOICE = '달리는 동안 화면을 끄고 목소리로만 안내'
$F_STORY = '쉬는 곳에서 그 장소의 신화·이야기 듣기'; $F_HIDDEN = '천천히 걸어야 찾을 수 있는 숨은 보상'
$F_AI = '여행 기록으로 AI가 나만의 오름과 그 이름·이야기를 만들어 주기'; $F_MAP = '다른 여행객과 함께 채워 가는 가상 제주 지도'
$F_CARD = '육지 친구에게 보내는 제주어 엽서'; $F_NONE = '쓰고 싶은 기능이 없다'

# ---------- 여행자 유형 5가지 ----------
# 하나 고르는 문항(age·with·ex·myth·story·use)의 숫자는 그 유형 안에서 그 답을 고를 사람 수예요 (합 = n).
# pain/after/feat: 보기마다 고를 확률. 응답마다 확률대로 고르고, 하나도 안 걸리면 가장 확률 높은 것을 넣어요.
$TYPES = @(
  @{ name = '달리기 초보 여행자'; n = 18
     age = @{ '20대' = 9; '30대' = 6; '10대' = 1; '40대' = 2 }
     with = @{ '혼자' = 7; '친구·연인' = 10; '기타:직장 동료와' = 1 }
     ex = @{ '거의 하지 않는다' = 6; '한 달에 몇 번' = 8; '일주일에 1~2번' = 4 }
     pain = @{ $P_NUM = .6; $P_BORE = .5; $P_WHERE = .45; $P_SAFE = .15; $P_WEATHER = .15; $P_FIT = .2 }
     myth = @{ '한두 개 들어 봤다' = 7; '들어 본 적 없다' = 10; '여러 개 알고 있다' = 1 }
     story = @{ '들어 볼 것 같다' = 10; '잘 모르겠다' = 6; '듣지 않을 것 같다' = 2 }
     after = @{ $A_SNS = .75; $A_REC = .45; $A_PLAN = .2; $A_GIFT = .15 }
     feat = @{ $F_REST = .45; $F_AI = .5; $F_HIDDEN = .35; $F_MAP = .15; $F_CARD = .1 }
     use = @{ '쓸 것 같다' = 12; '잘 모르겠다' = 4; '쓰지 않을 것 같다' = 2 }
     text = @('5km라는 말만 들어도 부담돼서 짧게 걷고 쉬는 코스가 있으면 좋겠어요.', '혼자 걸으니 금방 지루했어요. 걷는 동안 들을 이야기가 있었으면 해요.',
              '어디부터 걸어야 할지 몰라 숙소 근처만 돌았어요.', '나만의 오름이 생긴다면 친구한테 자랑하고 싶을 것 같아요.', '오름에 이름이 왜 붙었는지 궁금했어요.', '', '') }
  @{ name = '제주에 달리러 오는 러너'; n = 10
     age = @{ '20대' = 3; '30대' = 5; '40대' = 2 }
     with = @{ '혼자' = 4; '단체·러닝 모임' = 5; '친구·연인' = 1 }
     ex = @{ '일주일에 3번 이상' = 7; '일주일에 1~2번' = 3 }
     pain = @{ $P_WHERE = .6; $P_SAFE = .65; $P_WEATHER = .45; $P_TIME = .15; $P_NUM = .03 }
     myth = @{ '들어 본 적 없다' = 5; '한두 개 들어 봤다' = 4; '여러 개 알고 있다' = 1 }
     story = @{ '잘 모르겠다' = 5; '들어 볼 것 같다' = 3; '듣지 않을 것 같다' = 2 }
     after = @{ $A_SNS = .5; $A_APP = .6; $A_PLAN = .4; $A_REC = .3 }
     feat = @{ $F_VOICE = .65; $F_MAP = .5; $F_AI = .2; $F_STORY = .1 }
     use = @{ '쓸 것 같다' = 6; '잘 모르겠다' = 3; '쓰지 않을 것 같다' = 1 }
     text = @('해안도로는 차가 많아서 안전한 러닝 코스를 따로 알고 싶었어요.', '바람이 세게 부는 날 대신 달릴 곳을 추천받고 싶어요.', '달리면서 화면을 보기 어려워 목소리 안내가 필요했어요.',
              '해가 지면 길이 어두워서 달릴 수 있는 시간을 알려 주면 좋겠어요.', '', '') }
  @{ name = '아이와 함께 걷는 가족'; n = 9
     age = @{ '30대' = 4; '40대' = 5 }
     with = @{ '가족 (아이 동반)' = 9 }
     ex = @{ '거의 하지 않는다' = 3; '한 달에 몇 번' = 4; '일주일에 1~2번' = 2 }
     pain = @{ $P_FIT = .55; $P_SAFE = .5; $P_TIME = .45; $P_WEATHER = .3; $P_WHERE = .2 }
     myth = @{ '한두 개 들어 봤다' = 5; '여러 개 알고 있다' = 2; '들어 본 적 없다' = 2 }
     story = @{ '들어 볼 것 같다' = 7; '잘 모르겠다' = 2 }
     after = @{ $A_SNS = .55; $A_GIFT = .4; $A_PLAN = .3; $A_REC = .2 }
     feat = @{ $F_STORY = .55; $F_HIDDEN = .55; $F_CARD = .2; $F_REST = .2 }
     use = @{ '쓸 것 같다' = 5; '잘 모르겠다' = 3; '쓰지 않을 것 같다' = 1 }
     text = @('아이가 지루해하지 않게 걸으면서 찾는 보물 같은 게 있으면 좋겠어요.', '아이에게 설문대할망 이야기를 들려주고 싶었는데 잘 몰랐어요.', '아이 걸음으로 갈 수 있는 짧은 오름이 어디인지 알고 싶었어요.', '', '') }
  @{ name = '천천히 걷는 어른 여행자'; n = 8
     age = @{ '50대' = 4; '60대 이상' = 3; '40대' = 1 }
     with = @{ '가족 (아이 없음)' = 5; '친구·연인' = 2; '기타:부모님 모시고' = 1 }
     ex = @{ '일주일에 1~2번' = 4; '일주일에 3번 이상' = 2; '한 달에 몇 번' = 2 }
     pain = @{ $P_FIT = .6; $P_WEATHER = .5; $P_SAFE = .35; $P_WHERE = .2 }
     myth = @{ '여러 개 알고 있다' = 4; '한두 개 들어 봤다' = 4 }
     story = @{ '들어 볼 것 같다' = 7; '잘 모르겠다' = 1 }
     after = @{ $A_REC = .5; $A_NONE = .3; $A_SNS = .2; $A_GIFT = .2 }
     feat = @{ $F_STORY = .7; $F_REST = .5; $F_CARD = .15 }
     use = @{ '쓸 것 같다' = 4; '잘 모르겠다' = 3; '쓰지 않을 것 같다' = 1 }
     text = @('오름 중간에 쉬어 갈 곳이 어디쯤 있는지 미리 알고 싶어요.', '오름마다 얽힌 옛이야기를 들으며 걸으면 덜 힘들 것 같아요.', '바람이 센 날에도 걸을 수 있는 길을 알려 주세요.', '', '') }
  @{ name = '달리기·걷기에 관심이 적은 여행자'; n = 5
     age = @{ '20대' = 1; '30대' = 2; '40대' = 1; '50대' = 1 }
     with = @{ '친구·연인' = 2; '가족 (아이 없음)' = 1; '혼자' = 1; '가족 (아이 동반)' = 1 }
     ex = @{ '거의 하지 않는다' = 5 }
     pain = @{ $P_TIME = .6; $P_NONE = .4 }
     myth = @{ '들어 본 적 없다' = 3; '한두 개 들어 봤다' = 2 }
     story = @{ '듣지 않을 것 같다' = 3; '잘 모르겠다' = 2 }
     after = @{ $A_NONE = .6; $A_SNS = .4 }
     feat = @{ $F_NONE = .6; $F_CARD = .3; $F_AI = .1 }
     use = @{ '쓰지 않을 것 같다' = 3; '잘 모르겠다' = 2 }
     text = @('여행 중에는 운동보다 맛집과 카페가 더 중요해요.', '', '') }
)

function Pick-One($weights) {
  $total = ($weights.Values | Measure-Object -Sum).Sum; $r = $rnd.NextDouble() * $total
  foreach ($k in ($weights.Keys | Sort-Object)) { $r -= $weights[$k]; if ($r -le 0) { return $k } }
  return ($weights.Keys | Sort-Object)[-1]
}
function Pick-Many($probs, $max = 99, $exclusive = '') {
  $chosen = @($probs.Keys | Sort-Object | Where-Object { $rnd.NextDouble() -lt $probs[$_] })
  if ($exclusive -and ($chosen -contains $exclusive)) { return @($exclusive) }     # "없다"는 혼자만
  if (-not $chosen.Count) { $chosen = @($probs.Keys | Sort-Object { - $probs[$_] } | Select-Object -First 1) }
  $chosen = @($chosen | Sort-Object { $rnd.Next() })                             # 구글 폼처럼 순서는 섞임
  if ($chosen.Count -gt $max) { $chosen = @($chosen | Sort-Object { - $probs[$_] } | Select-Object -First $max) }
  return $chosen
}

# ---------- 응답 만들기 ----------
$rows = New-Object System.Collections.ArrayList
# 정해 둔 사람 수만큼 답을 넣은 주머니를 섞어 두고, 한 사람씩 하나씩 꺼내요 (합이 n이 아니면 확률로 골라요)
function New-Pool($weights, $n) {
  $list = @(foreach ($k in ($weights.Keys | Sort-Object)) { for ($j = 0; $j -lt $weights[$k]; $j++) { $k } })
  if ($list.Count -ne $n) { return $null }
  return @($list | Sort-Object { $rnd.Next() })
}
function Take($pool, $weights, $i) { if ($pool) { $pool[$i] } else { Pick-One $weights } }
foreach ($t in $TYPES) {
  $pools = @{}; foreach ($f in 'age', 'with', 'ex', 'myth', 'story', 'use') { $pools[$f] = New-Pool $t[$f] $t.n }
  for ($i = 0; $i -lt $t.n; $i++) {
    $with = Take $pools.with $t.with $i; if ($with -like '기타:*') { $with = $with.Substring(3) }
    $feat = @(Pick-Many $t.feat 2 $F_NONE)
    $use = if ($feat -contains $F_NONE) { '8번에서 "없다"를 골랐다' } else { Take $pools.use $t.use $i }
    $txt = $t.text[$rnd.Next($t.text.Count)]
    [void]$rows.Add(@{ order = $rnd.NextDouble(); cells = @(
      (Take $pools.age $t.age $i), $with, (Take $pools.ex $t.ex $i),
      ((Pick-Many $t.pain 99 $P_NONE) -join ', '), (Take $pools.myth $t.myth $i), (Take $pools.story $t.story $i),
      ((Pick-Many $t.after 99 $A_NONE) -join ', '), ($feat -join ', '), $use,
      $(if ($txt) { "[가상 응답] $txt" } else { '[가상 응답]' })
    ) })
  }
}
# 유형이 섞여 들어오도록 순서를 섞고, 오늘 오후에 1~3분 간격으로 들어온 것처럼 시각을 붙여요
$rows = @($rows | Sort-Object { $_.order })
$t0 = 46372 + 14 / 24.0   # 2026-12-16 14:00 (엑셀 날짜 숫자)
$acc = 0.0
$data = @(foreach ($r in $rows) { $acc += (60 + $rnd.Next(120)) / 86400.0; , (@($t0 + $acc) + $r.cells) })

# ---------- 엑셀로 저장 ----------
function X($s) { [System.Security.SecurityElement]::Escape([string]$s) }
function ColName($i) { $s = ''; $i++; while ($i -gt 0) { $m = ($i - 1) % 26; $s = [char](65 + $m) + $s; $i = [math]::Floor(($i - 1) / 26) }; $s }
$sb = New-Object System.Text.StringBuilder
[void]$sb.Append('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols><col min="1" max="1" width="18" customWidth="1"/><col min="2" max="11" width="34" customWidth="1"/></cols><sheetData>')
$all = @(, $HEAD) + $data
for ($r = 0; $r -lt $all.Count; $r++) {
  [void]$sb.Append("<row r=""$($r+1)"">")
  for ($c = 0; $c -lt $all[$r].Count; $c++) {
    $v = $all[$r][$c]; $ref = "$(ColName $c)$($r+1)"
    if ($r -eq 0) { [void]$sb.Append("<c r=""$ref"" s=""1"" t=""inlineStr""><is><t xml:space=""preserve"">$(X $v)</t></is></c>") }
    elseif ($c -eq 0) { [void]$sb.Append("<c r=""$ref"" s=""2""><v>$([string]::Format([cultureinfo]::InvariantCulture, '{0:R}', [double]$v))</v></c>") }
    elseif ("$v" -ne '') { [void]$sb.Append("<c r=""$ref"" t=""inlineStr""><is><t xml:space=""preserve"">$(X $v)</t></is></c>") }
  }
  [void]$sb.Append('</row>')
}
[void]$sb.Append('</sheetData></worksheet>')
$rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
$parts = [ordered]@{
  '[Content_Types].xml' = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>'
  '_rels/.rels' = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Relationships xmlns=""http://schemas.openxmlformats.org/package/2006/relationships""><Relationship Id=""rId1"" Type=""$rel/officeDocument"" Target=""xl/workbook.xml""/></Relationships>"
  'xl/workbook.xml' = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><workbook xmlns=""http://schemas.openxmlformats.org/spreadsheetml/2006/main"" xmlns:r=""$rel""><sheets><sheet name=""설문지 응답 시트1"" sheetId=""1"" r:id=""rId1""/></sheets></workbook>"
  'xl/_rels/workbook.xml.rels' = "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?><Relationships xmlns=""http://schemas.openxmlformats.org/package/2006/relationships""><Relationship Id=""rId1"" Type=""$rel/worksheet"" Target=""worksheets/sheet1.xml""/><Relationship Id=""rId2"" Type=""$rel/styles"" Target=""styles.xml""/></Relationships>"
  'xl/styles.xml' = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="1"><numFmt numFmtId="164" formatCode="yyyy-mm-dd hh:mm:ss"/></numFmts><fonts count="2"><font><sz val="10"/><name val="Malgun Gothic"/></font><font><b/><sz val="10"/><name val="Malgun Gothic"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="3"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>'
  'xl/worksheets/sheet1.xml' = $sb.ToString()
}
if (Test-Path $Out) { Remove-Item $Out -Force }
$fs = [System.IO.File]::Open($Out, 'Create'); $zip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
foreach ($name in $parts.Keys) { $e = $zip.CreateEntry($name); $w = New-Object System.IO.StreamWriter($e.Open(), $utf8); $w.Write($parts[$name]); $w.Close() }
$zip.Dispose(); $fs.Close()
"가상 응답 $($data.Count)건을 $Out 에 저장했어요."
