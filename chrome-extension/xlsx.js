// 설문 엑셀 양식(.xlsx)을 읽어서 parseSurveyMd 와 같은 모양의 데이터로 바꿉니다.
// 바깥 라이브러리 없이 브라우저 기능(DecompressionStream, DOMParser)만 씁니다.
//
// 양식: tools/make_survey_template.py 로 만든 survey-template.xlsx
//   '설문 정보' 시트: A열 항목(설문 제목 / 설문 설명 / 마무리 인사), B열 내용
//   '질문' 시트: 1행 머리글, 2행부터 한 줄에 질문(또는 섹션) 하나
//     구분 | 질문 / 섹션 제목 | 종류 | 필수 | 최대 선택 | 설명 | 기타 | 보기1 … 보기15
//   머리글 이름으로 열을 찾기 때문에 열 순서를 바꾸거나 보기 열을 늘려도 읽을 수 있어요.

// ---------- .xlsx(zip) 풀기 ----------
async function unzipEntries(buf) {
  const dv = new DataView(buf);
  const bytes = new Uint8Array(buf);
  const utf8 = new TextDecoder('utf-8');
  let eocd = -1;
  for (let i = buf.byteLength - 22; i >= Math.max(0, buf.byteLength - 70000); i--) {
    if (dv.getUint32(i, true) === 0x06054b50) { eocd = i; break; }
  }
  if (eocd < 0) throw new Error('엑셀(.xlsx) 파일이 아니에요.');
  const count = dv.getUint16(eocd + 10, true);
  let p = dv.getUint32(eocd + 16, true);
  const files = {};
  for (let n = 0; n < count; n++) {
    if (dv.getUint32(p, true) !== 0x02014b50) throw new Error('엑셀 파일이 손상된 것 같아요.');
    const method = dv.getUint16(p + 10, true);
    const compSize = dv.getUint32(p + 20, true);
    const nameLen = dv.getUint16(p + 28, true);
    const extraLen = dv.getUint16(p + 30, true);
    const commentLen = dv.getUint16(p + 32, true);
    const local = dv.getUint32(p + 42, true);
    const name = utf8.decode(bytes.subarray(p + 46, p + 46 + nameLen));
    files[name] = { method, compSize, local };
    p += 46 + nameLen + extraLen + commentLen;
  }
  async function read(name) {
    const f = files[name];
    if (!f) return null;
    const start = f.local + 30 + dv.getUint16(f.local + 26, true) + dv.getUint16(f.local + 28, true);
    const data = bytes.subarray(start, start + f.compSize);
    if (f.method === 0) return utf8.decode(data);
    if (f.method !== 8) throw new Error('지원하지 않는 압축 방식이에요.');
    const stream = new Blob([data]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
    return utf8.decode(await new Response(stream).arrayBuffer());
  }
  return { names: Object.keys(files), read };
}

const XML = s => new DOMParser().parseFromString(s, 'application/xml');
const kids = (el, tag) => [...el.getElementsByTagNameNS('*', tag)];

// 시트 이름 → { "A1": "값", ... } 로 읽기
async function readWorkbook(buf) {
  const zip = await unzipEntries(buf);
  const shared = [];
  const ss = await zip.read('xl/sharedStrings.xml');
  if (ss) for (const si of kids(XML(ss), 'si')) shared.push(kids(si, 't').map(t => t.textContent).join(''));

  const wb = XML(await zip.read('xl/workbook.xml'));
  const rels = XML(await zip.read('xl/_rels/workbook.xml.rels'));
  const target = {};
  for (const r of kids(rels, 'Relationship')) target[r.getAttribute('Id')] = r.getAttribute('Target');

  const sheets = {};
  for (const s of kids(wb, 'sheet')) {
    const rid = s.getAttributeNS('http://schemas.openxmlformats.org/officeDocument/2006/relationships', 'id') || s.getAttribute('r:id');
    let path = target[rid] || '';
    path = path.startsWith('/') ? path.slice(1) : 'xl/' + path.replace(/^\.\//, '');
    const xml = await zip.read(path);
    if (!xml) continue;
    const cells = {};
    for (const c of kids(XML(xml), 'c')) {
      const ref = c.getAttribute('r');
      const t = c.getAttribute('t');
      const v = kids(c, 'v')[0];
      let val;
      if (t === 's') val = shared[Number(v && v.textContent)];
      else if (t === 'inlineStr') val = kids(c, 't').map(x => x.textContent).join('');
      else val = v ? v.textContent : '';
      if (val !== undefined && val !== '') cells[ref] = String(val);
    }
    sheets[s.getAttribute('name')] = cells;
  }
  return sheets;
}

const colNum = letters => [...letters].reduce((n, ch) => n * 26 + ch.charCodeAt(0) - 64, 0);
function toRows(cells) {
  const rows = [];
  for (const [ref, val] of Object.entries(cells)) {
    const m = ref.match(/^([A-Z]+)(\d+)$/);
    if (!m) continue;
    const r = Number(m[2]) - 1, c = colNum(m[1]) - 1;
    (rows[r] ||= [])[c] = val;
  }
  return rows;
}

// ---------- 설문 데이터로 바꾸기 ----------
async function parseSurveyXlsx(buf) {
  const sheets = await readWorkbook(buf);
  const names = Object.keys(sheets);
  const qName = names.find(n => n.trim() === '질문') || names.find(n => /질문|question/i.test(n));
  if (!qName) throw new Error("'질문' 시트를 찾지 못했어요. 확장 프로그램의 엑셀 양식을 써 주세요.");
  const infoName = names.find(n => n.replace(/\s/g, '') === '설문정보');

  const out = { title: '', description: '', items: [], closing: '' };
  if (infoName) {
    for (const row of toRows(sheets[infoName])) {
      if (!row) continue;
      const key = (row[0] || '').replace(/\s/g, '');
      const val = (row[1] || '').trim();
      if (key === '설문제목') out.title = val;
      else if (key === '설문설명') out.description = val;
      else if (key === '마무리인사') out.closing = val;
    }
  }

  const rows = toRows(sheets[qName]);
  const head = (rows[0] || []).map(h => (h || '').replace(/\s/g, ''));
  const col = (...keys) => head.findIndex(h => keys.some(k => h.startsWith(k)));
  const C = {
    kind: col('구분'), title: col('질문/섹션제목', '질문', '제목'), type: col('종류'),
    req: col('필수'), max: col('최대'), desc: col('설명'), other: col('기타')
  };
  if (C.title < 0) throw new Error("'질문' 시트 1행에 '질문 / 섹션 제목' 머리글이 없어요.");
  const optCols = head.map((h, i) => (/^보기\d*$/.test(h) ? i : -1)).filter(i => i >= 0);

  const yes = v => /^(o|ㅇ|예|네|y|yes|true|1|필수)$/i.test((v || '').trim());
  const no = v => /^(x|ㅌ|아니오|아니요|n|no|false|0|선택)$/i.test((v || '').trim());
  const KIND = { '객관식': 'radio', '체크박스': 'checkbox', '장문형': 'paragraph', '단답형': 'short' };

  for (let r = 1; r < rows.length; r++) {
    const row = rows[r];
    if (!row) continue;
    const get = i => (i >= 0 && row[i] != null ? String(row[i]).trim() : '');
    const title = get(C.title);
    if (!title) continue;
    if (get(C.kind) === '섹션') { out.items.push({ type: 'section', title }); continue; }

    const options = optCols.map(get).filter(Boolean);
    const typeText = get(C.type).replace(/\s/g, '');
    let kind = KIND[typeText] || (options.length ? 'radio' : 'paragraph');
    if ((kind === 'paragraph' || kind === 'short') && options.length) kind = 'radio';
    if ((kind === 'radio' || kind === 'checkbox') && !options.length) kind = 'paragraph';
    const max = parseInt(get(C.max), 10);
    out.items.push({
      type: 'question', title, kind, options,
      help: get(C.desc),
      required: !no(get(C.req)),
      other: yes(get(C.other)),
      maxSelect: kind === 'checkbox' && max > 0 ? max : 0,
      hasBlank: kind === 'paragraph' || kind === 'short',
      notes: []
    });
  }
  return out;
}

if (typeof module !== 'undefined') module.exports = { parseSurveyXlsx };
