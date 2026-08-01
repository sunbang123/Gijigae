# 기지개 (Gijigae)

현재 컨디션과 가용 시간에 맞는 안전한 스트레칭 루틴을 제공하는 Flutter 앱입니다.

## 현재 구현 범위

- T-001: MVP 범위, 핵심·예외 사용자 흐름
- T-002: 스트레칭 안전·금기·폴백 정책
- T-003: Android Flutter 앱, Riverpod 의존성 주입, 4탭 라우팅, 테마, CI
- T-004: 설정 저장소, SQLite 모델·저장소, 버전 마이그레이션

## 개발 환경

- Flutter 3.44.8 stable
- Dart 3.12.2
- Android 우선

Samsung SM-F731N, Android 16(API 36) 실기기에서 디버그 설치, 4탭 이동,
강제 종료 후 재실행을 확인했습니다.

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

제품 및 안전 기준은 `docs/product`, 기술 결정은 `docs/architecture`에서 확인할 수 있습니다.
