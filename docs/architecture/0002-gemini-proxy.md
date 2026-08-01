# ADR-0002: 관리자 전용 Gemini 초안 프록시

- 상태: 채택, ADR-0003으로 사용자 흐름 보완
- 기준일: 2026-08-01
- 적용 작업: T-006, T-007

## 결정

- 일반 사용자 루틴은 Flutter 앱의 검수 카탈로그와 로컬 생성기로 만든다.
- Gemini는 운영자가 새 스트레칭 메타데이터 초안을 만들 때만 호출한다.
- 관리자 호출은 Node.js 22 TypeScript 서버의
  `POST /v1/admin/stretch-drafts:generate`로 한정한다.
- 서버는 무료 티어를 지원하는 GA 모델 `gemini-3.5-flash-lite`와 구조화 출력을
  사용한다.
- `GEMINI_FREE_TIER_MODE=true`가 기본이며 다른 모델이면 서버 시작을 거부한다.
- Gemini 출력은 요청한 부위·자세·시간, gentle 난이도, ID·이름 중복, 안전 문구,
  금지 마크업과 JSON Schema를 서버에서 다시 검증한다.
- API는 검수 전 `draft`만 반환하고 파일·DB·카탈로그를 수정하거나 자동 게시하지
  않는다.
- Gemini 키와 관리자 토큰은 Flutter 앱과 저장소에 넣지 않고 서버 런타임 Secret으로
  주입한다.
- 관리자 요청 원문은 로그에 남기지 않는다.

## 인증과 호출 제한

- 소비자 토큰과 관리자 토큰은 별도 목록으로 관리하고 같은 값이면 서버가 시작되지
  않는다.
- 관리자 경로는 관리자 토큰만 허용하며 소비자 토큰을 HTTP 401로 거절한다.
- 기본 관리자 제한은 분당 3회, Gemini 소프트 캡은 서버 인스턴스당 하루 100회다.
- Bearer 토큰은 내부 데모용 경계다. Play Store용 일반 APK에는 관리자 토큰을 절대
  포함하지 않는다.
- 실제 운영 전 별도 내부 관리자 앱 또는 콘솔과 Firebase Auth custom claims 같은
  사용자별 역할 검증, App Check, 재인증, 감사 로그로 교체한다.

## 사용자 앱과 실패 처리

일반 사용자 앱은 Gemini와 이 서버에 의존하지 않는다. 네트워크가 없어도 로컬
카탈로그로 루틴을 생성하고, 위험 문구는 로컬 안전 정책으로 차단한다. 관리자 Gemini
호출이 실패하거나 무료 할당량이 소진되어도 사용자 스트레칭 기능에는 영향이 없다.

## 개인정보와 무료 티어

- Gemini Interactions 요청은 `store: false`로 보낸다.
- 무료 티어 데이터는 Google 제품 개선에 사용될 수 있으므로 운영자는 개인 식별 정보,
  사용자 건강 정보 또는 실제 사용자 입력을 관리자 프롬프트에 붙여 넣지 않는다.
- 과금 방지의 최종 경계는 AI Studio에서 `Free`로 표시되고 Cloud Billing이 연결되지
  않은 별도 Gemini 프로젝트다.

## 배포 역할

Cloud Run은 Play Store 앱의 필수 백엔드가 아니다. 실제 Gemini 관리자 기능이 필요할
때만 낮은 트래픽의 내부 운영 도구로 배포한다. 프로토타입의 운영자 화면은 네트워크
없이 결정적인 예시 초안을 만들고 로컬 데모 저장소에만 반영한다.

## 관련 문서

- `docs/architecture/0003-admin-only-ai-offline-demo.md`
- `server/docs/admin-stretch-drafts-api.md`
- `docs/deployment/gemini-free-tier.md`
