import 'package:dio/dio.dart';

import 'config.dart';
import 'storage.dart';

/// Structured API error: {"error": {"code", "message", "details"}}.
class ApiException implements Exception {
  ApiException(this.code, this.message, {this.status, this.details});
  final String code;
  final String message;
  final int? status;
  final dynamic details;

  bool get isNetwork => code == 'network';
  bool get isNotFound => status == 404;

  @override
  String toString() => 'ApiException($status $code: $message)';

  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is Map) {
        final err = data['error'] as Map;
        return ApiException(
          err['code']?.toString() ?? 'error',
          err['message']?.toString() ?? '',
          status: e.response?.statusCode,
          details: err['details'],
        );
      }
      if (e.response == null) return ApiException('network', e.message ?? 'network error');
      return ApiException('http_${e.response?.statusCode}', e.message ?? '', status: e.response?.statusCode);
    }
    return ApiException('unknown', e.toString());
  }
}

class ApiClient {
  ApiClient(this._tokens, {Dio? dio, String? baseUrl})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: '${baseUrl ?? AppConfig.apiBaseUrl}/api/v1',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 60), // plan generation can take ~10 s
            ),
          ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = _token ?? await _tokens.read();
          _token = token;
          if (token != null && !options.headers.containsKey('Authorization')) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept-Language'] = language;
          handler.next(options);
        },
      ),
    );
  }

  final TokenStorage _tokens;

  /// Server root, e.g. http://192.168.1.10:8000 (without /api/v1).
  String get baseUrl => dio.options.baseUrl.replaceFirst(RegExp(r'/api/v1$'), '');

  void setBaseUrl(String url) => dio.options.baseUrl = '${normalizeServerUrl(url)}/api/v1';
  final Dio dio;
  String? _token;
  String language = 'pl';

  Future<bool> hasToken() async => (_token ?? await _tokens.read()) != null;

  Future<void> setToken(String token) async {
    _token = token;
    await _tokens.write(token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _tokens.clear();
  }

  Future<T> _wrap<T>(Future<Response> Function() call) async {
    try {
      final r = await call();
      return r.data as T;
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _wrap<T>(() => dio.get(path, queryParameters: {...?query, 'lang': language}));
  Future<T> post<T>(String path, [Object? body, Map<String, String>? headers]) => _wrap<T>(
    () => dio.post(
      path,
      data: body ?? {},
      queryParameters: {'lang': language},
      options: Options(headers: headers),
    ),
  );
  Future<T> put<T>(String path, Object body) =>
      _wrap<T>(() => dio.put(path, data: body, queryParameters: {'lang': language}));
  Future<T> patch<T>(String path, Object body) =>
      _wrap<T>(() => dio.patch(path, data: body, queryParameters: {'lang': language}));
  Future<T> delete<T>(String path) => _wrap<T>(() => dio.delete(path, queryParameters: {'lang': language}));
}

/// "192.168.1.10:8000" → "http://192.168.1.10:8000"; strips trailing slashes and /api/v1.
String normalizeServerUrl(String input) {
  var u = input.trim();
  if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'http://$u';
  u = u.replaceFirst(RegExp(r'/+$'), '').replaceFirst(RegExp(r'/api/v1$'), '');
  return u;
}
