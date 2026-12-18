"""(하위 에이전트용) 답을 검사하고 outbox 에 써요.
사용: python tools/ai-test-answer.py <요청ID>   (표준입력으로 답 JSON 한 덩어리)
검사: JSON 형식, id 가 oreums.json 에 있는지, 중복, 글자 수. 틀리면 이유를 출력하고 쓰지 않아요."""
import os, sys, json
base = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(base, '..', '.ai-test'); OUT = os.path.join(R, 'outbox')
rid = sys.argv[1]
ids = {o['id'] for o in json.load(open(os.path.join(base, '..', 'oreums.json'), encoding='utf-8'))['oreums']}
raw = sys.stdin.buffer.read().decode('utf-8', 'replace')  # Windows 에서도 한글이 깨지지 않게 UTF-8 로 읽어요
try: d = json.loads(raw.strip().strip('`').removeprefix('json').strip())
except Exception as e: print('ERROR: JSON이 아니에요', str(e).encode('ascii','replace').decode()); sys.exit(1)
errs = []
if 'pick' in d:  # 쉼 처방 AI 추천: {pick, reason, advice} — pick 은 요청의 candidates 안에서만
    try: cand = {c['id'] for c in json.load(open(os.path.join(R, 'inbox', rid + '.json'), encoding='utf-8'))['input']['candidates']}
    except Exception: cand = ids
    if d.get('pick') not in cand: errs.append('pick 은 요청의 candidates 안에 있는 id여야 해요: ' + str(d.get('pick')))
    if not isinstance(d.get('reason'), str) or not 1 <= len(d['reason']) <= 80: errs.append('reason 은 1~80자')
    if not isinstance(d.get('advice'), str) or not 5 <= len(d['advice']) <= 240: errs.append('advice 는 5~240자')
    if errs: print('ERROR:\n' + '\n'.join(errs)); sys.exit(1)
    tmp = os.path.join(OUT, rid + '.tmp')
    open(tmp, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False))
    os.replace(tmp, os.path.join(OUT, rid + '.json')); print('OK 답을 보냈어요'); sys.exit(0)
if 'myth' in d or 'answer' in d or 'story' in d or ('say' in d and 'recommendations' not in d):  # 할망 앱의 신화·물어보기 답
    if 'myth' in d:
        if not isinstance(d.get('myth'), str) or not 10 <= len(d['myth']) <= 200: errs.append('myth 는 10~200자 글자여야 해요')
        if not isinstance(d.get('say', ''), str) or len(d.get('say', '')) > 80: errs.append('say 는 80자 이내')
    elif 'story' in d:  # 자라는 오름 이야기: {story}
        if not isinstance(d.get('story'), str) or not 10 <= len(d['story']) <= 220: errs.append('story 는 10~220자 글자여야 해요')
    elif 'answer' not in d:  # 한마디: {say}
        if not isinstance(d.get('say'), str) or not 5 <= len(d['say']) <= 220: errs.append('say 는 5~220자 글자여야 해요')
    else:
        if not isinstance(d.get('answer'), str) or not 5 <= len(d['answer']) <= 320: errs.append('answer 는 5~320자 글자여야 해요')
        try: req_in = json.load(open(os.path.join(R, 'inbox', rid + '.json'), encoding='utf-8'))['input']
        except Exception: req_in = {}
        if req_in.get('mode') == 'helper' and isinstance(d.get('answer'), str):  # 오름 도우미: 되묻기 금지 · 저장된 정보에 없는 숫자 금지
            import re
            if req_in.get('style') == 'chatbot':  # 챗봇 방식: 되묻기·카드 금지
                if '?' in d['answer'] or '？' in d['answer']: errs.append('챗봇 방식은 되묻지 않아요: 물음표(?)를 빼 주세요')
                if d.get('course') is not None: errs.append('챗봇 방식은 코스 카드를 만들지 않아요: course 를 빼 주세요')
            elif d['answer'].count('?') + d['answer'].count('？') > 2: errs.append('한 번에 되묻는 건 최대 2개예요: 물음표(?)를 줄여 주세요')
            if req_in.get('style') != 'chatbot' and '확인 필요' in d['answer'] and re.search(r'(걷는|왕복|꼭대기|해발|높이)[^.\n]*\d', d['answer']): errs.append('확인 필요 정보(시간·높이 숫자)는 코스 답에 쓰지 않아요')
            pool = json.dumps(req_in.get('data', {}), ensure_ascii=False) + str(req_in.get('question', '')) + json.dumps(req_in.get('history', []), ensure_ascii=False)
            c = d.get('course')
            if c is not None:
                ids = [o.get('id') for o in req_in.get('data', {}).get('oreums', [])]
                its = c.get('items') if isinstance(c, dict) else None
                if not isinstance(its, list) or not 1 <= len(its) <= 4: errs.append('course.items 는 1~4개 목록이에요')
                else:
                    for it in its:
                        if not isinstance(it, dict) or it.get('id') not in ids: errs.append('course 의 id 가 저장된 목록에 없어요: ' + str(it)[:40])
                        elif not isinstance(it.get('reason'), str) or not 3 <= len(it['reason']) <= 90 or re.search(r'\d', it['reason']): errs.append('reason 은 3~90자, 숫자 없이 한 줄이에요')
                if not isinstance(c, dict) or not isinstance(c.get('conditions'), str) or not 3 <= len(c['conditions']) <= 70: errs.append('course.conditions 는 조건 요약 한 줄(3~70자)이에요')
            bad = [n for n in re.findall(r'\d+', d['answer']) if n not in re.findall(r'\d+', pool)]
            if bad: errs.append('저장된 정보에 없는 숫자예요: ' + ', '.join(bad))
    if errs: print('ERROR:\n' + '\n'.join(errs)); sys.exit(1)
    tmp = os.path.join(OUT, rid + '.tmp')
    open(tmp, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False))
    os.replace(tmp, os.path.join(OUT, rid + '.json')); print('OK 답을 보냈어요'); sys.exit(0)
recs = d.get('recommendations')
if not isinstance(recs, list) or len(recs) > 3: errs.append('recommendations 는 0~3개 목록이어야 해요')
else:
    seen = set()
    for r in recs:
        if r.get('id') not in ids: errs.append(f"목록에 없는 id: {r.get('id')}")
        if r.get('id') in seen: errs.append('id 중복: ' + str(r.get('id')))
        seen.add(r.get('id'))
        if not isinstance(r.get('reason'), str) or not r['reason'] or len(r['reason']) > 80: errs.append(f"reason 은 1~80자: {r.get('id')}")
        if not isinstance(r.get('course'), str) or not r['course'] or len(r['course']) > 120: errs.append(f"course 는 1~120자: {r.get('id')}")
if not isinstance(d.get('summary'), str) or len(d['summary']) > 60: errs.append('summary 는 60자 이내 글자여야 해요')
if errs: print('ERROR:\n' + '\n'.join(errs)); sys.exit(1)
tmp = os.path.join(OUT, rid + '.tmp')
open(tmp, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False))
os.replace(tmp, os.path.join(OUT, rid + '.json')); print('OK 답을 보냈어요')
