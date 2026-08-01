# 관리자 전용 스트레칭 초안 API

Gemini는 일반 사용자 루틴 생성에 사용하지 않는다. 소비자용
`POST /v1/routines:generate`는 번들 카탈로그만 사용해 로컬 프리셋을 조합한다.
Gemini에 도달할 수 있는 유일한 경로는 아래 관리자 초안 API다.

## 인증과 제한

- 경로: `POST /v1/admin/stretch-drafts:generate`
- 인증: `Authorization: Bearer <GIJIGAE_ADMIN_TOKENS 중 하나>`
- 소비자용 `GIJIGAE_CLIENT_TOKENS`는 관리자 경로에서 거절된다.
- 관리자·소비자 토큰이 같으면 서버가 시작되지 않는다.
- 기본 관리자 속도 제한은 분당 3회이며 무료 티어 일일 상한도 적용된다.
- 관리자 토큰은 Play Store 배포 APK나 소스에 넣지 않는다. 데모에서는 런타임 주입만
  사용하고, 운영 전에는 별도 내부 관리자 앱과 사용자별 인증·권한으로 교체한다.

## 요청

```json
{
  "prompt": "앉아서 손목을 부드럽게 움직이는 신규 동작을 만들어 주세요.",
  "bodyPart": "손목",
  "posture": "seated",
  "targetDurationSeconds": 20
}
```

- `bodyPart`: `목`, `어깨`, `등`, `허리`, `엉덩이`, `손목`, `종아리`, `발목`, `전신`
- `posture`: `seated` 또는 `standing`
- `targetDurationSeconds`: 10~60초 정수
- 선언되지 않은 필드는 거절된다.

## 성공 응답

```json
{
  "draft": {
    "id": "stretch_wrist_wave_seated",
    "name": "앉아서 손목 물결 움직임",
    "bodyPart": "손목",
    "posture": "seated",
    "difficulty": "gentle",
    "defaultDurationSeconds": 20,
    "minDurationSeconds": 10,
    "maxDurationSeconds": 30,
    "instructions": "팔을 편안히 두고 양쪽 손목을 천천히 위아래로 움직입니다.",
    "safetyNote": "통증이나 불편함이 생기면 즉시 동작을 중단하세요.",
    "accessibilityLabel": "앉은 자세에서 양쪽 손목을 천천히 위아래로 움직입니다.",
    "contraindications": ["최근 손목 수술 또는 급성 손상"],
    "assetPath": "assets/lottie/stretch_wrist_wave_seated.json",
    "source": "admin-ai-draft"
  }
}
```

## 안전 경계와 발행

이 API는 읽기 전용 생성 작업이다. 파일, DB, 앱 카탈로그를 수정하지 않으며 발행
엔드포인트도 제공하지 않는다. 모델 출력은 다음 조건을 모두 통과해야 반환된다.

- 요청한 부위·자세·기본 시간과 정확히 일치
- `gentle` 난이도, 허용 시간 범위, 고정 JSON Schema 준수
- 기존 카탈로그 ID·이름과 중복 금지
- 의료 효과, URL, Markdown, 추가 필드, 위험 지시 금지
- 통증·불편 시 중단 문구와 금기 정보 필수

운영자는 초안을 검토하고 Lottie 에셋을 실제로 제작한 뒤, 별도의 명시적 카탈로그
버전 변경 작업과 코드 리뷰를 통해서만 앱에 반영한다. 향후 발행 API를 추가하더라도
초안 생성과 분리하고 관리자 재인증, 스키마 검증, 전문가 승인 정보를 요구해야 한다.
