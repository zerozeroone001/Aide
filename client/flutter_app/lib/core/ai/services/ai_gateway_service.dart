import 'dart:async';

import '../../utils/logger.dart';
import '../adapters/ai_provider_adapter.dart';
import '../adapters/anthropic_adapter.dart';
import '../adapters/openai_compatible_adapter.dart';
import '../models/ai_chat_models.dart';
import '../models/ai_provider_config.dart';
import '../models/ai_provider_type.dart';
import 'ai_provider_settings_store.dart';

class AiGatewayService {
  AiGatewayService({AiProviderSettingsStore? settingsStore})
      : _settingsStore = settingsStore ?? AiProviderSettingsStore();

  final AiProviderSettingsStore _settingsStore;

  Future<AiChatResponse> chat({
    required AiProviderConfig config,
    required AiChatRequest request,
    String? apiKeyOverride,
  }) async {
    final DateTime start = DateTime.now();
    final int inputChars = _estimateInputChars(request);
    final String apiKey = await _resolveApiKey(
      config: config,
      apiKeyOverride: apiKeyOverride,
    );

    try {
      final AiChatResponse response = await _buildAdapter(config.type).chat(
        config: config,
        apiKey: apiKey,
        request: request,
      );
      unawaited(
        logTokenRequest(
          provider: config.type.storageKey,
          model: request.model,
          stream: false,
          inputMessageCount: request.messages.length,
          inputChars: inputChars,
          outputChars: response.text.length,
          durationMs: DateTime.now().difference(start).inMilliseconds,
          success: true,
        ),
      );
      return response;
    } catch (error) {
      unawaited(
        logTokenRequest(
          provider: config.type.storageKey,
          model: request.model,
          stream: false,
          inputMessageCount: request.messages.length,
          inputChars: inputChars,
          outputChars: 0,
          durationMs: DateTime.now().difference(start).inMilliseconds,
          success: false,
          error: error.toString(),
        ),
      );
      rethrow;
    }
  }

  Stream<String> chatStream({
    required AiProviderConfig config,
    required AiChatRequest request,
    String? apiKeyOverride,
  }) async* {
    final DateTime start = DateTime.now();
    final int inputChars = _estimateInputChars(request);
    int outputChars = 0;
    final String apiKey = await _resolveApiKey(
      config: config,
      apiKeyOverride: apiKeyOverride,
    );

    try {
      await for (final String delta in _buildAdapter(config.type).chatStream(
        config: config,
        apiKey: apiKey,
        request: request,
      )) {
        outputChars += delta.length;
        yield delta;
      }

      unawaited(
        logTokenRequest(
          provider: config.type.storageKey,
          model: request.model,
          stream: true,
          inputMessageCount: request.messages.length,
          inputChars: inputChars,
          outputChars: outputChars,
          durationMs: DateTime.now().difference(start).inMilliseconds,
          success: true,
        ),
      );
    } catch (error) {
      unawaited(
        logTokenRequest(
          provider: config.type.storageKey,
          model: request.model,
          stream: true,
          inputMessageCount: request.messages.length,
          inputChars: inputChars,
          outputChars: outputChars,
          durationMs: DateTime.now().difference(start).inMilliseconds,
          success: false,
          error: error.toString(),
        ),
      );
      rethrow;
    }
  }

  Future<String> _resolveApiKey({
    required AiProviderConfig config,
    required String? apiKeyOverride,
  }) async {
    final String? storedApiKey =
        await _settingsStore.readProviderApiKey(config.type);
    final String apiKey = (apiKeyOverride ?? storedApiKey ?? '').trim();
    if (apiKey.isEmpty) {
      throw StateError('API key is missing for provider: ${config.type.label}');
    }
    return apiKey;
  }

  AiProviderAdapter _buildAdapter(AiProviderType provider) {
    if (provider == AiProviderType.anthropic) {
      return AnthropicAdapter();
    }
    return OpenAiCompatibleAdapter();
  }

  int _estimateInputChars(AiChatRequest request) {
    int total = 0;
    for (final AiChatMessage message in request.messages) {
      total += message.content.length;
      for (final String dataUrl in message.imageDataUrls) {
        total += dataUrl.length;
      }
    }
    return total;
  }
}
