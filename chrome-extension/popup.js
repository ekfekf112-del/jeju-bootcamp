const $ = id => document.getElementById(id);
let survey = null;

function showMsg(text, kind) {
  const m = $('msg');
  m.textContent = text;
  m.className = 'msg show ' + kind;
}

function esc(s) {
  return String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
}

function render(data) {
  const qs = data.items.filter(i => i.type === 'question');
  const secs = data.items.filter(i => i.type === 'section');
  $('summary').innerHTML = `${esc(data.title || '(제목 없음)')}<br><small>질문 ${qs.length}개 · 묶음 ${secs.length}개</small>`;
  const KIND = { radio: '객관식', checkbox: '체크박스', paragraph: '장문형', short: '단답형' };
  $('list').innerHTML = data.items.map(i => {
    if (i.type === 'section') return `<li class="sec">📁 ${esc(i.title)}</li>`;
    const extra = [
      i.required ? '' : '<span class="tag">선택</span>',
      i.maxSelect ? `<span class="tag">최대 ${i.maxSelect}개</span>` : ''
    ].join('');
    const opts = i.options.length ? `<div class="opts">${i.options.map(esc).join(' / ')}${i.other ? ' / 기타' : ''}</div>` : '';
    return `<li><span class="tag ${i.kind}">${KIND[i.kind]}</span>${extra}${esc(i.title)}${opts}</li>`;
  }).join('');
  $('preview').hidden = false;
  $('run').disabled = qs.length === 0;
  $('auto').disabled = qs.length === 0;
  if (!qs.length) showMsg('질문을 찾지 못했어요. 엑셀 양식의 \'질문\' 시트에 질문을 적었는지 확인해 주세요.', 'err');
  else if (data.closing) showMsg(`마무리 인사("${data.closing.slice(0, 30)}")는 폼 설정 → 프레젠테이션 → 확인 메시지에 직접 넣어 주세요.`, 'info');
}

$('file').addEventListener('change', async e => {
  const f = e.target.files[0];
  if (!f) return;
  $('fileName').textContent = f.name;
  try {
    survey = /\.xlsx$/i.test(f.name)
      ? await parseSurveyXlsx(await f.arrayBuffer())
      : parseSurveyMd(await f.text());
    render(survey);
  } catch (err) {
    showMsg('파일을 읽지 못했어요: ' + err.message, 'err');
  }
});

function currentOpts() {
  return {
    sections: $('optSections').checked,
    help: $('optHelp').checked,
    delay: Number($('optDelay').value)
  };
}

// 확장 프로그램에 함께 들어 있는 설문지.md 를 열자마자 불러옵니다.
(async () => {
  try {
    const res = await fetch('survey.md');
    if (!res.ok) throw new Error(res.status);
    survey = parseSurveyMd(await res.text());
    $('fileName').textContent = '기본 설문지.md를 불러왔어요';
    render(survey);
  } catch {
    $('fileName').textContent = '설문지.md 파일을 골라 주세요';
  }
})();

// 새 폼을 열고, 그 폼이 준비되면 auto.js 가 예약된 설문을 입력합니다.
$('auto').addEventListener('click', async () => {
  if (!survey) return;
  if (typeof chrome === 'undefined' || !chrome.storage) {
    showMsg('크롬 확장 프로그램으로 설치해서 열어야 쓸 수 있어요.', 'err');
    return;
  }
  await chrome.storage.local.set({ pendingFill: { survey, opts: currentOpts(), at: Date.now() } });
  await chrome.tabs.create({ url: 'https://docs.google.com/forms/create', active: true });
  // 새 탭이 열리면 이 창은 닫히고, 입력은 새 폼 화면에서 저절로 시작돼요.
});

$('run').addEventListener('click', async () => {
  if (!survey) return;
  if (typeof chrome === 'undefined' || !chrome.tabs) {
    showMsg('크롬 확장 프로그램으로 설치해서 열어야 입력할 수 있어요.', 'err');
    return;
  }
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (!tab || !/^https:\/\/docs\.google\.com\/forms\/.+\/edit/.test(tab.url || '')) {
    showMsg('지금 탭이 구글 폼 "편집" 화면이 아니에요. 폼을 열고(주소 끝이 /edit) 다시 눌러 주세요.', 'err');
    return;
  }
  $('run').disabled = true;
  showMsg('입력을 시작했어요. 폼 화면 오른쪽 아래 진행 창을 봐 주세요. 이 창은 닫혀도 계속 진행돼요.', 'info');
  try {
    const [res] = await chrome.scripting.executeScript({
      target: { tabId: tab.id },
      func: fillGoogleForm,
      args: [survey, currentOpts()]
    });
    const r = res && res.result;
    if (r && r.ok) showMsg(`끝났어요! 질문 ${r.done}개를 입력했어요. 폼에서 한 번 훑어봐 주세요.`, 'ok');
    else if (r) showMsg(`질문 ${r.done || 0}개를 입력했고, 직접 확인할 것이 ${r.problems.length}개 있어요. 폼 화면의 노란 줄을 봐 주세요.`, 'err');
  } catch (err) {
    showMsg('실행하지 못했어요: ' + err.message, 'err');
  } finally {
    $('run').disabled = false;
  }
});
