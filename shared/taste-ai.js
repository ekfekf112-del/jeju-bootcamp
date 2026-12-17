/* 취향 추천 공용 코드 (할망의 미완성 제주 등 여러 앱이 같이 써요)
   - rank(): 규칙 추천  - parse(): AI 답 검사  - ask(): AI 호출(시간 제한 · 실패 시 null)
   설정은 ../config.js (window.JJ_CONFIG.ai), 고정 지시는 ../prompts/*.md */
window.TasteAI = (function () {
  const LV = { easy: ['쉬움'], mid: ['쉬움', '보통'], hard: ['쉬움', '보통', '어려움'] };
  const LIM = { t60: 60, t120: 120, t999: 9999 };
  const WHO = { solo: '혼자', couple: '커플', family: '가족', friends: '친구' };
  const VIEW = { sunrise: '일출', sunset: '노을', eok: '억새', forest: '숲길', sea: '바다 전망' };
  const WALK = { easy: '가볍게', mid: '적당히', hard: '오래 걸어도 좋게' };
  const TIME = { t60: '1시간 안', t120: '1~2시간', t999: '반나절 이상' };
  const WHYWHO = { '혼자': '혼자 가기 좋아요', '커플': '커플에게 어울려요', '가족': '가족에게 어울려요', '친구': '친구와 가기 좋아요' };
  const cfg = () => (window.JJ_CONFIG && window.JJ_CONFIG.ai) || {};
  const labels = T => ({ who: WHO[T.who], walk: WALK[T.walk], time: TIME[T.time], view: VIEW[T.view] });

  /* 점수 규칙: 걷는 힘·시간은 '조건'(넘으면 제외), 풍경 맞는 오름 먼저(분위기 4점·계절 설명 2점), 동행 3점, 걷는 힘 딱 맞으면 1점 */
  function rank(T, oreums) {
    const lv = LV[T.walk] || [], lim = LIM[T.time] || 9999, W = WHO[T.who], V = VIEW[T.view];
    const bonus = { easy: { '쉬움': 1 }, mid: { '보통': 1 }, hard: { '어려움': 1.5, '보통': .5 } }[T.walk] || {};
    const all = oreums.filter(o => o.difficulty && lv.includes(o.difficulty) && o.walk.roundTripMin <= lim).map(o => {
      let sc = 0, view = 0; const why = [];
      if ((o.moods || []).some(m => m.includes(V))) { view = 4; why.push(V + ' 좋아요'); }
      else if ((o.seasons || []).some(x => (x.season + x.reason).includes(V))) { view = 2; why.push(V + '도 볼 수 있어요'); }
      sc += view;
      if ((o.companions || []).includes(W)) { sc += 3; why.push(WHYWHO[W]); }
      sc += bonus[o.difficulty] || 0;
      if (o.rain && o.rain.possible) sc += .2;
      if (!view) why.unshift('풍경은 조금 달라요');
      why.push(o.difficulty + ' · 오르기 ' + o.walk.toTopMin + '분');
      return { o, sc, view, why };
    }).sort((a, b) => b.sc - a.sc);
    return all.filter(r => r.view).concat(all.filter(r => !r.view && r.sc >= 3)).slice(0, 3);
  }

  /* AI 답 검사: 목록에 없는 id·중복·이상한 길이는 버려요. 쓸 게 없으면 null */
  function parse(txt, oreums) {
    let j; try { j = typeof txt === 'object' ? txt : JSON.parse(String(txt).replace(/^\s*```(?:json)?\s*|\s*```\s*$/g, '')); } catch (e) { return null; }
    if (!j || !Array.isArray(j.recommendations)) return null;
    const ids = new Set(oreums.map(o => o.id)), seen = {}, max = cfg().maxRecommendations || 3, recs = [];
    for (const r of j.recommendations) {
      if (!r || typeof r.id !== 'string' || !ids.has(r.id) || seen[r.id]) continue;
      if (typeof r.reason !== 'string' || typeof r.course !== 'string') continue;
      seen[r.id] = 1; recs.push({ id: r.id, reason: r.reason.slice(0, 120), course: r.course.slice(0, 200) });
      if (recs.length >= max) break;
    }
    if (!recs.length) return null;
    return { summary: typeof j.summary === 'string' ? j.summary.slice(0, 100) : '', recommendations: recs };
  }

  const on = () => !!(cfg().enabled && cfg().endpoint);

  /* AI 호출. 연결 안 함·실패·시간 초과·형식 오류면 null → 앱이 규칙 추천을 대신 보여 줘요 */
  async function ask(T, oreums, systemUrl) {
    if (!on()) return null;
    const c = cfg(), ctl = new AbortController(), tm = setTimeout(() => ctl.abort(), c.timeoutMs || 12000);
    try {
      const sp = await fetch(systemUrl).then(r => { if (!r.ok) throw 0; return r.text(); });
      const system = sp.includes('\n---\n') ? sp.slice(sp.indexOf('\n---\n') + 5).trim() : sp;
      const pick = o => { const r = {}; (c.sendFields || ['id', 'name']).forEach(k => { if (k in o) r[k] = o[k]; }); return r; };
      const input = { taste: Object.assign({ who: T.who, walk: T.walk, time: T.time, view: T.view }, { labels: labels(T) }), oreums: oreums.map(pick) };
      const res = await fetch(c.endpoint, { method: 'POST', headers: { 'Content-Type': 'application/json' }, signal: ctl.signal,
        body: JSON.stringify({ system, model: c.model || undefined, input }) });
      if (!res.ok) throw 0;
      const body = await res.json();
      return parse(body && body.recommendations ? body : (typeof body === 'string' ? body : (body.text || body.output || '')), oreums);
    } catch (e) { return null; } finally { clearTimeout(tm); }
  }
  /* 범용 호출: 고정 지시 + 입력 → 답(JSON 객체). 연결 안 함·실패·시간 초과면 null */
  async function call(input, systemUrl, check) {
    if (!on()) return null;
    const c = cfg(), ctl = new AbortController(), tm = setTimeout(() => ctl.abort(), c.timeoutMs || 12000);
    try {
      const sp = await fetch(systemUrl).then(r => { if (!r.ok) throw 0; return r.text(); });
      const system = sp.includes('\n---\n') ? sp.slice(sp.indexOf('\n---\n') + 5).trim() : sp;
      const res = await fetch(c.endpoint, { method: 'POST', headers: { 'Content-Type': 'application/json' }, signal: ctl.signal,
        body: JSON.stringify({ system, model: c.model || undefined, input }) });
      if (!res.ok) throw 0;
      let b = await res.json(); if (b && typeof b.text === 'string') b = b.text;
      if (typeof b === 'string') b = JSON.parse(b.replace(/^\s*```(?:json)?\s*|\s*```\s*$/g, ''));
      return check(b);
    } catch (e) { return null; } finally { clearTimeout(tm); }
  }
  return { rank, parse, ask, call, on, labels, WHO, VIEW, WALK, TIME };
})();
