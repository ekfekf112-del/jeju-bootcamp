// 자동 입력 예약을 확인하는 스크립트입니다. 구글 폼 페이지가 열릴 때마다 실행됩니다.
//
// 팝업에서 "새 구글 폼 만들고 바로 입력"을 누르면 입력할 설문을 '예약'으로 저장하고 새 폼을 엽니다.
// 이 스크립트는 예약이 있을 때만, 그리고 새로 열린 빈 폼일 때만 입력을 시작합니다.
// 예약은 한 번 쓰면 지워지고, 3분이 지나도 지워집니다. 그래서 평소에 여는 다른 폼은 건드리지 않습니다.

(async () => {
  const MAX_AGE = 3 * 60 * 1000;
  const sleep = ms => new Promise(r => setTimeout(r, ms));

  const { pendingFill } = await chrome.storage.local.get('pendingFill');
  if (!pendingFill) return;
  if (Date.now() - pendingFill.at > MAX_AGE) { await chrome.storage.local.remove('pendingFill'); return; }

  // /forms/create 는 잠시 뒤 /forms/d/…/edit 로 바뀌므로 편집 화면이 될 때까지 기다립니다.
  for (let i = 0; i < 60 && !/\/forms\/d\/.+\/edit/.test(location.pathname); i++) await sleep(500);
  if (!/\/forms\/d\/.+\/edit/.test(location.pathname)) return;

  // 편집 화면이 다 그려질 때까지 기다립니다 (질문 추가 버튼이 보이면 준비 완료).
  const ready = () => [...document.querySelectorAll('[aria-label]')]
    .some(e => ['질문 추가', 'Add question'].includes(e.getAttribute('aria-label')) && e.getClientRects().length);
  for (let i = 0; i < 40 && !ready(); i++) await sleep(500);
  if (!ready()) return;

  // 빈 폼인지 확인: 질문 카드가 1개 이하일 때만 시작합니다.
  const questionCards = [...document.querySelectorAll('[role="listitem"]')].filter(c => c.querySelector('[role="listbox"]'));
  if (questionCards.length > 1) return;

  // 다른 탭에서 두 번 시작하지 않도록 먼저 예약을 지웁니다.
  await chrome.storage.local.remove('pendingFill');
  await sleep(800);
  await fillGoogleForm(pendingFill.survey, pendingFill.opts);
})();
