# 관리자용 Gemini 무료 티어 운영

## 적용 범위

- Play Store에 배포하는 일반 사용자 앱은 Gemini와 Cloud Run을 사용하지 않는다.
- 사용자의 스트레칭 루틴은 앱에 포함된 검수 카탈로그로 오프라인 생성한다.
- Gemini는 운영자가 새 스트레칭 메타데이터 **초안**을 만들 때만 사용한다.
- Cloud Run은 그 관리자 API를 외부에서 운영해야 할 때 선택할 수 있는 배포 수단이며,
  앱 출시 자체의 필수 구성 요소가 아니다.

## 권한 경계

- `POST /v1/admin/stretch-drafts:generate`만 Gemini를 호출한다.
- 요청에는 일반 사용자 토큰과 다른 `GIJIGAE_ADMIN_TOKENS`가 필요하다.
- 서버는 관리자 토큰과 사용자 토큰이 같으면 시작을 거부한다.
- Gemini 결과는 검증된 `draft`로만 반환하며 카탈로그를 자동 수정하거나 게시하지 않는다.
- `GEMINI_API_KEY`와 관리자 토큰은 서버 런타임 Secret으로만 주입한다. Flutter 소스,
  APK, Git 저장소에는 넣지 않는다.

## 무료 티어 설정 예시

```dotenv
GEMINI_API_KEY=replace-with-runtime-secret
GIJIGAE_CLIENT_TOKENS=replace-with-at-least-32-random-characters
GIJIGAE_ADMIN_TOKENS=use-a-different-at-least-32-character-admin-secret
GEMINI_MODEL=gemini-3.5-flash-lite
GEMINI_FREE_TIER_MODE=true
GEMINI_FREE_TIER_DAILY_REQUEST_LIMIT=100
GEMINI_TIMEOUT_MS=10000
RATE_LIMIT_MAX=10
RATE_LIMIT_WINDOW_MS=60000
ADMIN_RATE_LIMIT_MAX=3
ADMIN_RATE_LIMIT_WINDOW_MS=60000
```

`GEMINI_FREE_TIER_DAILY_REQUEST_LIMIT`은 이 서버의 프로세스 메모리 안에서 세는 보조
상한이다. 인스턴스 재시작이나 여러 인스턴스에서는 초기화될 수 있으므로 공급자의 실제
할당량을 대신하지 않는다. 운영 배포에서는 AI Studio의 현재 할당량과 결제 연결 상태를
별도로 확인한다.

## Cloud Run을 선택할 때

`server/cloudrun.free-tier.yaml`은 관리자 API를 위한 선택 구성이다.

- 최소 인스턴스 0, 최대 인스턴스 1
- CPU throttling
- 동시 요청 10
- CPU 1, 메모리 256MiB
- 요청 제한 시간 30초(10초 Gemini 호출을 최대 2회 시도할 여유 포함)
- Gemini API 키, 사용자 토큰, 관리자 토큰을 Secret 참조로 주입

Cloud Run 자체의 무료 사용량을 초과하면 과금될 수 있다. 예산 알림과 서비스별 최대
인스턴스를 함께 설정한다. 관리자 API를 로컬 또는 다른 서버에서만 실행한다면 Cloud Run은
전혀 배포하지 않아도 된다.

## 운영 흐름

1. 운영자가 관리자 도구에서 새 스트레칭 요구사항을 입력한다.
2. 관리자 API가 Gemini 초안을 생성하고 허용 목록·안전 규칙·중복을 검증한다.
3. 운영자가 초안을 수정하고 운동 전문가 및 자산 검수를 진행한다.
4. 승인된 항목만 버전 지정·서명된 카탈로그로 게시한다.
5. 일반 사용자 앱은 게시된 카탈로그를 읽기 전용으로 동기화한다.

현재 프로토타입은 1~3번의 화면 흐름과 로컬 데모 반영까지만 제공한다. 실제 원격 게시와
일반 앱 동기화는 출시 전 별도 구현이 필요하다.

## 배포 전 체크리스트

- [ ] 일반 사용자 APK에 Gemini API 키와 관리자 토큰이 없다.
- [ ] 관리자·사용자 토큰이 서로 다르고 각각 32자 이상이다.
- [ ] 관리자 API가 TLS 뒤에서만 노출된다.
- [ ] Cloud Run을 쓸 경우 전용 최소 권한 서비스 계정과 인증된 ingress/IAM 정책을 설정한다.
- [ ] 관리자 인증을 장기 고정 토큰에서 역할 기반 인증으로 교체한다.
- [ ] App Check, 감사 로그, 관리자 재인증을 적용한다.
- [ ] AI Studio의 현재 무료 티어 할당량과 결제 설정을 확인한다.
- [ ] 초안이 자동 게시되지 않고 사람 검수와 자산 검사를 거친다.
