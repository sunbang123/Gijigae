import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/routine_generation.dart';
import 'routine_response_validator.dart';

typedef ApiTokenProvider = Future<String> Function();

class RoutineApiClient {
  RoutineApiClient({
    required Uri baseUri,
    required this.tokenProvider,
    required this.validator,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 12),
  }) : _endpoint = baseUri.resolve('/v1/routines:generate'),
       _httpClient = httpClient ?? http.Client();

  final Uri _endpoint;
  final ApiTokenProvider tokenProvider;
  final RoutineResponseValidator validator;
  final http.Client _httpClient;
  final Duration timeout;

  Future<RoutineGenerationOutcome> generate(
    RoutineGenerationRequest request,
  ) async {
    try {
      final token = await tokenProvider();
      final response = await _httpClient
          .post(
            _endpoint,
            headers: {
              HttpHeaders.authorizationHeader: 'Bearer $token',
              HttpHeaders.contentTypeHeader: 'application/json',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);
      final decoded = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return validator.parse(
          decoded,
          targetDurationSeconds: request.targetDurationSeconds,
        );
      }
      throw _parseApiError(decoded);
    } on RoutineGenerationException {
      rethrow;
    } on TimeoutException {
      throw const RoutineGenerationException(
        code: RoutineGenerationErrorCode.upstreamTimeout,
        userMessage: '루틴 생성 시간이 초과되었습니다. 잠시 후 다시 시도하거나 프리셋을 이용해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    } on SocketException catch (_) {
      throw const RoutineGenerationException(
        code: RoutineGenerationErrorCode.networkUnavailable,
        userMessage: '네트워크에 연결할 수 없습니다. 프리셋을 이용해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    } on FormatException catch (_) {
      throw const RoutineGenerationException(
        code: RoutineGenerationErrorCode.invalidModelResponse,
        userMessage: '안전한 루틴 응답을 확인하지 못했습니다. 프리셋을 이용해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    } on http.ClientException catch (_) {
      throw const RoutineGenerationException(
        code: RoutineGenerationErrorCode.networkUnavailable,
        userMessage: 'AI 서비스에 연결할 수 없습니다. 프리셋을 이용해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    }
  }

  static RoutineGenerationException _parseApiError(Object? value) {
    if (value is! Map || value['error'] is! Map) {
      return const RoutineGenerationException(
        code: RoutineGenerationErrorCode.internalError,
        userMessage: '요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    }
    final error = (value['error']! as Map).cast<String, Object?>();
    final code = error['code'];
    final message = error['message'];
    final retryable = error['retryable'];
    final fallbackAvailable = error['fallbackAvailable'];
    if (code is! String ||
        message is! String ||
        retryable is! bool ||
        fallbackAvailable is! bool) {
      return const RoutineGenerationException(
        code: RoutineGenerationErrorCode.internalError,
        userMessage: '요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요.',
        retryable: true,
        fallbackAvailable: true,
      );
    }
    return RoutineGenerationException(
      code: _errorCodes[code] ?? RoutineGenerationErrorCode.internalError,
      userMessage: message,
      retryable: retryable,
      fallbackAvailable: fallbackAvailable,
      requestId: error['requestId'] as String?,
    );
  }

  static const _errorCodes = {
    'INVALID_REQUEST': RoutineGenerationErrorCode.invalidRequest,
    'UNAUTHORIZED': RoutineGenerationErrorCode.unauthorized,
    'RATE_LIMITED': RoutineGenerationErrorCode.rateLimited,
    'UPSTREAM_TIMEOUT': RoutineGenerationErrorCode.upstreamTimeout,
    'UPSTREAM_QUOTA': RoutineGenerationErrorCode.upstreamQuota,
    'UPSTREAM_REJECTED': RoutineGenerationErrorCode.upstreamRejected,
    'UPSTREAM_UNAVAILABLE': RoutineGenerationErrorCode.upstreamUnavailable,
    'INVALID_MODEL_RESPONSE': RoutineGenerationErrorCode.invalidModelResponse,
    'INTERNAL_ERROR': RoutineGenerationErrorCode.internalError,
  };
}
