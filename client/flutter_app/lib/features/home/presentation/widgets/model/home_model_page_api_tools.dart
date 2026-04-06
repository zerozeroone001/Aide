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
    final Uri? requestUri = _probeRequestUri(
      baseUrl: baseUrl,
      channelType: channelType,
    );
    if (!_supportsRealModelProbe(channelType)) {
      return <String, dynamic>{
        'status': _ModelMonitorStatus.down,
        'latencyMs': null,
        'message': '当前渠道类型不支持模型可用性测试',
        'requestUrl': requestUri?.toString() ?? '-',
      };
    }

    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      // 这里必须走真实推理链路，而不是继续请求 /models；
      // 只有目标模型成功完成一次最小对话，才说明该模型真的能用。
      final AiChatResponse response = await _aiGatewayService
          .chat(
            config: AiProviderConfig(
              type: _providerTypeForProbeChannelType(channelType),
              baseUrl: _normalizeBaseUrl(baseUrl),
              model: model,
              enabled: true,
            ),
            apiKeyOverride: apiKey,
            request: AiChatRequest(
              model: model,
              messages: const <AiChatMessage>[
                AiChatMessage(role: 'user', content: 'Reply with OK only.'),
              ],
              temperature: 0,
              // 业务意图：模型测试只验证“能否成功完成一次推理”，不追求完整回答，
              // 所以限制极小 token，减少耗时与额度消耗。
              maxTokens: 8,
            ),
          )
          .timeout(const Duration(seconds: 15));
      stopwatch.stop();

      if (response.text.trim().isEmpty) {
        return <String, dynamic>{
          'status': _ModelMonitorStatus.down,
          'latencyMs': null,
          'message': '模型返回了空响应',
          'requestUrl': requestUri?.toString() ?? '-',
        };
      }

      return <String, dynamic>{
        'status': _ModelMonitorStatus.normal,
        'latencyMs': stopwatch.elapsedMilliseconds,
        'message': 'connected',
        'requestUrl': requestUri?.toString() ?? '-',
      };
    } catch (error) {
      stopwatch.stop();
      return <String, dynamic>{
        'status': _ModelMonitorStatus.down,
        'latencyMs': null,
        'message': _extractErrorMessage(error),
        'requestUrl': requestUri?.toString() ?? '-',
      };
    }
  }

  bool _supportsRealModelProbe(_ModelChannelType? channelType) {
    switch (channelType) {
      case _ModelChannelType.midjourneyProxy:
      case _ModelChannelType.midjourneyProxyPlus:
      case _ModelChannelType.sunoApi:
        return false;
      case _ModelChannelType.openAi:
      case _ModelChannelType.ollama:
      case _ModelChannelType.anthropicClaude:
      case _ModelChannelType.awsClaude:
      case _ModelChannelType.custom:
      case null:
        return true;
    }
  }

  AiProviderType _providerTypeForProbeChannelType(
    _ModelChannelType? channelType,
  ) {
    switch (channelType) {
      case _ModelChannelType.anthropicClaude:
      case _ModelChannelType.awsClaude:
        return AiProviderType.anthropic;
      case _ModelChannelType.openAi:
        return AiProviderType.openai;
      case _ModelChannelType.ollama:
      case _ModelChannelType.custom:
      case _ModelChannelType.midjourneyProxy:
      case _ModelChannelType.midjourneyProxyPlus:
      case _ModelChannelType.sunoApi:
      case null:
        return AiProviderType.custom;
    }
  }

  Uri? _probeRequestUri({
    required String baseUrl,
    required _ModelChannelType? channelType,
  }) {
    if (!_supportsRealModelProbe(channelType)) {
      return null;
    }
    switch (channelType) {
      case _ModelChannelType.anthropicClaude:
      case _ModelChannelType.awsClaude:
        return _buildUri(baseUrl, '/v1/messages');
      case _ModelChannelType.openAi:
      case _ModelChannelType.ollama:
      case _ModelChannelType.custom:
      case null:
        return _buildUri(baseUrl, '/v1/chat/completions');
      case _ModelChannelType.midjourneyProxy:
      case _ModelChannelType.midjourneyProxyPlus:
      case _ModelChannelType.sunoApi:
        return null;
    }
  }

  String _extractErrorMessage(Object error) {
    if (error is TimeoutException) {
      return '请求超时';
    }
    if (error is StateError) {
      return error.message.toString();
    }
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
