"""(하위 에이전트용) 답을 기다리는 요청이 올 때까지 기다렸다가, 가장 오래된 요청 하나를 출력해요.
사용: python tools/ai-test-wait.py [최대대기초=240]   요청이 없으면 'NONE', .ai-test/STOP 파일이 있으면 'STOP'"""
import os, sys, time, json
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '.ai-test')
IN, OUT = os.path.join(R, 'inbox'), os.path.join(R, 'outbox')
end = time.time() + (int(sys.argv[1]) if len(sys.argv) > 1 else 240)
while time.time() < end:
    if os.path.exists(os.path.join(R, 'STOP')): print('STOP'); sys.exit()
    pend = sorted((f for f in os.listdir(IN) if f.endswith('.json') and not os.path.exists(os.path.join(OUT, f))),
                  key=lambda f: os.path.getmtime(os.path.join(IN, f)))
    if pend:
        f = pend[0]
        print('REQUEST_ID=' + f[:-5]); print(open(os.path.join(IN, f), encoding='utf-8').read()); sys.exit()
    time.sleep(1)
print('NONE')
