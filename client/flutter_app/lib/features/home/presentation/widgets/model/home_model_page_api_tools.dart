part of '../../../home_page.dart';

extension _HomeModelPageApiTools on _HomePageState {
  Future<List<String>> _fetchModelsFromEndpoint({
    required String baseUrl,
    required String apiKey,
    _ModelChannelType? channelType,
  }) async {
    final Dio dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );

    final List<Uri> candidates = <Uri>[
      _buildUri(baseUrl, '/v1/models'),
      _buildUri(baseUrl, '/models'),
      _buildUri(baseUrl, '/v1beta/models'),
    ];

    Object? lastError;
    for (final Uri uri in candidates) {
      try {
        final Response<dynamic> response = await dio.get<dynamic>(
          uri.toString(),
          options: Options(
            headers: _buildAuthHeaders(
              apiKey: apiKey,
              channelType: channelType,
            ),
          ),
        );
        final Map<String, dynamic> data =
            Map<String, dynamic>.from(response.data as Map<dynamic, dynamic>);
        final List<String> models = _extractModelNames(data);
        if (models.isNotEmpty) {
          return models;
        }
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    return <String>[];
  }

  Map<String, String> _buildAuthHeaders({
    required String apiKey,
    _ModelChannelType? channelType,
  }) {
    final Map<String, String> headers = <String, String>{
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
    };

    if (channelType == _ModelChannelType.anthropicClaude ||
        channelType == _ModelChannelType.awsClaude) {
      headers['x-api-key'] = apiKey;
      headers['anthropic-version'] = '2023-06-01';
    }
    return headers;
  }

  List<String> _extractModelNames(Map<String, dynamic> payload) {
    final Set<String> models = <String>{};

    final List<dynamic> openAiData =
        payload['data'] as List<dynamic>? ?? <dynamic>[];
    for (final dynamic item in openAiData) {
      if (item is! Map) continue;
      final String id = item['id']?.toString().trim() ?? '';
      if (id.isNotEmpty) {
        models.add(id);
      }
    }

    final List<dynamic> geminiData =
        payload['models'] as List<dynamic>? ?? <dynamic>[];
    for (final dynamic item in geminiData) {
      if (item is! Map) continue;
      final String name = item['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        models.add(name.startsWith('models/') ? name.substring(7) : name);
      }
    }

    final List<String> result = models.toList()..sort();
    return result;
  }

  Uri _buildUri(String baseUrl, String path) {
    final String normalized = _normalizeBaseUrl(baseUrl);
    return Uri.parse('$normalized$path');
  }

  String _normalizeBaseUrl(String raw) {
    final String cleaned = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.endsWith('/v1') || cleaned.endsWith('/v1beta')) {
      return cleaned.substring(0, cleaned.lastIndexOf('/'));
    }
    return cleaned;
  }

  Future<Map<String, dynamic>> _probeModelAvailability({
    required String baseUrl,
    required String apiKey,
    required String model,
    _ModelChannelType? channelType,
  }) async {
    final Dio dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        sendTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 8),
      ),
    );

    final Stopwatch stopwatch = Stopwatch()..start();
    final List<Uri> candidates = <Uri>[
      _buildUri(baseUrl, '/v1/models'),
      _buildUri(baseUrl, '/models'),
      _buildUri(baseUrl, '/v1beta/models'),
    ];
    DioException? lastError;

    for (final Uri uri in candidates) {
      try {
        await dio.get<dynamic>(
          uri.toString(),
          options: Options(
            headers:
                _buildAuthHeaders(apiKey: apiKey, channelType: channelType),
          ),
        );
        stopwatch.stop();
        return <String, dynamic>{
          'status': _ModelMonitorStatus.normal,
          'latencyMs': stopwatch.elapsedMilliseconds,
          'message': 'connected',
          'requestUrl': uri.toString(),
        };
      } on DioException catch (error) {
        lastError = error;
      }
    }

    stopwatch.stop();
    return <String, dynamic>{
      'status': _ModelMonitorStatus.down,
      'latencyMs': null,
      'message':
          _extractErrorMessage(lastError ?? StateError('connection failed')),
      'requestUrl': lastError?.requestOptions.uri.toString() ?? '-',
    };
  }

  String _extractErrorMessage(Object error) {
    if (error is! DioException) {
      return error.toString();
    }
    final dynamic payload = error.response?.data;
    if (payload is Map<dynamic, dynamic>) {
      final dynamic nestedError = payload['error'];
      if (nestedError is Map<dynamic, dynamic>) {
        final String nested = nestedError['message']?.toString() ?? '';
        if (nested.isNotEmpty) return nested;
      }
      final String direct = payload['message']?.toString() ?? '';
      if (direct.isNotEmpty) return direct;
    }
    return error.message ?? 'unknown error';
  }
}
