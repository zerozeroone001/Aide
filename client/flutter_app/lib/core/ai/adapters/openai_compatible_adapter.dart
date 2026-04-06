import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/ai_chat_models.dart';
import '../models/ai_provider_config.dart';
import 'ai_provider_adapter.dart';

class OpenAiCompatibleAdapter implements AiProviderAdapter {
  OpenAiCompatibleAdapter({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  @override
  Future<AiChatResponse> chat({
    required AiProviderConfig config,
    required String apiKey,
    required AiChatRequest request,
  }) async {
    final StringBuffer buffer = StringBuffer();
    await for (final String delta in chatStream(
      config: config,
      apiKey: apiKey,
      request: request,
    )) {
      buffer.write(delta);
    }

    return AiChatResponse(
      text: buffer.toString().trim(),
      providerResponseId: null,
    );
  }

  @override
  Stream<String> chatStream({
    required AiProviderConfig config,
    required String apiKey,
    required AiChatRequest request,
  }) async* {
    final String endpoint = _buildEndpoint(
      config.baseUrl,
      '/v1/chat/completions',
    );

    final Response<dynamic> response = await _dio.post<dynamic>(
      endpoint,
      data: <String, dynamic>{
        'model': request.model,
        'messages': request.messages
            .map(
              (AiChatMessage message) => _toProviderMessage(message),
            )
            .toList(growable: false),
        'stream': true,
        if (request.temperature != null) 'temperature': request.temperature,
        if (request.maxTokens != null) 'max_tokens': request.maxTokens,
      },
      options: Options(
        responseType: ResponseType.stream,
        headers: <String, String>{
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        },
      ),
    );

    final ResponseBody body = response.data as ResponseBody;
    final Stream<String> lines = body.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final String rawLine in lines) {
      final String line = rawLine.trim();
      if (line.isEmpty || !line.startsWith('data:')) {
        continue;
      }

      final String payload = line.substring(5).trim();
      if (payload == '[DONE]') {
        break;
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(payload);
      } catch (_) {
        continue;
      }
      if (decoded is! Map) {
        continue;
      }

      final Map<String, dynamic> data =
          Map<String, dynamic>.from(decoded as Map<dynamic, dynamic>);
      final dynamic error = data['error'];
      if (error is Map) {
        final String message =
            Map<String, dynamic>.from(error as Map<dynamic, dynamic>)['message']
                    ?.toString() ??
                'stream error';
        throw StateError(message);
      }

      final String deltaText = _extractDeltaText(data);
      if (deltaText.isNotEmpty) {
        yield deltaText;
      }
    }
  }

  Map<String, dynamic> _toProviderMessage(AiChatMessage message) {
    if (!message.hasImages) {
      return <String, dynamic>{
        'role': message.role,
        'content': message.content,
      };
    }

    final List<Map<String, dynamic>> content = <Map<String, dynamic>>[];
    if (message.content.trim().isNotEmpty) {
      content.add(<String, dynamic>{
        'type': 'text',
        'text': message.content,
      });
    }

    for (final String dataUrl in message.imageDataUrls) {
      content.add(<String, dynamic>{
        'type': 'image_url',
        'image_url': <String, dynamic>{
          'url': dataUrl,
        },
      });
    }

    return <String, dynamic>{
      'role': message.role,
      'content': content,
    };
  }

  String _extractDeltaText(Map<String, dynamic> data) {
    final List<dynamic> choices =
        data['choices'] as List<dynamic>? ?? <dynamic>[];
    if (choices.isEmpty || choices.first is! Map) return '';

    final Map<String, dynamic> first =
        Map<String, dynamic>.from(choices.first as Map<dynamic, dynamic>);
    final dynamic deltaAny = first['delta'];
    if (deltaAny is! Map) return '';

    final Map<String, dynamic> delta =
        Map<String, dynamic>.from(deltaAny as Map<dynamic, dynamic>);
    final dynamic content = delta['content'];
    if (content is String) {
      return content;
    }

    if (content is List<dynamic>) {
      return content.map((dynamic item) {
        if (item is String) return item;
        if (item is Map) {
          final Map<String, dynamic> map =
              Map<String, dynamic>.from(item as Map<dynamic, dynamic>);
          return map['text']?.toString() ?? '';
        }
        return '';
      }).join();
    }

    return '';
  }

  String _buildEndpoint(String baseUrl, String apiPath) {
    String normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (normalized.endsWith('/v1')) {
      normalized = normalized.substring(0, normalized.length - 3);
    } else if (normalized.endsWith('/v1beta')) {
      normalized = normalized.substring(0, normalized.length - 7);
    }
    return '$normalized$apiPath';
  }
}
