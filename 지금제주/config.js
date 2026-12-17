/* ============================================================
   지금제주 · AI 연결 설정 (이 파일 한 곳에서만 바꿔요)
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
    maxRecommendations: 3,   // AI가 줄 수 있는 추천 개수
    systemPromptUrl: "../prompts/system-prompt.md",  // 매번 똑같이 보낼 고정 지시
    oreumsUrl: "../oreums.json",                      // AI가 고를 수 있는 목록
    sendFields: [            // AI에게 보내는 오름 정보 (개인정보 없음, 이 목록만 보내요)
      "id", "name", "region", "difficulty", "walk", "companions", "moods", "rain", "tagline", "notice"
    ]
  }
};
