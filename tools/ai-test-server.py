"""지금제주 AI 추천 테스트 서버 (내 컴퓨터 전용)
화면이 보낸 요청을 .ai-test/inbox 에 파일로 두고, 하위 에이전트가 .ai-test/outbox 에 답을 쓰면 그대로 돌려줘요.
실행: python tools/ai-test-server.py   (주소 http://127.0.0.1:8787/recommend)
이 서버에는 API 키가 없어요. 127.0.0.1(내 컴퓨터)에서만 열려요."""
import json, os, time, uuid, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '.ai-test')
IN, OUT = os.path.join(ROOT, 'inbox'), os.path.join(ROOT, 'outbox')
os.makedirs(IN, exist_ok=True); os.makedirs(OUT, exist_ok=True)
WAIT = 110  # 초: 이 안에 답이 없으면 화면이 규칙 추천으로 대신해요

class H(BaseHTTPRequestHandler):
    def _send(self, code, body):
        b = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode('utf-8')
        self.send_response(code)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.send_header('Access-Control-Allow-Methods', 'POST, GET, OPTIONS')
        self.send_header('Content-Length', str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_OPTIONS(self): self._send(204, b'')
    def do_GET(self):
        if self.path.startswith('/health'):
            waiting = [f for f in os.listdir(IN) if f.endswith('.json') and not os.path.exists(os.path.join(OUT, f))]
            return self._send(200, {'ok': True, 'waiting': len(waiting)})
        self._send(404, {'error': 'not found'})
    def do_POST(self):
        if not self.path.startswith('/recommend'): return self._send(404, {'error': 'not found'})
        n = int(self.headers.get('Content-Length') or 0)
        try: req = json.loads(self.rfile.read(n).decode('utf-8'))
        except Exception: return self._send(400, {'error': 'bad json'})
        inp = req.get('input') if isinstance(req.get('input'), dict) else {}
        if inp.get('mode') == 'helper':  # 오름 도우미: 화면은 질문만 보내고, 이 서버에 저장된 oreums.json 을 붙여서 하위 에이전트에게 넘겨요
            try:
                od = json.load(open(os.path.join(ROOT, '..', 'oreums.json'), encoding='utf-8'))['oreums']
                inp['data'] = {'oreums': [{k: v for k, v in o.items() if k not in ('image', 'imageNote')} for o in od]}
                req['input'] = inp
            except Exception as e:
                return self._send(500, {'error': 'oreums.json 을 못 읽었어요'})
        rid = uuid.uuid4().hex[:8]; name = rid + '.json'
        tmp = os.path.join(IN, rid + '.tmp'); 
        with open(tmp, 'w', encoding='utf-8') as f: json.dump(req, f, ensure_ascii=False)
        os.replace(tmp, os.path.join(IN, name))
        if inp.get('mode') == 'helper': print(f'[요청 {rid}] 오름 도우미 질문 {inp.get("question")!r}', flush=True)
        else: print(f'[요청 {rid}] 취향 {req.get("input",{}).get("taste",{}).get("labels")}', flush=True)
        out = os.path.join(OUT, name); t0 = time.time()
        while time.time() - t0 < WAIT:
            if os.path.exists(out):
                with open(out, 'rb') as f: data = f.read()
                print(f'[답변 {rid}] {time.time()-t0:.0f}초', flush=True)
                return self._send(200, data)
            time.sleep(0.5)
        print(f'[시간 초과 {rid}]', flush=True)
        self._send(504, {'error': 'timeout'})
    def log_message(self, *a): pass

if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8787
    print(f'AI 테스트 서버: http://127.0.0.1:{port}/recommend', flush=True)
    ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
