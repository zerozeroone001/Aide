import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/ai_chat_models.dart';
import '../models/ai_provider_config.dart';
import 'ai_provider_adapter.dart';

class AnthropicAdapter implements AiProviderAdapter {
  AnthropicAdapter({Dio? dio}) : _dio = dio ?? Dio();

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
    final String endpoint = _buildEndpoint(config.baseUrl, '/v1/messages');

    final List<Map<String, dynamic>> messages = request.messages
        .where((AiChatMessage item) => item.role != 'system')
        .map((AiChatMessage message) => _toProviderMessage(message))
        .toList(growable: false);

    final Response<dynamic> response = await _dio.post<dynamic>(
      endpoint,
      data: <String, dynamic>{
        'model': request.model,
        'max_tokens': request.maxTokens ?? 1024,
        'messages': messages,
        'stream': true,
        if (request.temperature != null) 'temperature': request.temperature,
      },
      options: Options(
        responseType: ResponseType.stream,
        headers: <String, String>{
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
          'accept': 'text/event-stream',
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

      final String type = data['type']?.toString() ?? '';
      if (type == 'error') {
        final String message = Map<String, dynamic>.from(
              data['error'] as Map? ?? <String, dynamic>{},
            )['message']
                ?.toString() ??
            'stream error';
        throw StateError(message);
      }

      final String deltaText = _extractAnthropicDelta(data);
      if (deltaText.isNotEmpty) {
        yield deltaText;
      }
    }
  }

  Map<String, dynamic> _toProviderMessage(AiChatMessage message) {
    final String role = message.role == 'assistant' ? 'assistant' : 'user';
    if (!message.hasImages) {
      return <String, dynamic>{
        'role': role,
        'content': message.content,
      };
    }

    final List<Map<String, dynamic>> blocks = <Map<String, dynamic>>[];
    if (message.content.trim().isNotEmpty) {
      blocks.add(<String, dynamic>{
        'type': 'text',
        'text': message.content,
      });
    }

    for (final String dataUrl in message.imageDataUrls) {
      final ({String mediaType, String data})? parsed = _parseDataUrl(dataUrl);
      if (parsed == null) continue;
      blocks.add(<String, dynamic>{
        'type': 'image',
        'source': <String, dynamic>{
          'type': 'base64',
          'media_type': parsed.mediaType,
          'data': parsed.data,
        },
      });
    }

    return <String, dynamic>{
      'role': role,
      'content': blocks,
    };
  }

  ({String mediaType, String data})? _parseDataUrl(String dataUrl) {
    final RegExpMatch? match =
        RegExp(r'^data:([^;]+);base64,(.+)$').firstMatch(dataUrl);
    if (match == null) {
      return null;
    }

    final String mediaType = match.group(1)?.trim() ?? '';
    final String data = match.group(2)?.trim() ?? '';
    if (mediaType.isEmpty || data.isEmpty) {
      return null;
    }
    return (mediaType: mediaType, data: data);
  }

  String _extractAnthropicDelta(Map<String, dynamic> data) {
    final String type = data['type']?.toString() ?? '';

    if (type == 'content_block_delta') {
      final Map<String, dynamic> delta = Map<String, dynamic>.from(
          data['delta'] as Map? ?? <String, dynamic>{});
      if (delta['type']?.toString() == 'text_delta') {
        return delta['text']?.toString() ?? '';
      }
    }

    if (type == 'content_block_start') {
      final Map<String, dynamic> block = Map<String, dynamic>.from(
        data['content_block'] as Map? ?? <String, dynamic>{},
      );
      if (block['type']?.toString() == 'text') {
        return block['text']?.toString() ?? '';
      }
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
