/**
 * docs/설문지.md 의 10문항으로 구글 폼을 한 번에 만드는 스크립트
 *
 * 사용법
 * 1. https://script.google.com 에서 "새 프로젝트"를 만듭니다.
 * 2. 기본 코드를 지우고 이 파일 내용을 모두 붙여 넣습니다.
 * 3. 위쪽 함수 선택 칸이 createJejuSurvey 인지 확인하고 "실행"을 누릅니다.
 * 4. 처음 한 번은 권한 허용 창이 뜹니다. 내 구글 계정으로 허용해 주세요.
 * 5. 아래 "실행 로그"에 응답용 링크와 편집용 링크가 나옵니다.
 *
 * ※ 구글 드라이브 저장 공간이 가득 차 있으면 폼이 만들어지지 않습니다.
 */
function createJejuSurvey() {
  const form = FormApp.create('제주 여행 경험 조사 설문');
  form
    .setDescription(
      '안녕하세요! 제주 여행자를 위한 앱을 기획하면서 여행 경험을 듣고 있습니다.\n' +
      '좋았던 점이든 불편했던 점이든 있는 그대로 답해 주세요. 정답은 없습니다.\n\n' +
      '· 10문항 (약 3분)\n· 응답은 익명으로 모이며, 앱 기획에만 쓰입니다.'
    )
    .setCollectEmail(false)
    .setProgressBar(true)
    .setShowLinkToRespondAgain(false)
    .setConfirmationMessage('고맙수다! 🍊 소중한 응답이 잘 저장되었어요. 여러분의 이야기로 더 편한 제주 여행 앱을 만들게요.');

  // ---------- 기본 정보 ----------
  form.addSectionHeaderItem().setTitle('기본 정보');

  form.addMultipleChoiceItem()
    .setTitle('1. 나이대를 골라 주세요.')
    .setChoiceValues(['10대', '20대', '30대', '40대', '50대', '60대 이상'])
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('2. 이번(또는 가장 최근) 제주 여행은 누구와 함께했나요?')
    .setChoiceValues(['혼자', '친구·연인', '가족 (아이 동반)', '가족 (아이 없음)', '단체·회사'])
    .showOtherOption(true)
    .setRequired(true);

  // ---------- 여행 경험 ----------
  form.addPageBreakItem().setTitle('여행 경험');

  form.addMultipleChoiceItem()
    .setTitle('3. 제주에서 가장 많이 쓴 이동 수단은 무엇인가요?')
    .setHelpText('하나만 골라 주세요.')
    .setChoiceValues(['렌터카', '버스', '택시', '자전거·전동킥보드', '투어 버스·여행사 차량'])
    .showOtherOption(true)
    .setRequired(true);

  form.addCheckboxItem()
    .setTitle('4. 여행 중 불편했던 점이 있었다면 모두 골라 주세요.')
    .setHelpText('여러 개 고를 수 있어요. 불편했던 점이 없었다면 마지막 보기를 골라 주세요.')
    .setChoiceValues([
      '버스 노선을 알기 어려움',
      '버스 도착 시간을 알기 어려움',
      '주차할 곳 찾기',
      '갑작스러운 날씨 변화 (바람, 비, 안개)',
      '식당·카페 대기 시간',
      '식당·카페 영업시간을 알기 어려움',
      '관광지 혼잡도를 미리 알기 어려움',
      '오름·관광지가 출입 통제 중인지 알기 어려움',
      '오름·관광지 휴무일을 알기 어려움',
      '화장실 위치를 찾기 어려움',
      '입장료를 미리 알기 어려움',
      '음식값을 미리 알기 어려움',
      '외국어 안내 부족',
      '불편했던 점이 없었다'
    ])
    .showOtherOption(true)
    .setRequired(true);

  // 구글 폼은 체크박스 문항으로 건너뛰기를 할 수 없어서, 5번을 선택 문항으로 둡니다.
  form.addMultipleChoiceItem()
    .setTitle('5. 4번에서 고른 불편 때문에 여행 일정이 바뀐 적이 있나요?')
    .setHelpText('4번에서 "불편했던 점이 없었다"를 고른 분은 건너뛰어 주세요.')
    .setChoiceValues(['일정은 그대로였다', '일정을 일부 바꿨다', '계획한 곳을 아예 가지 못했다'])
    .setRequired(false);

  form.addCheckboxItem()
    .setTitle('6. 여행 정보는 주로 어디서 찾았나요?')
    .setHelpText('모두 골라 주세요.')
    .setChoiceValues([
      '포털 검색 (네이버, 구글 등)',
      '지도 앱',
      '인스타그램·유튜브 등 SNS',
      '여행 블로그·카페',
      '제주 공식 관광 사이트·앱',
      '현지 사람, 숙소 직원에게 물어봄',
      '따로 찾아보지 않았다'
    ])
    .showOtherOption(true)
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('7. 정보를 찾을 때 아쉬웠던 점에 가장 가까운 것을 골라 주세요.')
    .setHelpText('하나만 골라 주세요.')
    .setChoiceValues([
      '정보가 오래되어 실제와 달랐다',
      '여러 앱·사이트를 오가야 했다',
      '광고가 너무 많았다',
      '지금 상황을 바로 알 수 없었다 (예: 날씨, 혼잡, 출입 통제)',
      '아쉬운 점이 없었다',
      '정보를 따로 찾아보지 않았다'
    ])
    .showOtherOption(true)
    .setRequired(true);

  form.addCheckboxItem()
    .setTitle('8. 제주 여행 앱에 다음 기능이 있다면 쓰고 싶은 것을 골라 주세요.')
    .setHelpText('최대 2개까지 고를 수 있어요.')
    .setChoiceValues([
      '날씨에 맞춘 코스 추천',
      '관광지·오름 혼잡도 알림',
      '관광지·오름 출입 통제 알림',
      '버스 도착 시간 안내',
      '주차장 빈자리 정보',
      '근처 식당 대기 정보',
      '제주 이야기(전설, 역사) 안내',
      '쓰고 싶은 기능이 없다'
    ])
    .showOtherOption(true)
    .setValidation(
      FormApp.createCheckboxValidation()
        .requireSelectAtMost(2)
        .setHelpText('최대 2개까지만 골라 주세요.')
        .build()
    )
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('9. 다시 제주를 여행한다면, 8번에서 고른 기능이 있는 앱을 쓸 생각이 있나요?')
    .setChoiceValues(['쓸 것 같다', '잘 모르겠다', '쓰지 않을 것 같다', '8번에서 "없다"를 골랐다'])
    .setRequired(true);

  // ---------- 자유 의견 ----------
  form.addPageBreakItem().setTitle('자유 의견');

  form.addParagraphTextItem()
    .setTitle('10. 제주 여행 중 "이런 게 있었으면" 싶었던 순간이 있었다면 자유롭게 적어 주세요.')
    .setHelpText('선택 문항이에요. 비워 두고 제출해도 괜찮아요.')
    .setRequired(false);

  // 응답 받기 켜기 (일부 계정은 새 폼이 '게시 안 됨' 상태로 만들어져서 게시도 함께 시도)
  form.setAcceptingResponses(true);
  try { form.setPublished(true); } catch (e) { /* 이 기능이 없는 계정이면 무시 */ }

  Logger.log('✅ 폼을 만들었어요!');
  Logger.log('응답용 링크 (사람들에게 보내기): ' + form.getPublishedUrl());
  Logger.log('짧은 링크: ' + form.shortenFormUrl(form.getPublishedUrl()));
  Logger.log('편집용 링크 (나만 보기): ' + form.getEditUrl());
}
