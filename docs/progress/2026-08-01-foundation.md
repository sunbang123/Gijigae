# 기반 구축 및 프로토타입 진행 기록 — 2026-08-01

## T-001~T-005

- MVP 범위, 입력 계약, 핵심·예외·중단 흐름 문서화
- 위험 신호 차단, 추천 허용 범위, 폴백·개인정보 정책 문서화
- Flutter Android 앱, Riverpod, go_router, Material 3, 4탭 내비게이션, CI 구성
- shared_preferences 설정 저장소와 sqflite 모델·저장소·마이그레이션 구성
- 원본 Lottie 24개와 카탈로그 v1, 에셋·메타데이터 검증, DB 버전별 시딩 구현
- 손목·발목을 정규 부위와 검색 키워드에 포함

## T-006·T-007 최종 구조

일반 사용자 루틴과 관리자 콘텐츠 제작을 분리했다.

### 일반 사용자 앱

- 홈에서 부위, 자세, 1·3·5·10분, 선택 메모를 입력하는 실행형 데모 폼 제공
- 승인된 로컬 카탈로그만으로 결정론적 루틴 생성
- 손목·발목을 직접 선택하거나 메모 키워드에서 추론
- 위험 증상 문구는 루틴 대신 중단·도움 요청 안내 표시
- Gemini, 네트워크, Cloud Run, 관리자 토큰에 의존하지 않음

### 운영자 콘텐츠 데모

- 설정의 `운영자 콘텐츠 데모`에서 새 스트레칭 요구사항 입력
- 초안 생성, 필드 수정, 미리보기, 로컬 데모 카탈로그 반영 흐름 제공
- 앱 내 데모는 네트워크와 비밀키가 필요 없는 결정적 mock 사용
- 로컬 반영은 기기에 보존되고 재진입 후 목록에서 확인 가능하지만 사용자 카탈로그에는 미게시
- debug 빌드에서만 기본 노출하고 release 빌드는 별도 빌드 플래그 없이는 진입 차단

### 관리자 Gemini 서버

- `POST /v1/admin/stretch-drafts:generate`에서만 Gemini 호출
- 일반 사용자 토큰과 분리된 관리자 Bearer 토큰 요구
- 같은 관리자·사용자 토큰 설정 시 서버 시작 거부
- 구조화 출력, 허용 부위·자세·시간, gentle 난이도, 중복 ID·이름, 위험·금지 표현 검증
- 검수 전 `draft`만 반환하고 파일·DB·카탈로그를 자동 수정하지 않음
- 기존 소비자 서버 경로는 로컬 프리셋만 반환하며 Gemini를 호출하지 않음

Cloud Run은 관리자 API를 원격 운영할 때만 선택하는 배포 대상이며 Play Store 앱의 필수
백엔드가 아니다.

## 2026-08-01 검증 결과

- Dart 포맷 완료
- Flutter 정적 분석: 오류 0건
- Flutter 전체 테스트: 46개 통과
- 서버 TypeScript typecheck 통과
- 서버 계약·권한·안전·배포 설정 테스트: 26개 통과
- 서버 TypeScript emit 빌드 통과
- Android 디버그 APK 생성 성공:
  `build/app/outputs/flutter-apk/app-debug.apk`
- release AAB 구조 빌드 성공(48.0MB):
  `build/app/outputs/bundle/release/app-release.aab`
- release 빌드의 운영자 데모 기본 비활성화 경로 컴파일 확인
- 현재 AAB는 debug 키 서명 설정이므로 Play Console 업로드 전 정식 업로드 키 설정 필요
- Samsung SM-F731N, Android 16(API 36)에 최신 디버그 APK 덮어쓰기 설치 성공
- `com.gijigae.gijigae/.MainActivity` cold start 성공(약 1.9초)
- 실기기에서 오프라인 데모, 손목·발목 선택 항목, 로컬 손목 루틴 결과와 운영자 데모 진입 확인
- 실행 프로세스의 FATAL EXCEPTION, AndroidRuntime, E/flutter, ANR 로그 없음

## 출시 전 남은 작업

- 관리자 고정 토큰을 사용자별 로그인과 관리자 역할 검증으로 교체
- 관리자 API에 App Check, 재인증, 감사 로그, 전역 호출 제한 적용
- 운동 전문가 검수와 Lottie 자산 제작·라이선스·무결성 승인 절차 마련
- 버전 지정·서명·롤백 가능한 카탈로그 게시 및 일반 앱 읽기 전용 동기화 구현
- Android release 서명, AAB, Play Console 내부 테스트, 개인정보처리방침·데이터 보안 양식 준비
