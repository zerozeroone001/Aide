import '../models/ai_chat_models.dart';
import '../models/ai_provider_config.dart';

abstract class AiProviderAdapter {
  Future<AiChatResponse> chat({
    required AiProviderConfig config,
    required String apiKey,
    required AiChatRequest request,
  });

  Stream<String> chatStream({
    required AiProviderConfig config,
    required String apiKey,
    required AiChatRequest request,
  });
}
