# T-006: 사용자 로컬 루틴과 관리자 초안 API

## 일반 사용자 루틴

Play Store 사용자 앱은 Gemini API를 호출하지 않는다. 홈 데모 폼에서 부위, 자세,
시간과 선택 메모를 입력하면 앱에 포함된 검수 카탈로그만으로 루틴을 생성한다.

- 입력 시간: 60~600초
- 부위: 목, 어깨, 등, 허리, 엉덩이, 손목, 종아리, 발목, 전신
- 자세: seated, standing 또는 제한 없음
- 출력: `RoutineReady` 또는 위험 입력의 `RoutineBlocked`
- 네트워크·Gemini·관리자 토큰 의존성 없음

기존 `POST /v1/routines:generate` 서버 경로는 호환성 검증용으로 남아 있지만 Gemini를
호출하지 않고 카탈로그 프리셋만 반환한다. Play Store 앱의 기본 흐름에서는 사용하지
않는다.

## 관리자 Gemini 초안

`POST /v1/admin/stretch-drafts:generate`

```http
Authorization: Bearer <admin-runtime-token>
Content-Type: application/json
```

```json
{
  "prompt": "앉아서 손목을 부드럽게 움직이는 신규 동작을 만들어 주세요.",
  "bodyPart": "손목",
  "posture": "seated",
  "targetDurationSeconds": 20
}
```

성공 시 자동 게시 결과가 아니라 검수할 `draft` 객체를 반환한다. 응답에는 신규 ID,
이름, 부위, 자세, gentle 난이도, 최소·기본·최대 시간, 동작 설명, 안전 안내,
접근성 문구, 금기와 예상 Lottie 경로가 포함된다.

정확한 요청·응답과 안전 조건은 `server/docs/admin-stretch-drafts-api.md`를 따른다.

## 권한 경계

- Gemini API 키는 서버 Secret에만 존재한다.
- `GIJIGAE_ADMIN_TOKENS`만 관리자 경로를 호출할 수 있다.
- `GIJIGAE_CLIENT_TOKENS`와 관리자 토큰은 서로 사용할 수 없다.
- 관리자 토큰은 Play Store APK에 포함하지 않는다.
- 프로토타입 앱의 운영자 화면은 결정적 데모 클라이언트를 사용하므로 Gemini를 실제로
  호출하지 않는다.

## 발행 경계

초안 API와 프로토타입 폼은 실제 사용자 카탈로그를 변경하지 않는다. 실제 발행에는
다음 단계가 추가로 필요하다.

1. 운영자 사용자별 인증과 관리자 역할 검증
2. 운동 전문가 안전 검수
3. Lottie 자산 제작·라이선스·무결성 검사
4. 버전 지정·서명된 카탈로그 생성
5. 승인 이력과 롤백 가능한 배포
