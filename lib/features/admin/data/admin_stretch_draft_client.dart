import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/admin_stretch_draft.dart';

abstract interface class AdminStretchDraftClient {
  Future<AdminStretchDraft> generate(AdminStretchDraftRequest request);
}

typedef AdminTokenProvider = Future<String?> Function();

enum AdminDraftClientErrorCode {
  invalidRequest,
  authenticationRequired,
  permissionDenied,
  quotaExceeded,
  invalidResponse,
  serviceUnavailable,
}

class AdminDraftClientException implements Exception {
  const AdminDraftClientException(this.code, this.message);

  final AdminDraftClientErrorCode code;
  final String message;

  @override
  String toString() => message;
}

/// Calls an operator-only backend. The Gemini key must remain on that backend.
///
/// This client receives a runtime administrator credential. The prototype
/// server accepts a static credential; production must replace it with a
/// short-lived identity token carrying an administrator role.
class HttpAdminStretchDraftClient implements AdminStretchDraftClient {
  HttpAdminStretchDraftClient({
    required Uri baseUri,
    required this.tokenProvider,
    http.Client? httpClient,
  }) : _baseUri = baseUri,
       _httpClient = httpClient ?? http.Client() {
    if (!_isSecureEndpoint(baseUri)) {
      throw ArgumentError.value(
        baseUri,
        'baseUri',
        'HTTPS 또는 로컬 개발 주소만 사용할 수 있습니다.',
      );
    }
  }

  final AdminTokenProvider tokenProvider;
  final Uri _baseUri;
  final http.Client _httpClient;

  @override
  Future<AdminStretchDraft> generate(AdminStretchDraftRequest request) async {
    final requestErrors = request.validationErrors();
    if (requestErrors.isNotEmpty) {
      throw AdminDraftClientException(
        AdminDraftClientErrorCode.invalidRequest,
        requestErrors.first,
      );
    }
    final token = (await tokenProvider())?.trim();
    if (token == null || token.isEmpty) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.authenticationRequired,
        '관리자 로그인이 필요합니다.',
      );
    }

    http.Response response;
    try {
      response = await _httpClient
          .post(
            _endpoint('v1/admin/stretch-drafts:generate'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 30));
    } on Object {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.serviceUnavailable,
        '초안 생성 서비스에 연결할 수 없습니다.',
      );
    }

    if (response.statusCode == 400) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.invalidRequest,
        '초안 요청 입력값을 확인해 주세요.',
      );
    }
    if (response.statusCode == 401) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.authenticationRequired,
        '관리자 로그인이 만료되었습니다.',
      );
    }
    if (response.statusCode == 403) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.permissionDenied,
        '스트레칭을 편집할 관리자 권한이 없습니다.',
      );
    }
    if (response.statusCode == 429 ||
        (response.statusCode == 503 &&
            _serverErrorCode(response) == 'UPSTREAM_QUOTA')) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.quotaExceeded,
        '현재 사용할 수 있는 AI 초안 생성 횟수를 초과했습니다. 잠시 후 다시 시도해 주세요.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.serviceUnavailable,
        '초안 생성에 실패했습니다. 잠시 후 다시 시도해 주세요.',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) throw const FormatException();
      final root = decoded.cast<String, Object?>();
      final payload = root['draft'] ?? root;
      if (payload is! Map) throw const FormatException();
      return AdminStretchDraft.fromJson(payload.cast<String, Object?>());
    } on FormatException {
      throw const AdminDraftClientException(
        AdminDraftClientErrorCode.invalidResponse,
        '서버가 검증할 수 없는 초안을 반환했습니다.',
      );
    }
  }

  Uri _endpoint(String path) {
    final basePath = _baseUri.path.endsWith('/')
        ? _baseUri.path
        : '${_baseUri.path}/';
    return _baseUri.replace(path: '$basePath$path');
  }

  static String? _serverErrorCode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return null;
      final error = decoded['error'];
      if (error is! Map) return null;
      final code = error['code'];
      return code is String ? code : null;
    } on Object {
      return null;
    }
  }

  static bool _isSecureEndpoint(Uri uri) {
    if (uri.scheme == 'https') return true;
    return uri.scheme == 'http' &&
        (uri.host == 'localhost' ||
            uri.host == '127.0.0.1' ||
            uri.host == '10.0.2.2');
  }
}

class DemoAdminStretchDraftClient implements AdminStretchDraftClient {
  const DemoAdminStretchDraftClient({this.simulatedDelay = Duration.zero});

  final Duration simulatedDelay;

  @override
  Future<AdminStretchDraft> generate(AdminStretchDraftRequest request) async {
    final requestErrors = request.validationErrors();
    if (requestErrors.isNotEmpty) {
      throw AdminDraftClientException(
        AdminDraftClientErrorCode.invalidRequest,
        requestErrors.first,
      );
    }
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final bodyLabel = request.bodyPart;
    final bodyPartSlug = _bodyPartSlugs[request.bodyPart] ?? 'full_body';
    final postureLabel = request.posture == 'standing' ? '서서' : '앉아서';
    final checksum = _stableChecksum(
      '${request.prompt}|${request.bodyPart}|${request.posture}',
    );
    final duration = request.targetDurationSeconds.clamp(10, 60);
    final id = 'stretch_demo_${bodyPartSlug}_${checksum % 10000}';

    return AdminStretchDraft(
      id: id,
      name: '$bodyLabel 가볍게 풀기',
      bodyPart: request.bodyPart,
      posture: request.posture,
      difficulty: 'gentle',
      defaultDurationSeconds: duration,
      minDurationSeconds: 10,
      maxDurationSeconds: 60,
      instructions:
          '$postureLabel 편안히 자세를 잡고 $bodyLabel 부위를 통증 없는 범위에서 천천히 움직입니다.',
      safetyNote: '날카로운 통증, 저림 또는 어지럼이 느껴지면 즉시 중단하세요.',
      accessibilityLabel:
          '$postureLabel $bodyLabel 부위를 천천히 풀어 주는 $duration초 스트레칭',
      contraindications: const ['최근 수술 또는 급성 부상', '동작 중 심해지는 통증이나 저림'],
      assetPath: 'assets/lottie/stretch_demo_placeholder.json',
      source: 'operator-demo',
    );
  }

  static int _stableChecksum(String input) {
    var value = 2166136261;
    for (final codeUnit in input.codeUnits) {
      value ^= codeUnit;
      value = (value * 16777619) & 0x7fffffff;
    }
    return value;
  }

  static const _bodyPartSlugs = {
    '목': 'neck',
    '어깨': 'shoulder',
    '등': 'back',
    '허리': 'waist',
    '엉덩이': 'hip',
    '손목': 'wrist',
    '종아리': 'calf',
    '발목': 'ankle',
    '전신': 'full_body',
  };
}
