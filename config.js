/* ============================================================
   지금제주·할망의 미완성 제주 · AI 연결 설정 (두 앱이 이 파일 한 곳을 같이 써요)
   ------------------------------------------------------------
   지금은 '연결 안 함' 상태예요. 앱은 규칙 추천으로만 동작해요.

   ⚠️ 이 파일은 공개 저장소(GitHub Pages)에 올라가요.
      API 키·비밀번호는 절대 여기에 쓰지 마세요.
      AI 회사의 키는 '중간 서버(프록시)'에만 두고, 이 파일에는
      그 서버의 주소(endpoint)만 적어요.
   ============================================================ */
window.JJ_CONFIG = {
  ai: {
    enabled: false,          // true 로 바꾸면 결과 화면에서 AI 추천을 받아요 (endpoint 필요)
    endpoint: "",            // 예: "https://내-프록시.example.com/recommend"  (비어 있으면 연결 안 함)
    model: "",               // 프록시가 쓸 모델 이름. 비워 두면 프록시 기본값
    timeoutMs: 12000,        // 이 시간 안에 답이 없으면 규칙 추천으로 대신 보여 줘요
    testEndpoint: "http://127.0.0.1:8787/recommend",  // 내 컴퓨터 테스트 서버 (주소 끝에 ?ai=test 를 붙이면 이걸 써요)
    maxRecommendations: 3,   // AI가 줄 수 있는 추천 개수
    systemPromptUrl: "../prompts/system-prompt.md",  // 매번 똑같이 보낼 고정 지시
    halmangSystemPromptUrl: "../prompts/halmang-system-prompt.md",  // 할망의 미완성 제주 앱의 고정 지시 (말투·세계관 포함)
    mythSystemPromptUrl: "../prompts/halmang-myth-prompt.md",  // 나만의 오름 신화 짓기용 고정 지시
    askSystemPromptUrl: "../prompts/halmang-ask-prompt.md",  // 할망에게 물어보기용 고정 지시
    saySystemPromptUrl: "../prompts/halmang-say-prompt.md",  // 할망의 한마디(홈·걷기·쉬는 곳)용 고정 지시
    helperMode: "agent",     // 오름 도우미 방식: "chatbot"(질문에 답만, 되묻기·코스 없음) 또는 "agent"(조건을 되묻고 코스 카드를 만들어요). 주소 끝 ?helpermode=agent 로 잠깐 바꿔 볼 수 있어요
    helperChatbotPromptUrl: "../prompts/halmang-helper-chatbot-prompt.md",  // 오름 도우미 챗봇 방식 고정 지시
    helperSystemPromptUrl: "../prompts/halmang-helper-prompt.md",  // 오름 도우미 Agent 방식 고정 지시 (되묻기 → 저장된 오름 안에서 코스 카드)
    restSystemPromptUrl: "../prompts/halmang-rest-prompt.md",  // 쉼 처방 AI 추천용 고정 지시
    storySystemPromptUrl: "../prompts/halmang-story-prompt.md",  // 자라는 오름 이야기용 고정 지시
    oreumsUrl: "../oreums.json",                      // AI가 고를 수 있는 목록
    sendFields: [            // AI에게 보내는 오름 정보 (개인정보 없음, 이 목록만 보내요)
      "id", "name", "region", "difficulty", "walk", "companions", "moods", "rain", "tagline", "notice"
    ]
  }
};

/* 테스트 모드: 주소 끝에 ?ai=test 를 붙여 열면, 이 컴퓨터의 테스트 서버(tools/ai-test-server.py)로 요청을 보내요.
   평소(주소에 ?ai=test 없음)에는 위 설정(연결 안 함) 그대로예요. */
if (/[?&]ai=test\b/.test(location.search)) {
  Object.assign(window.JJ_CONFIG.ai, { enabled: true, endpoint: window.JJ_CONFIG.ai.testEndpoint, timeoutMs: 120000 });
}
