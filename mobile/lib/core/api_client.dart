import 'package:dio/dio.dart';

/// Erro da API com a mensagem em português vinda do campo `message`.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Cliente HTTP: envia o JWT e avisa a sessão quando a API responde 401.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.tokenGetter,
    required this.onUnauthorized,
    Dio? dio,
  }) : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 15)
      ..contentType = 'application/json';
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = tokenGetter();
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onError: (error, handler) {
          final hadToken = error.requestOptions.headers.containsKey('Authorization');
          if (error.response?.statusCode == 401 && hadToken) onUnauthorized();
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final String? Function() tokenGetter;
  final void Function() onUnauthorized;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get<dynamic>(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, [Object? body]) => _send(() => dio.post<dynamic>(path, data: body));

  Future<dynamic> put(String path, [Object? body]) => _send(() => dio.put<dynamic>(path, data: body));

  Future<dynamic> patch(String path, [Object? body]) => _send(() => dio.patch<dynamic>(path, data: body ?? {}));

  Future<dynamic> delete(String path) => _send(() => dio.delete<dynamic>(path));

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return Map.fromEntries(query.entries.where((e) => e.value != null && e.value.toString().isNotEmpty));
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  static ApiException toApiException(DioException e) {
    final data = e.response?.data;
    final status = e.response?.statusCode;
    if (data is Map && data['message'] is String) {
      return ApiException(data['message'] as String, statusCode: status);
    }
    if (status == null) {
      return ApiException('Não foi possível conectar ao servidor. Verifique sua conexão.');
    }
    return ApiException('Erro inesperado ($status). Tente novamente.', statusCode: status);
  }
}

/// Mensagem amigável para qualquer erro mostrado na tela.
String errorMessage(Object error) {
  if (error is ApiException) return error.message;
  if (error is DioException) return ApiClient.toApiException(error).message;
  return 'Algo deu errado. Tente novamente.';
}
