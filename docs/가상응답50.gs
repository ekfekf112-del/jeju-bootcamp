// 제주 여행 경험 조사 설문 - 가상 응답 50개 넣기 (테스트·연습용)
// 구글 폼 편집 화면 > ⋮ > Apps Script 에 붙여 넣고 makeFakeResponses 를 실행하세요.
// 실제 응답과 구분되도록 10번 답은 모두 "[가상 응답]"으로 시작해요.
function makeFakeResponses() {
  var form = FormApp.getActiveForm();
  var Q = form.getItems().filter(function (i) {
    var t = i.getType();
    return t == FormApp.ItemType.MULTIPLE_CHOICE || t == FormApp.ItemType.CHECKBOX || t == FormApp.ItemType.PARAGRAPH_TEXT;
  });
  var PAIN = ['버스 노선을 알기 어려움', '버스 도착 시간을 알기 어려움', '주차할 곳 찾기', '갑작스러운 날씨 변화 (바람, 비, 안개)', '식당·카페 대기 시간', '식당·카페 영업시간을 알기 어려움', '관광지 혼잡도를 미리 알기 어려움', '오름·관광지가 출입 통제 중인지 알기 어려움', '오름·관광지 휴무일을 알기 어려움', '화장실 위치를 찾기 어려움', '입장료를 미리 알기 어려움', '음식값을 미리 알기 어려움', '외국어 안내 부족'];
  var INFO = ['포털 검색 (네이버, 구글 등)', '지도 앱', '인스타그램·유튜브 등 SNS', '여행 블로그·카페', '제주 공식 관광 사이트·앱', '현지 사람, 숙소 직원에게 물어봄'];
  var SAD = ['정보가 오래되어 실제와 달랐다', '여러 앱·사이트를 오가야 했다', '광고가 너무 많았다', '지금 상황을 바로 알 수 없었다 (예: 날씨, 혼잡, 출입 통제)', '아쉬운 점이 없었다'];
  var WANT = ['날씨에 맞춘 코스 추천', '관광지·오름 혼잡도 알림', '관광지·오름 출입 통제 알림', '버스 도착 시간 안내', '주차장 빈자리 정보', '근처 식당 대기 정보', '제주 이야기(전설, 역사) 안내'];
  // 여행자 유형: 인원, 나이대, 동행, 이동 수단, 자주 겪는 불편(번호), 정보 출처(번호), 원하는 기능(번호), 남길 말
  var P = [
    {n: 12, age: ['20대', '20대', '30대'], who: ['친구·연인'], tr: ['렌터카', '렌터카', '버스', '자전거·전동킥보드'], pain: [2, 4, 6, 3, 11], info: [2, 1, 3], want: [5, 1, 0], memo: ['웨이팅 맛집 대기 시간을 한눈에 보고 싶었어요.', '사진 명소 혼잡도를 미리 알고 싶었어요.', '비 오는 날 갈 실내 데이트 코스가 필요했어요.']},
    {n: 10, age: ['30대', '40대', '40대'], who: ['가족 (아이 동반)'], tr: ['렌터카'], pain: [2, 9, 3, 4, 10], info: [0, 1, 3], want: [4, 0, 5], memo: ['아이랑 갈 수 있는 화장실·수유실 위치가 궁금했어요.', '주차장 빈자리를 미리 알았으면 했어요.', '날씨가 바뀌면 아이랑 갈 대체 코스가 필요했어요.']},
    {n: 7, age: ['50대', '60대 이상', '30대'], who: ['가족 (아이 없음)', '기타:부모님 모시고'], tr: ['렌터카', '투어 버스·여행사 차량', '택시'], pain: [7, 8, 5, 3], info: [0, 5, 4], want: [2, 0, 6], memo: ['오름이 통제 중인 걸 가서야 알았어요.', '휴무일을 몰라서 헛걸음했어요.']},
    {n: 9, age: ['20대', '20대', '30대', '10대'], who: ['혼자'], tr: ['버스', '버스', '자전거·전동킥보드', '택시'], pain: [0, 1, 3, 9, 11], info: [1, 2, 4], want: [3, 0, 6], memo: ['버스가 언제 오는지 몰라 정류장에서 오래 기다렸어요.', '혼자 걷기 좋은 오름 코스 추천이 있으면 좋겠어요.', '']},
    {n: 7, age: ['20대', '30대', '40대'], who: ['혼자', '친구·연인', '기타:해외 친구들과'], tr: ['버스', '택시', '투어 버스·여행사 차량'], pain: [12, 0, 1, 10, 5], info: [1, 2, 5], want: [3, 6, 0], memo: ['영어 안내가 있는 버스 앱이 있으면 좋겠어요.', 'Menu and bus signs in English would help a lot.', '外国人向けの案内がもっと欲しいです。']},
    {n: 5, age: ['30대', '40대', '50대'], who: ['단체·회사'], tr: ['투어 버스·여행사 차량', '렌터카'], pain: [4, 6, 2, 3], info: [0, 3], want: [5, 1, 4], memo: ['단체로 갈 식당 대기 정보가 필요했어요.', '']}
  ];
  function pick(a) { return a[Math.floor(Math.random() * a.length)]; }
  function some(idx, list, max) {
    var c = idx.slice().sort(function () { return Math.random() - 0.5; });
    return c.slice(0, 1 + Math.floor(Math.random() * max)).map(function (i) { return list[i]; });
  }
  var count = 0;
  P.forEach(function (p) {
    for (var k = 0; k < p.n; k++) {
      var r = form.createResponse();
      function put(i, v) { r.withItemResponse(Q[i].getType() == FormApp.ItemType.CHECKBOX ? Q[i].asCheckboxItem().createResponse(v) : Q[i].getType() == FormApp.ItemType.MULTIPLE_CHOICE ? Q[i].asMultipleChoiceItem().createResponse(v) : Q[i].asParagraphTextItem().createResponse(v)); }
      put(0, pick(p.age));
      var who = pick(p.who);
      put(1, who.indexOf('기타:') == 0 ? who.slice(3) : who);
      put(2, pick(p.tr));
      if (Math.random() < 0.1) put(3, ['불편했던 점이 없었다']);
      else { put(3, some(p.pain, PAIN, 3)); put(4, pick(['일정은 그대로였다', '일정은 그대로였다', '일정을 일부 바꿨다', '일정을 일부 바꿨다', '계획한 곳을 아예 가지 못했다'])); }
      if (Math.random() < 0.06) { put(5, ['따로 찾아보지 않았다']); put(6, '정보를 따로 찾아보지 않았다'); }
      else { put(5, some(p.info, INFO, 3)); put(6, pick(SAD)); }
      if (Math.random() < 0.08) { put(7, ['쓰고 싶은 기능이 없다']); put(8, '8번에서 "없다"를 골랐다'); }
      else { put(7, some(p.want, WANT, 2)); put(8, pick(['쓸 것 같다', '쓸 것 같다', '쓸 것 같다', '잘 모르겠다', '쓰지 않을 것 같다'])); }
      put(9, ('[가상 응답] ' + pick(p.memo)).trim());
      r.submit();
      count++;
    }
  });
  Logger.log('가상 응답 ' + count + '개를 넣었어요.');
}
