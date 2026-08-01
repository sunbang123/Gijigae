import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/admin/data/admin_stretch_draft_client.dart';
import 'package:gijigae/features/admin/domain/admin_stretch_draft.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const request = AdminStretchDraftRequest(
    prompt: '키보드 사용 후 손목을 풀고 싶어요',
    bodyPart: '손목',
    posture: 'seated',
    targetDurationSeconds: 25,
  );

  test(
    'demo client returns the same valid draft for the same request',
    () async {
      const client = DemoAdminStretchDraftClient();

      final first = await client.generate(request);
      final second = await client.generate(request);

      expect(first.toJson(), second.toJson());
      expect(first.id, startsWith('stretch_demo_wrist_'));
      expect(first.bodyPart, '손목');
      expect(first.defaultDurationSeconds, 25);
      expect(first.validationErrors(), isEmpty);
    },
  );

  test(
    'http client sends a runtime admin token to the admin endpoint',
    () async {
      late http.Request captured;
      final expectedDraft = await const DemoAdminStretchDraftClient().generate(
        request,
      );
      final client = HttpAdminStretchDraftClient(
        baseUri: Uri.parse('https://api.example.com/operator/'),
        tokenProvider: () async => 'short-lived-admin-token',
        httpClient: MockClient((incoming) async {
          captured = incoming;
          return http.Response(
            jsonEncode({'draft': expectedDraft.toJson()}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final result = await client.generate(request);

      expect(
        captured.url.toString(),
        'https://api.example.com/operator/v1/admin/stretch-drafts:generate',
      );
      expect(
        captured.headers['Authorization'],
        'Bearer short-lived-admin-token',
      );
      expect(jsonDecode(captured.body)['bodyPart'], '손목');
      expect(result.id, expectedDraft.id);
    },
  );

  test('http client refuses to call without an administrator token', () async {
    final client = HttpAdminStretchDraftClient(
      baseUri: Uri.parse('https://api.example.com/'),
      tokenProvider: () async => null,
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(
      () => client.generate(request),
      throwsA(
        isA<AdminDraftClientException>().having(
          (error) => error.code,
          'code',
          AdminDraftClientErrorCode.authenticationRequired,
        ),
      ),
    );
  });

  test('client rejects a request outside the server prompt contract', () async {
    var tokenWasRequested = false;
    final client = HttpAdminStretchDraftClient(
      baseUri: Uri.parse('https://api.example.com/'),
      tokenProvider: () async {
        tokenWasRequested = true;
        return 'short-lived-admin-token';
      },
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(
      () => client.generate(
        const AdminStretchDraftRequest(
          prompt: '짧은 요청',
          bodyPart: '손목',
          posture: 'seated',
          targetDurationSeconds: 25,
        ),
      ),
      throwsA(
        isA<AdminDraftClientException>().having(
          (error) => error.code,
          'code',
          AdminDraftClientErrorCode.invalidRequest,
        ),
      ),
    );
    expect(tokenWasRequested, isFalse);
  });

  test('draft parser enforces the server field limits', () async {
    final valid = await const DemoAdminStretchDraftClient().generate(request);

    expect(
      () => AdminStretchDraft.fromJson({...valid.toJson(), 'name': '한'}),
      throwsFormatException,
    );
    expect(
      () => AdminStretchDraft.fromJson({
        ...valid.toJson(),
        'contraindications': [
          '첫 번째 금기',
          '두 번째 금기',
          '세 번째 금기',
          '네 번째 금기',
          '다섯 번째 금기',
        ],
      }),
      throwsFormatException,
    );
    expect(
      () => AdminStretchDraft.fromJson({
        ...valid.toJson(),
        'id': 'stretch_${List.filled(65, 'a').join()}',
      }),
      throwsFormatException,
    );
  });

  test('503 UPSTREAM_QUOTA maps to the administrator quota error', () async {
    final client = HttpAdminStretchDraftClient(
      baseUri: Uri.parse('https://api.example.com/'),
      tokenProvider: () async => 'short-lived-admin-token',
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'UPSTREAM_QUOTA'},
          }),
          503,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    expect(
      () => client.generate(request),
      throwsA(
        isA<AdminDraftClientException>().having(
          (error) => error.code,
          'code',
          AdminDraftClientErrorCode.quotaExceeded,
        ),
      ),
    );
  });
}
