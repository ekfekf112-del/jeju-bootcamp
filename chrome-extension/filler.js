// 구글 폼 "편집" 화면에 들어가서 사람이 하듯 버튼을 누르고 글자를 넣는 함수입니다.
// popup.js 가 chrome.scripting.executeScript 로 이 함수를 폼 페이지 안에 넣어 실행합니다.
// 그래서 이 함수는 바깥의 변수나 함수를 쓰지 않고 혼자서 돌아가야 합니다.
//
// 구글 폼 화면 구조가 바뀌면 버튼을 못 찾을 수 있습니다. 그때는 아래 L(이름표 목록)을 고치면 됩니다.

async function fillGoogleForm(data, opts) {
  const L = {
    formTitle: ['설문지 제목', 'Form title'],
    formDesc: ['설문지 설명', 'Form description'],
    addQuestion: ['질문 추가', 'Add question'],
    addSection: ['섹션 추가', 'Add section'],
    question: ['질문', 'Question'],
    optionValue: ['옵션 값', 'option value', 'Option value'],
    addOption: ['옵션 추가', 'Add option'],
    required: ['필수', 'Required'],
    more: ['더보기', 'More options', '기타 옵션'],
    descMenu: ['설명', 'Description'],
    description: ['설명', 'Description'],
    kinds: {
      radio: ['객관식 질문', 'Multiple choice'],
      checkbox: ['체크박스', 'Checkboxes'],
      paragraph: ['장문형', 'Paragraph'],
      short: ['단답형', 'Short answer']
    }
  };
  const D = Math.max(150, Number(opts && opts.delay) || 450);
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const vis = el => !!el && el.getClientRects().length > 0;
  const all = (sel, root = document) => [...root.querySelectorAll(sel)].filter(vis);
  const byLabel = (labels, root = document) =>
    all('[aria-label]', root).find(e => labels.includes(e.getAttribute('aria-label')));
  const editable = el => !!el && (el.isContentEditable || el.tagName === 'INPUT' || el.tagName === 'TEXTAREA');

  // ---- 진행 상황 창 ----
  document.getElementById('__mdform_box')?.remove();
  const box = document.createElement('div');
  box.id = '__mdform_box';
  box.style.cssText = 'position:fixed;right:16px;bottom:16px;z-index:2147483647;width:320px;max-height:45vh;overflow:auto;' +
    'background:#0b5d6b;color:#fff;font:13px/1.5 sans-serif;border-radius:14px;padding:12px 14px;box-shadow:0 8px 24px rgba(0,0,0,.3)';
  box.innerHTML = '<b>🍊 설문지.md 자동 입력 중…</b><div style="opacity:.8;font-size:12px">끝날 때까지 이 탭에서 클릭하거나 입력하지 마세요.</div><ol id="__mdform_log" style="margin:8px 0 0;padding-left:18px"></ol>';
  document.body.appendChild(box);
  const logEl = box.querySelector('#__mdform_log');
  const problems = [];
  function log(msg, bad) {
    const li = document.createElement('li');
    li.textContent = msg;
    if (bad) { li.style.color = '#ffd27a'; problems.push(msg); }
    logEl.appendChild(li);
    box.scrollTop = box.scrollHeight;
  }

  async function waitFor(fn, ms = 6000) {
    const start = Date.now();
    while (Date.now() - start < ms) {
      const v = fn();
      if (v) return v;
      await sleep(120);
    }
    return null;
  }
  function press(el) {
    el.scrollIntoView({ block: 'center' });
    const o = { bubbles: true, cancelable: true, view: window };
    el.dispatchEvent(new PointerEvent('pointerdown', o));
    el.dispatchEvent(new MouseEvent('mousedown', o));
    el.dispatchEvent(new PointerEvent('pointerup', o));
    el.dispatchEvent(new MouseEvent('mouseup', o));
    el.dispatchEvent(new MouseEvent('click', o));
  }
  async function setText(el, text) {
    el.scrollIntoView({ block: 'center' });
    el.focus();
    if (typeof el.select === 'function') el.select();
    else {
      const r = document.createRange();
      r.selectNodeContents(el);
      const s = getSelection();
      s.removeAllRanges();
      s.addRange(r);
    }
    document.execCommand('insertText', false, text);
    if (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA') el.dispatchEvent(new Event('input', { bubbles: true }));
    await sleep(D / 2);
  }
  const cards = () => all('[role="listitem"]').filter(c => !box.contains(c));
  const titleField = card =>
    byLabel(L.question, card) || all('[contenteditable="true"]', card)[0] || all('textarea, input[type="text"]', card)[0];
  const optionInputs = card =>
    all('input[type="text"], input:not([type])', card).filter(i => L.optionValue.includes(i.getAttribute('aria-label')));

  async function newCardAfter(button) {
    const before = new Set(cards());
    press(button);
    return waitFor(() => cards().find(c => !before.has(c)));
  }

  async function setKind(card, kind) {
    const names = L.kinds[kind];
    const lb = card.querySelector('[role="listbox"]');
    if (!lb) throw new Error('질문 종류 칸을 못 찾음');
    if (names.some(n => (lb.textContent || '').includes(n))) return;
    press(lb);
    const opt = await waitFor(() => all('[role="option"]').find(o => names.some(n => (o.textContent || '').trim().includes(n)) && !o.closest('[aria-hidden="true"]')));
    if (!opt) throw new Error('질문 종류 "' + names[0] + '"를 못 찾음');
    press(opt);
    await sleep(D);
  }

  async function setOptions(card, q) {
    const first = await waitFor(() => optionInputs(card)[0]);
    if (!first) throw new Error('보기 입력칸을 못 찾음');
    await setText(first, q.options[0]);
    for (let k = 1; k < q.options.length; k++) {
      const count = optionInputs(card).length;
      const add = all('input, [role="button"]', card).find(e =>
        L.addOption.includes(e.getAttribute('aria-label')) || L.addOption.includes(e.getAttribute('placeholder')));
      if (add) { press(add); add.focus(); }
      else { // 마지막 보기에서 Enter 누르기 (예비 방법)
        const last = optionInputs(card).pop();
        last.focus();
        last.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, bubbles: true }));
      }
      const ok = await waitFor(() => optionInputs(card).length > count);
      if (!ok) throw new Error(`${k + 1}번째 보기 칸이 생기지 않음`);
      await setText(optionInputs(card)[k], q.options[k]);
    }
    if (q.other) {
      const otherBtn = all('[role="button"], span, div', card).find(e =>
        e.children.length === 0 && /(['"‘“]?기타['"’”]?\s*추가|add\s*["“]?other["”]?)/i.test((e.textContent || '').trim()));
      if (otherBtn) { press(otherBtn.closest('[role="button"]') || otherBtn); await sleep(D); }
      else log(`  · '기타' 보기를 직접 추가해 주세요`, true);
    }
  }

  async function setRequired(card, want) {
    const sw = all('[role="switch"], [role="checkbox"]', card).find(s =>
      L.required.some(r => (s.getAttribute('aria-label') || '').includes(r)) ||
      L.required.some(r => (s.parentElement && s.parentElement.textContent || '').trim().startsWith(r)));
    if (!sw) { log('  · 필수 버튼을 못 찾음', true); return; }
    const on = sw.getAttribute('aria-checked') === 'true';
    if (on !== want) { press(sw); await sleep(D / 2); }
  }

  async function setHelp(card, text) {
    let field = byLabel(L.description, card);
    if (!field) {
      const more = all('[aria-label]', card).find(e => L.more.includes(e.getAttribute('aria-label')));
      if (!more) throw new Error('더보기(⋮) 버튼을 못 찾음');
      press(more);
      const item = await waitFor(() => all('[role="menuitem"], [role="menuitemcheckbox"]').find(m =>
        L.descMenu.some(t => (m.textContent || '').trim().startsWith(t))));
      if (!item) throw new Error('"설명" 메뉴를 못 찾음');
      press(item);
      field = await waitFor(() => byLabel(L.description, card));
      if (!field) throw new Error('설명 칸을 못 찾음');
    }
    await setText(field, text);
  }

  // ================= 시작 =================
  if (!/\/forms\/.+\/edit/.test(location.pathname)) {
    log('구글 폼 "편집" 화면이 아니에요. 폼 편집 주소(…/edit)에서 다시 실행해 주세요.', true);
    return { ok: false, problems };
  }

  try {
    const t = byLabel(L.formTitle) || all('[contenteditable="true"]')[0];
    if (data.title && t) { await setText(t, data.title); log('설문 제목 입력'); }
    const d = byLabel(L.formDesc);
    if (data.description && d) { await setText(d, data.description); log('설문 설명 입력'); }
    else if (data.description) log('설문 설명 칸을 못 찾음', true);
  } catch (e) { log('제목/설명: ' + e.message, true); }

  // 빈 폼에 처음부터 있는 "제목 없는 질문" 한 개는 첫 질문으로 다시 씁니다.
  let reuse = cards().find(c => c.querySelector('[role="listbox"]') && !(titleField(c)?.textContent || titleField(c)?.value || '').trim());
  let seenQuestion = false;
  let done = 0;

  for (const item of data.items) {
    if (item.type === 'section') {
      if (!seenQuestion || !opts.sections) { log(`묶음 "${item.title}" (섹션 없이 이어서 입력)`); continue; }
      try {
        const btn = byLabel(L.addSection);
        if (!btn) throw new Error('섹션 추가 버튼을 못 찾음');
        const card = await newCardAfter(btn);
        if (!card) throw new Error('새 섹션이 생기지 않음');
        await sleep(D);
        const tf = all('[contenteditable="true"], textarea, input[type="text"]', card)[0];
        if (tf) await setText(tf, item.title);
        log(`섹션 "${item.title}" 추가`);
      } catch (e) { log(`섹션 "${item.title}": ${e.message}`, true); }
      continue;
    }

    seenQuestion = true;
    const name = item.title.length > 22 ? item.title.slice(0, 22) + '…' : item.title;
    try {
      let card = reuse;
      reuse = null;
      if (!card) {
        const btn = byLabel(L.addQuestion);
        if (!btn) throw new Error('질문 추가 버튼(+)을 못 찾음');
        card = await newCardAfter(btn);
        if (!card) throw new Error('새 질문이 생기지 않음');
      } else {
        press(titleField(card) || card);
      }
      await sleep(D);
      await setText(titleField(card), item.title);
      await setKind(card, item.kind);
      if ((item.kind === 'radio' || item.kind === 'checkbox') && item.options.length) await setOptions(card, item);
      await setRequired(card, item.required);
      if (opts.help && item.help) {
        try { await setHelp(card, item.help); }
        catch (e) { log(`  · 도움말을 못 넣음 (${e.message})`, true); }
      }
      if (item.maxSelect) log(`  · "최대 ${item.maxSelect}개" 제한은 직접 설정해 주세요 (⋮ → 응답 확인)`, true);
      done++;
      log(`${name} ✓`);
    } catch (e) {
      log(`${name}: ${e.message}`, true);
    }
  }

  box.querySelector('b').textContent = problems.length
    ? `🍊 끝! 질문 ${done}개 입력, 확인할 것 ${problems.length}개 (노란 줄)`
    : `🍊 끝! 질문 ${done}개를 모두 입력했어요`;
  box.querySelector('div').textContent = '오른쪽 위 ✕로 이 창을 닫을 수 있어요.';
  const x = document.createElement('button');
  x.textContent = '✕';
  x.style.cssText = 'position:absolute;top:8px;right:10px;background:none;border:0;color:#fff;font-size:16px;cursor:pointer';
  x.onclick = () => box.remove();
  box.appendChild(x);
  return { ok: problems.length === 0, done, problems };
}
