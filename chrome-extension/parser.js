// 설문지 마크다운(.md)을 구글 폼에 넣을 데이터로 바꿉니다.
//
// 알아듣는 형식 (docs/설문지.md 와 같은 모양)
//   # 설문 제목
//   제목 아래 글            → 설문 설명 ("- " 글머리는 "· "로 바뀜)
//   ## 묶음 이름            → 섹션(페이지 나누기)
//   ### 1. 질문 (하나만)     → 질문. 끝의 괄호는 도움말이 됨
//   - [ ] 보기              → 보기
//   - [ ] 기타: ____        → '기타' 보기 켜기
//   > ______                → 보기 없이 이 줄이 있으면 장문형(글 쓰는) 질문
//   마지막 --- 아래 글       → 마무리 인사 (미리보기에만 표시)
//
// 질문 종류 정하기
//   보기가 없으면 장문형, 질문이나 괄호에 "모두 / 여러 / 최대 N개"가 있으면 체크박스, 그 밖에는 객관식.
//   괄호가 "(선택)"이면 필수가 아님. 나머지 질문은 모두 필수.

function parseSurveyMd(md) {
  const lines = md.replace(/\r/g, '').split('\n');
  const out = { title: '', description: '', items: [], closing: '' };
  const desc = [];
  let inHead = true;
  let cur = null;
  let trailing = [];

  const HINT_HELP = {
    '하나만': '하나만 골라 주세요.',
    '모두 고르기': '모두 골라 주세요.',
    '선택': '선택 문항이에요. 비워 두어도 괜찮아요.'
  };

  function newQuestion(text) {
    const q = { type: 'question', title: text, help: '', required: true, options: [], other: false, hasBlank: false, maxSelect: 0, notes: [] };
    const m = text.match(/\s*\(([^()]*)\)\s*$/);
    let hint = '';
    if (m) {
      hint = m[1].trim();
      q.title = text.slice(0, m.index).trim();
    }
    if (hint === '선택' || /^선택\b/.test(hint)) q.required = false;
    const max = (hint + ' ' + q.title).match(/최대\s*(\d+)\s*개/);
    if (max) q.maxSelect = Number(max[1]);
    q.multi = /모두|여러|최대\s*\d+\s*개/.test(hint + ' ' + q.title);
    if (hint) q.help = HINT_HELP[hint] || (max ? `최대 ${max[1]}개까지 고를 수 있어요.` : hint);
    return q;
  }

  function addOption(q, label) {
    let text = label.trim();
    if (/^기타\s*[:：]?\s*_*\s*$/.test(text)) { q.other = true; return; }
    const arrow = text.split(/\s*(?:→|->)\s*/);
    if (arrow.length > 1) { q.notes.push(`"${arrow[0]}" → ${arrow.slice(1).join(' ')}`); text = arrow[0]; }
    text = text.replace(/_{2,}\s*$/, '').trim();
    if (text) q.options.push(text);
  }

  function flush() {
    if (!cur) return;
    cur.kind = cur.options.length === 0 ? 'paragraph' : (cur.multi ? 'checkbox' : 'radio');
    out.items.push(cur);
    cur = null;
  }

  for (const raw of lines) {
    const line = raw.trim();

    if (inHead) {
      if (/^#\s+/.test(line)) { out.title = line.replace(/^#\s+/, ''); continue; }
      if (line === '---' || /^#{2,3}\s+/.test(line)) {
        inHead = false;
        if (line === '---') continue;
      } else {
        desc.push(line.replace(/^[-*]\s+/, '· '));
        continue;
      }
    }

    if (/^##\s+/.test(line)) { flush(); trailing = []; out.items.push({ type: 'section', title: line.replace(/^##\s+/, '') }); continue; }
    if (/^###\s+/.test(line)) { flush(); trailing = []; cur = newQuestion(line.replace(/^###\s+/, '')); continue; }
    if (line === '---') { flush(); trailing = []; continue; }

    const opt = line.match(/^[-*]\s*\[[ xX]?\]\s*(.+)$/);
    if (opt && cur) { addOption(cur, opt[1]); continue; }
    if (line.startsWith('>') && cur) { cur.hasBlank = true; continue; }
    if (!line) continue;
    if (cur) { cur.help = cur.help ? cur.help + ' ' + line : line; continue; }
    trailing.push(line);
  }
  flush();

  while (desc.length && !desc[0]) desc.shift();
  while (desc.length && !desc[desc.length - 1]) desc.pop();
  out.description = desc.join('\n');
  out.closing = trailing.join('\n');
  return out;
}

if (typeof module !== 'undefined') module.exports = { parseSurveyMd };
