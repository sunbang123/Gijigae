# T-005: 동작 카탈로그와 Lottie 에셋

- 카탈로그 ID: `gijigae-core`
- 스키마 버전: 1
- 동작 수: 24개
- 에셋 형식: Lottie JSON, 512×512, 30fps, 3초 루프
- 에셋 출처: 저장소 내 생성기에서 만든 프로젝트 원본

## 설계 원칙

1. Gemini와 앱은 카탈로그에 존재하는 ID만 사용한다.
2. 좌우 동작은 별도 ID로 분리한다.
3. AI는 카탈로그의 수행 설명과 안전 문구를 덮어쓰지 않는다.
4. 기본 시간은 최소·최대 허용 시간 안에 있어야 한다.
5. 모든 동작은 접근성 설명과 금기 정보를 가진다.
6. 에셋 경로와 동작 ID는 1:1이어야 한다.

## 필드

| 필드 | 의미 |
|---|---|
| `id` | 영문 소문자와 밑줄로 구성한 고유 ID |
| `name` | 사용자에게 표시할 한국어 이름 |
| `bodyPart` | 목, 어깨, 등, 허리, 엉덩이, 손목, 종아리, 발목, 전신 |
| `posture` | 앉아서 또는 서서 |
| `difficulty` | MVP에서는 `gentle`만 허용 |
| `defaultDurationSeconds` | 추천 기본 수행 시간 |
| `minDurationSeconds` | AI가 선택 가능한 최소 시간 |
| `maxDurationSeconds` | AI가 선택 가능한 최대 시간 |
| `instructions` | 검수 대상 수행 방법 원문 |
| `safetyNote` | 플레이어에 표시할 중단·주의 문구 |
| `accessibilityLabel` | 화면을 보지 않는 사용자를 위한 동작 설명 |
| `contraindications` | 추천을 피해야 하는 대표 상황 |
| `assetPath` | 앱 번들의 Lottie JSON 경로 |
| `licenseId` | 에셋 권리 식별자 |
| `source` | 에셋 출처 또는 생성 방식 |

## 범위

- 목 4개
- 어깨·가슴 4개
- 등·허리 5개
- 엉덩이 2개
- 손목 4개
- 전신 1개
- 종아리 2개
- 발목 1개
- 보조 상체 동작 1개

## 안전 검토 상태

현재 설명과 금기는 T-002 개발 정책을 적용한 초안이다. 공개 베타 전에 운동 또는
의료 전문가가 동작별 수행 방법, 시간 범위, 금기 문구를 검토해야 한다.

## 재생성

```powershell
dart run tool/generate_stretch_catalog.dart
```

생성 후 테스트에서 ID·경로 중복, 파일 1:1 매핑, JSON 파싱, Lottie 조합 파싱,
시간 범위와 안전 메타데이터를 검증한다.
