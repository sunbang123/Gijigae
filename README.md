# 기지개 (Gijigae)

현재 컨디션과 가용 시간에 맞는 안전한 스트레칭 루틴을 제공하는 Flutter 앱입니다.

## 현재 구현 범위

- T-001: MVP 범위, 핵심·예외 사용자 흐름
- T-002: 스트레칭 안전·금기·폴백 정책
- T-003: Android Flutter 앱, Riverpod 의존성 주입, 4탭 라우팅, 테마, CI
- T-004: 설정 저장소, SQLite 모델·저장소, 버전 마이그레이션
- T-005: 프로젝트 원본 Lottie 24개, 카탈로그 v1, DB 시딩
- T-006: 관리자 전용 Gemini 3.5 Flash-Lite 스트레칭 초안 API
- T-007: 관리자 권한 분리, 구조화 초안, 위험·악의적 입력 안전 회귀 테스트
- 데모: 일반 사용자 오프라인 루틴 폼과 운영자 초안 검수·로컬 반영 폼

## 개발 환경

- Flutter 3.44.8 stable
- Dart 3.12.2
- Android 우선

Samsung SM-F731N, Android 16(API 36) 실기기에 최신 프로토타입 APK를 설치해
오프라인 폼, 손목·발목 선택 항목, 로컬 루틴 결과와 운영자 데모 진입을 확인했습니다.

현재 검증에 사용한 SDK는 `C:\tmp\flutter_3.44.8\flutter`, Android SDK는
`C:\tmp\android_sdk`, JDK는 `C:\tmp\temurin17\jdk-17.0.20+8`에 있습니다.
이 경로는 임시 개발 도구 위치이므로 장기 사용 시 영구 경로로 옮기고 PATH를 설정하세요.

## 검증

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

관리자 AI 서버는 별도로 검증합니다. 일반 사용자 앱은 이 서버에 의존하지 않습니다.

```powershell
cd server
pnpm install
pnpm typecheck
pnpm test
pnpm build
```

기본 서버 설정은 `GEMINI_FREE_TIER_MODE=true`이며 Gemini는 관리자 초안 경로에서만
호출됩니다. 일반 사용자 홈은 승인된 24개 동작을 휴대폰 안에서 조합하므로 네트워크와
Gemini 없이 동작합니다. debug 빌드 설정의 `운영자 콘텐츠 데모`에서는 초안 생성·수정·
미리보기·기기 로컬 저장 흐름을 체험할 수 있지만 실제 사용자 카탈로그를 게시하지
않습니다. release 빌드에서는 이 데모 진입점이 기본 비활성화됩니다.

제품 및 안전 기준은 `docs/product`, API 계약은 `docs/api`, 기술 결정은
`docs/architecture`에서 확인할 수 있습니다.
