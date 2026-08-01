import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/stretch/data/routine_api_client.dart';
import 'package:gijigae/features/stretch/data/routine_response_validator.dart';
import 'package:gijigae/features/stretch/data/stretch_catalog.dart';
import 'package:gijigae/features/stretch/domain/routine_generation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StretchCatalog catalog;
  late RoutineResponseValidator validator;

  setUpAll(() async {
    catalog = await AssetStretchCatalogLoader().load();
    validator = RoutineResponseValidator(catalog);
  });

  test('Bearer 인증으로 요청하고 정상 구조화 응답을 검증한다', () async {
    final mock = MockClient((request) async {
      expect(request.url.path, '/v1/routines:generate');
      expect(request.headers['authorization'], 'Bearer runtime-token');
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['bodyParts'], ['손목']);
      return http.Response(
        jsonEncode(_validResponse(catalog)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(mock.close);
    final client = RoutineApiClient(
      baseUri: Uri.parse('https://api.example.test'),
      tokenProvider: () async => 'runtime-token',
      validator: validator,
      httpClient: mock,
    );

    final result = await client.generate(
      const RoutineGenerationRequest(
        text: '손목을 가볍게 풀고 싶어요.',
        bodyParts: {'손목'},
      ),
    );

    expect(result, isA<RoutineReady>());
  });

  for (final testCase in [
    (429, 'RATE_LIMITED', RoutineGenerationErrorCode.rateLimited),
    (503, 'UPSTREAM_QUOTA', RoutineGenerationErrorCode.upstreamQuota),
    (504, 'UPSTREAM_TIMEOUT', RoutineGenerationErrorCode.upstreamTimeout),
    (
      502,
      'UPSTREAM_UNAVAILABLE',
      RoutineGenerationErrorCode.upstreamUnavailable,
    ),
  ]) {
    test('${testCase.$2} 오류를 사용자 친화적 앱 오류로 변환한다', () async {
      final mock = MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'error': {
                'code': testCase.$2,
                'message': '잠시 후 다시 시도하거나 프리셋을 이용해 주세요.',
                'retryable': true,
                'fallbackAvailable': true,
                'requestId': 'request_test_001',
              },
            }),
          ),
          testCase.$1,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      addTearDown(mock.close);
      final client = RoutineApiClient(
        baseUri: Uri.parse('https://api.example.test'),
        tokenProvider: () async => 'runtime-token',
        validator: validator,
        httpClient: mock,
      );

      await expectLater(
        client.generate(const RoutineGenerationRequest(text: '가볍게 움직이고 싶어요.')),
        throwsA(
          isA<RoutineGenerationException>()
              .having((error) => error.code, 'code', testCase.$3)
              .having((error) => error.fallbackAvailable, 'fallback', isTrue)
              .having(
                (error) => error.requestId,
                'requestId',
                'request_test_001',
              ),
        ),
      );
    });
  }
}

Map<String, Object?> _validResponse(StretchCatalog catalog) => {
  'status': 'routine',
  'source': 'ai',
  'routineId': 'routine_test_001',
  'title': '가벼운 기지개',
  'rationale': '선호한 부위를 편안한 범위에서 움직이도록 구성했습니다.',
  'exercises': catalog.exercises
      .take(9)
      .map((exercise) => {'exerciseId': exercise.id, 'durationSeconds': 20})
      .toList(),
  'totalDurationSeconds': 180,
  'safetyNotice': '통증이나 불편함이 생기면 즉시 중단하세요.',
  'catalogSchemaVersion': catalog.schemaVersion,
};
